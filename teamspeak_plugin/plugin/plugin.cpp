#include "addon_states.hpp"
#include "audio_filters.hpp"
#include "bridge.hpp"
#include "menu_icon.hpp"
#include "notifications.hpp"
#include "peers.hpp"
#include "transport.hpp"
#include "updates.hpp"

#include <shellapi.h>

#include <algorithm>
#include <array>
#include <atomic>
#include <chrono>
#include <cmath>
#include <condition_variable>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <memory>
#include <mutex>
#include <optional>
#include <thread>
#include <unordered_map>
#include <unordered_set>
#include <vector>

#include "plugin_definitions.h"
#include "teamspeak/public_definitions.h"
#include "teamspeak/public_errors.h"
#include "ts3_functions.h"

#define SKY_EXPORT extern "C" __declspec(dllexport)
#define SKY_STRING_IMPL(value) #value
#define SKY_STRING(value) SKY_STRING_IMPL(value)

namespace {
using namespace std::chrono_literals;
using sky::Json;

TS3Functions ts3{};
std::mutex control;
std::condition_variable wake;
std::jthread worker;
std::jthread discovery;
std::jthread updater;
std::mutex updateControl;
std::condition_variable updateWake;
bool updateRequested = false;
std::optional<sky::ReleaseUpdate> updateInstall;
sky::Notifications notifications;
std::atomic<unsigned> revision{0};
std::atomic<uint64> managedHandler{0};
std::atomic<uint64> gameplayChannel{0};
std::atomic<uint64> currentChannel{0};
std::atomic<unsigned> channelRevision{0};
std::atomic<int64_t> supportAudioRevision{-1};
std::atomic<int64_t> validUntil{0};
std::atomic<int64_t> lastFloodWarning{0};
std::atomic<bool> listenerReady{false};
std::atomic<size_t> routedListeners{0};
std::atomic<double> speakingRange{0.0};
std::string settingsFile(std::string path) {
    if (path.empty()) return {};
    if (!path.ends_with('/') && !path.ends_with('\\')) path += '/';
    return path + "settings.db";
}

constexpr int statusMenuId = 1;
constexpr int updateMenuId = 2;
enum class CaptureRoute { blocked, silent, proximity, radio };
std::atomic<CaptureRoute> captureRoute{CaptureRoute::blocked};
std::atomic<bool> radioHeld{false};
std::atomic<bool> talking{false};
std::atomic<int64_t> lastMicActivity{0};
sky::PeerSessions peerSessions;

struct Link {
    uint64 handler = 0;
    unsigned revision = 0;
    std::shared_ptr<sky::Transport> transport;
    std::string serverUid;
    std::string channelNickname;
    uint64 channel = 0;
    std::string channelPassword;
    std::string marker;
    std::unordered_set<uint64> excludedChannels;
    std::vector<sky::AudioFilter> effects;
};
std::optional<Link> queued;

struct Diagnostics {
    std::weak_ptr<sky::Transport> transport;
    std::string serverUid;
    uint64 channel = 0;
    std::string lastNotice;
};
Diagnostics diagnostics;
std::string registeredPluginId;

struct ChannelMove {
    uint64 handler = 0;
    std::string returnCode;
    bool failed = false;
};
ChannelMove channelMove;

struct FilterPlayback {
    std::string session;
    std::array<sky::AudioFilterState, 32> channels{};
    std::atomic_flag editing{};
    int channelCount = 0;
    int64_t lastAudio = 0;
};

struct Mix {
    float gain;
    float pan;
    int filter;
    std::optional<sky::AudioFilter> effect;
    std::shared_ptr<FilterPlayback> history;
};

using Mixes = std::unordered_map<anyID, Mix>;
std::shared_ptr<const Mixes> playback;

struct Identity {
    anyID id;
    uint64 channel;
    std::string uid;
    std::string server;

    Json fields() const {
        return { {"id", id}, {"uid", uid}, {"server", server}, {"channel", channel} };
    }
};

int64_t nowMs() {
    return std::chrono::duration_cast<std::chrono::milliseconds>(
        std::chrono::steady_clock::now().time_since_epoch()).count();
}

void saveNotice(const std::string& message) {
    std::lock_guard lock(control);
    diagnostics.lastNotice = message;
}

void requestUpdate() {
    {
        std::lock_guard lock(updateControl);
        updateRequested = true;
    }
    updateWake.notify_one();
}

void requestInstall(const sky::ReleaseUpdate& release) {
    {
        std::lock_guard lock(updateControl);
        updateInstall = release;
    }
    updateWake.notify_one();
}

void runUpdater(std::stop_token stop) {
    constexpr std::string_view installed = SKY_STRING(SKY_VOICE_VERSION);
    using Clock = std::chrono::steady_clock;
    auto nextCheck = Clock::now();
    std::string announced;
    sky::cleanUpdateHelpers();

    while (!stop.stop_requested()) {
        bool manual = false;
        std::optional<sky::ReleaseUpdate> install;
        {
            std::unique_lock lock(updateControl);
            updateWake.wait_until(lock, nextCheck, [&] { return updateRequested || updateInstall || stop.stop_requested(); });
            if (stop.stop_requested()) break;
            install = std::exchange(updateInstall, std::nullopt);
            if (!install) manual = std::exchange(updateRequested, false);
        }

        if (install) {
            if (!sky::launchUpdate(*install, stop) && !stop.stop_requested()) {
                notifications.show({ "update", L"Sky Voice · Update", "The update could not be prepared. Try again or open its GitHub release.",
                    true, false, {L"Open GitHub", [url = install->url] {
                        ShellExecuteW(nullptr, L"open", url.c_str(), nullptr, nullptr, SW_SHOWNORMAL);
                    }} }, true);
            }
            continue;
        }

        const auto result = sky::checkPluginRelease(installed, stop);
        if (stop.stop_requested()) break;
        nextCheck = Clock::now() + 6h;
        {
            std::lock_guard lock(updateControl);
            manual = std::exchange(updateRequested, false) || manual;
        }
        const auto& release = result.release;
        if (result.state == sky::ReleaseCheck::State::update) {
            if (manual || announced != release.tag) {
                std::string message = "Sky Voice " + release.tag + " is available (installed " + std::string(installed) + ").\n\n";
                sky::DialogAction startInstall;
                if (release.size) {
                    message += "TeamSpeak will close before its package installer opens.";
                    startInstall = {L"Install update", [release] { requestInstall(release); }};
                } else {
                    message += "Open GitHub to get this update.";
                }
                notifications.show({ "update", L"Sky Voice · Update available", std::move(message), false, false,
                    std::move(startInstall), {L"Open GitHub", [url = release.url] {
                        ShellExecuteW(nullptr, L"open", url.c_str(), nullptr, nullptr, SW_SHOWNORMAL);
                    }}, L"Later" }, manual);
                announced = release.tag;
            }
        } else if (manual) {
            const auto message = result.state == sky::ReleaseCheck::State::current
                ? "You have the latest version (" + std::string(installed) + ")."
                : "The update check could not reach a valid release on GitHub.";
            notifications.show({ "update", L"Sky Voice · Updates", message }, true);
        }
    }
}

constexpr auto pluginCheckInterval = 2s;
using sky::saltyChatPlugin;
using sky::yacaVoicePlugin;
std::optional<sky::AddonStates> addonStates;

std::optional<unsigned> activeVoicePlugins() {
    unsigned loaded = 0;
    if (GetModuleHandleW(L"SaltyChat_win64.dll") || GetModuleHandleW(L"SaltyChat.dll")) {
        loaded |= saltyChatPlugin;
    }
    if (GetModuleHandleW(L"yaca_win64.dll")) {
        loaded |= yacaVoicePlugin;
    }
    if (!loaded) return 0u;
    if (!addonStates) return std::nullopt;
    const auto enabled = addonStates->enabledVoicePlugins();
    if (!enabled) return std::nullopt;
    return loaded & *enabled;
}

std::string voicePluginWarning(unsigned loaded) {
    std::string warning = "Warning: ";
    if ((loaded & saltyChatPlugin) && (loaded & yacaVoicePlugin)) {
        warning += "SaltyChat and YaCA Voice are active.";
    } else {
        warning += (loaded & saltyChatPlugin) ? "SaltyChat is active." : "YaCA Voice is active.";
    }
    return warning + " Disable other voice plugins under Tools > Options > Addons > Plugins before using Sky Voice.";
}

class VoicePluginCheck {
public:
    void poll() {
        const auto now = std::chrono::steady_clock::now();
        if (now < nextCheck) return;
        nextCheck = now + pluginCheckInterval;

        const auto active = activeVoicePlugins();
        if (!active) return;
        const auto newlyActive = *active & ~previous;
        previous = *active;
        if (!*active) {
            notifications.dismiss("voice-plugins");
        } else if (newlyActive) {
            const auto warning = voicePluginWarning(*active);
            if (ts3.logMessage) ts3.logMessage(warning.c_str(), LogLevel_WARNING, "Sky Voice", 0);
            notifications.show({ "voice-plugins", L"Sky Voice · Voice plugin conflict", warning, true }, true);
        }
    }

private:
    std::chrono::steady_clock::time_point nextCheck = std::chrono::steady_clock::now() + pluginCheckInterval;
    unsigned previous = 0;
};

std::string takeString(char* value) {
    if (!value) return {};
    std::string result(value);
    ts3.freeMemory(value);
    return result;
}

std::string peerUid(uint64 handler, anyID id) {
    char* value = nullptr;
    if (ts3.getClientVariableAsString(handler, id, CLIENT_UNIQUE_IDENTIFIER, &value) != ERROR_ok) return {};
    return takeString(value);
}

std::optional<Identity> identify(uint64 handler) {
    anyID id = 0;
    int status = 0;
    uint64 channel = 0;
    char* server = nullptr;
    if (ts3.getConnectionStatus(handler, &status) != ERROR_ok || status != STATUS_CONNECTION_ESTABLISHED
        || ts3.getClientID(handler, &id) != ERROR_ok || ts3.getChannelOfClient(handler, id, &channel) != ERROR_ok
        || ts3.getServerVariableAsString(handler, VIRTUALSERVER_UNIQUE_IDENTIFIER, &server) != ERROR_ok) {
        return {};
    }
    auto uid = peerUid(handler, id);
    auto serverUid = takeString(server);
    if (!id || uid.empty() || serverUid.empty()) return {};
    return Identity{ id, channel, std::move(uid), std::move(serverUid) };
}

int selfInt(uint64 handler, size_t flag, int fallback = 0) {
    int value = fallback;
    ts3.getClientSelfVariableAsInt(handler, flag, &value);
    return value;
}

bool setInput(uint64 handler, int value) {
    if (ts3.setClientSelfVariableAsInt(handler, CLIENT_INPUT_DEACTIVATED, value) != ERROR_ok) return false;
    ts3.flushClientSelfUpdates(handler, nullptr);
    return true;
}

std::string ownNickname(uint64 handler) {
    char* value = nullptr;
    if (ts3.getClientSelfVariableAsString(handler, CLIENT_NICKNAME, &value) != ERROR_ok) return {};
    return takeString(value);
}

bool setNickname(uint64 handler, const std::string& nickname) {
    return ts3.setClientSelfVariableAsString(handler, CLIENT_NICKNAME, nickname.c_str()) == ERROR_ok
        && ts3.flushClientSelfUpdates(handler, nullptr) == ERROR_ok;
}

bool microphoneEnabled(uint64 handler) {
    return selfInt(handler, CLIENT_INPUT_MUTED, 1) == 0 && selfInt(handler, CLIENT_OUTPUT_MUTED, 1) == 0;
}

void closeAudio() {
    captureRoute = CaptureRoute::blocked;
    validUntil = 0;
    routedListeners = 0;
    speakingRange = 0.0;
    lastMicActivity = 0;
    std::atomic_store(&playback, std::shared_ptr<const Mixes>{});
}

bool supportAudio() {
    return supportAudioRevision.load() == channelRevision.load();
}

bool managesAudio(uint64 handler) {
    const auto channel = currentChannel.load();
    return channel && channel == gameplayChannel.load() && handler == managedHandler.load();
}

void report(const Link& link, const char* status, const char* message) {
    link.transport->setStatus(status);
    saveNotice(message);
}

void clearChannelMove() {
    std::lock_guard lock(control);
    channelMove = {};
}

bool channelMoveFailed() {
    std::lock_guard lock(control);
    return channelMove.failed;
}

unsigned int requestGameplayMove(const Link& link, anyID client) {
    std::string pluginId;
    {
        std::lock_guard lock(control);
        pluginId = registeredPluginId;
    }
    std::array<char, 128> returnCode{};
    if (!pluginId.empty()) ts3.createReturnCode(pluginId.c_str(), returnCode.data(), returnCode.size());
    {
        std::lock_guard lock(control);
        channelMove = { link.handler, returnCode.data() };
    }
    return ts3.requestClientMove(link.handler, client, link.channel, link.channelPassword.c_str(),
                                 returnCode.front() ? returnCode.data() : nullptr);
}

int recordChannelMoveError(uint64 handler, unsigned int error, const char* returnCode) {
    if (!returnCode || !*returnCode) return 0;
    std::lock_guard lock(control);
    if (handler != channelMove.handler || channelMove.returnCode != returnCode) return 0;
    if (error != ERROR_ok) channelMove.failed = true;
    return 1;
}

bool interrupted(std::stop_token stop, const Link& link) {
    return stop.stop_requested() || revision.load() != link.revision || !link.transport->connected();
}

class Audio {
public:
    Audio(const Link& link, uint64 initialChannel)
        : handler_(link.handler), channel_(link.channel), effects_(link.effects) {
        talking = false;
        gameplayChannel = channel_;
        currentChannel = initialChannel;
        managedHandler = handler_;
    }

    ~Audio() {
        clearChannelMove();
        reset();
        restoreNickname();
        peerSessions.end(ts3);
        supportAudioRevision = -1;
        managedHandler = 0;
        currentChannel = 0;
        gameplayChannel = 0;
    }

    void reset() {
        closeAudio();
        talking = false;
        releaseRadioInput();
        anyID id = 0;
        if (!targets_.empty() && ts3.getClientID(handler_, &id) == ERROR_ok) {
            ts3.requestClientSetWhisperList(handler_, id, nullptr, nullptr, nullptr);
        }
        routeConfigured_ = false;
        targets_.clear();
    }

    void applyNickname(const std::string& nickname) {
        if (nickname.empty() || !appliedNickname_.empty()) return;
        auto current = ownNickname(handler_);
        if (current.empty() || current == nickname || !setNickname(handler_, nickname)) return;
        originalNickname_ = std::move(current);
        appliedNickname_ = nickname;
    }

    void restoreNickname() {
        if (appliedNickname_.empty()) return;
        if (ownNickname(handler_) == appliedNickname_) setNickname(handler_, originalNickname_);
        appliedNickname_.clear();
        originalNickname_.clear();
    }

    void apply(const Json& frame, const Identity& identity) {
        auto routes = std::make_shared<Mixes>();
        const auto previous = std::atomic_load(&playback);
        std::vector<anyID> targets;
        std::vector<anyID> missing;
        if (frame.is_object()) {
            for (const auto& peer : frame.at("targets")) {
                auto id = peer.at(0).get<anyID>();
                if (id != identity.id && validPeer(id, peer, missing)) targets.push_back(id);
            }
            for (const auto& entry : frame.at("mix")) {
                auto id = entry.at(0).get<anyID>();
                if (id == identity.id || !validPeer(id, entry, missing)) continue;
                const int filter = entry.at(5).get<int>();
                const auto* effect = filterProfile(filter);
                std::shared_ptr<FilterPlayback> history;
                if (effect) {
                    const auto& session = entry.at(2).get_ref<const std::string&>();
                    if (previous) {
                        const auto route = previous->find(id);
                        if (route != previous->end() && route->second.filter == filter
                            && route->second.history && route->second.history->session == session) {
                            history = route->second.history;
                        }
                    }
                    if (!history) {
                        history = std::make_shared<FilterPlayback>();
                        history->session = session;
                    }
                }
                routes->emplace(id, Mix{
                    std::clamp(entry.at(3).get<float>(), 0.0f, 1.0f),
                    std::clamp(entry.at(4).get<float>(), -1.0f, 1.0f),
                    filter,
                    effect ? std::optional{*effect} : std::nullopt,
                    std::move(history)
                });
            }
        }
        const auto flood = lastFloodWarning.load();
        if (!flood || nowMs() - flood >= 10'000) peerSessions.sync(ts3, handler_, missing);
        const auto range = frame.find("range");
        speakingRange = range != frame.end() && range->is_number() ? range->get<double>() : 0.0;
        std::atomic_store(&playback, std::shared_ptr<const Mixes>(std::move(routes)));
        validUntil = nowMs() + 1500;

        const bool radio = frame.is_object() && frame.value("force", false);
        if (!routeConfigured_ || targets != targets_) {
            captureRoute = CaptureRoute::blocked;
            routedListeners = 0;
            auto terminated = targets;
            terminated.push_back(0);
            const auto* recipients = targets.empty() ? nullptr : terminated.data();
            if (ts3.requestClientSetWhisperList(handler_, identity.id, nullptr, recipients, nullptr) != ERROR_ok) {
                releaseRadioInput();
                return;
            }
            targets_ = std::move(targets);
            routeConfigured_ = true;
        }
        routedListeners = targets_.size();

        if (radio && radioHeld && !targets_.empty() && microphoneEnabled(handler_)) {
            // TeamSpeak owns the user's capture mode. Open only its PTT gate while transmitting.
            if (selfInt(handler_, CLIENT_INPUT_DEACTIVATED, INPUT_ACTIVE) == INPUT_DEACTIVATED
                && setInput(handler_, INPUT_ACTIVE)) {
                openedForRadio_ = true;
            }
        } else {
            // Restore the inactive gate before allowing proximity samples on the new route.
            if (openedForRadio_) captureRoute = CaptureRoute::blocked;
            releaseRadioInput();
            if (openedForRadio_) return;
        }
        captureRoute = targets_.empty() ? CaptureRoute::silent
            : radio ? CaptureRoute::radio : CaptureRoute::proximity;
    }

private:
    const sky::AudioFilter* filterProfile(int filter) const {
        if (filter <= 0) return nullptr;
        const auto index = static_cast<std::size_t>(filter);
        if (index < sky::audioFilters.size()) return &sky::audioFilters[index];
        const auto custom = index - sky::audioFilters.size();
        return custom < effects_.size() ? &effects_[custom] : nullptr;
    }

    bool validPeer(anyID id, const Json& route, std::vector<anyID>& missing) const {
        const auto& uid = route.at(1).get_ref<const std::string&>();
        const auto& marker = route.at(2).get_ref<const std::string&>();
        uint64 channel = 0;
        if (ts3.getChannelOfClient(handler_, id, &channel) != ERROR_ok || channel != channel_
            || peerUid(handler_, id) != uid) return false;
        if (peerSessions.matches(id, uid, marker)) return true;
        missing.push_back(id);
        return false;
    }

    void releaseRadioInput() {
        if (openedForRadio_ && setInput(handler_, INPUT_DEACTIVATED)) openedForRadio_ = false;
    }

    uint64 handler_;
    uint64 channel_;
    const std::vector<sky::AudioFilter>& effects_;
    bool openedForRadio_ = false;
    bool routeConfigured_ = false;
    std::string originalNickname_;
    std::string appliedNickname_;
    std::vector<anyID> targets_;
};

uint64 findConnectedServer(const std::string& serverUid) {
    uint64* handlers = nullptr;
    if (ts3.getServerConnectionHandlerList(&handlers) != ERROR_ok || !handlers) return 0;
    uint64 result = 0;
    for (auto current = handlers; *current; ++current) {
        auto identity = identify(*current);
        if (identity && identity->server == serverUid) {
            result = *current;
            break;
        }
    }
    ts3.freeMemory(handlers);
    return result;
}

void waitForLink(const Link& link, std::stop_token stop, std::chrono::milliseconds duration) {
    std::unique_lock lock(control);
    wake.wait_for(lock, duration, [&] { return interrupted(stop, link); });
}

void runLink(Link link, std::stop_token stop, VoicePluginCheck& pluginCheck) {
    link.handler = findConnectedServer(link.serverUid);
    if (!link.handler) {
        report(link, "server_unavailable", "The configured TeamSpeak server is disconnected.");
        while (!link.handler && !interrupted(stop, link)) {
            waitForLink(link, stop, 500ms);
            link.handler = findConnectedServer(link.serverUid);
        }
    }
    if (interrupted(stop, link)) return;

    const auto initial = identify(link.handler);
    if (!initial || initial->server != link.serverUid) return;

    Audio audio(link, initial->channel);
    anyID pairedId = 0;
    unsigned pairedChannelRevision = 0;
    int frameRevision = -1;
    int64_t reportedActivity = 0;
    auto lastInChannel = nowMs();
    int64_t nextMove = 0;
    bool paused = false;
    while (!interrupted(stop, link)) {
        pluginCheck.poll();
        const auto enteredChannel = channelRevision.load();
        const auto identity = identify(link.handler);
        if (channelRevision.load() != enteredChannel) continue;
        if (identity && identity->server != link.serverUid) {
            report(link, "server_unavailable", "The current TeamSpeak server does not match the configured UID.");
            break;
        }
        try {
            if (identity && identity->channel == link.channel) {
                supportAudioRevision = -1;
                paused = false;
                lastInChannel = nowMs();
                nextMove = 0;
                if (pairedId != identity->id || pairedChannelRevision != enteredChannel) {
                    clearChannelMove();
                    audio.reset();
                    auto registration = identity->fields();
                    registration["action"] = "link";
                    const auto reply = link.transport->post(std::move(registration));
                    if (interrupted(stop, link)) break;
                    if (reply.value("status", 0) != 200) {
                        const auto message = "Voice connection failed (" + reply.value("error", std::string("connection_error")) + ").";
                        report(link, "session_failed", message.c_str());
                        break;
                    }
                    pairedId = identity->id;
                    pairedChannelRevision = enteredChannel;
                    frameRevision = -1;
                    reportedActivity = 0;
                    if (channelRevision.load() != enteredChannel) continue;
                    if (!peerSessions.begin(ts3, link.handler, identity->id, link.channel, link.marker)) {
                        report(link, "session_failed", "Could not start the TeamSpeak plugin session.");
                        break;
                    }
                    audio.applyNickname(link.channelNickname);
                    report(link, "connecting", "Linked to FiveM voice.");
                }

                const bool mic = microphoneEnabled(link.handler);
                // A short syllable can start and finish while the previous long poll is open.
                const auto activity = lastMicActivity.load();
                const bool micActive = talking || (activity != 0
                    && (activity != reportedActivity || nowMs() - activity < 300));
                reportedActivity = activity;
                auto poll = Json{
                    {"action", "poll"}, {"revision", frameRevision},
                    {"status", {mic && micActive, mic, selfInt(link.handler, CLIENT_OUTPUT_MUTED, 1) == 0}}
                };
                auto response = link.transport->post(std::move(poll));
                if (interrupted(stop, link)) break;
                if (response.value("status", 0) != 200) {
                    report(link, "session_failed", "Voice session expired. Reconnecting.");
                    break;
                }
                const auto current = identify(link.handler);
                if (current && pairedChannelRevision == channelRevision.load()
                    && current->id == pairedId && current->channel == link.channel
                    && current->server == link.serverUid) {
                    frameRevision = response.at("revision").get<int>();
                    audio.apply(response.at("frame"), *current);
                    continue;
                }
                audio.reset();
                continue;
            }

            if (pairedId) {
                audio.reset();
                audio.restoreNickname();
                peerSessions.clear();
                link.transport->post({ {"action", "leave"} });
                pairedId = 0;
                if (interrupted(stop, link)) break;
            }
            const auto now = nowMs();
            if (identity && link.excludedChannels.contains(identity->channel)) {
                if (!paused) {
                    clearChannelMove();
                    report(link, "paused", "In-game voice is paused in this TeamSpeak channel.");
                    paused = true;
                }
                supportAudioRevision = enteredChannel;
                lastInChannel = now;
                nextMove = 0;
                waitForLink(link, stop, 200ms);
                continue;
            }
            supportAudioRevision = -1;
            if (paused) {
                paused = false;
                link.transport->setStatus("connecting");
            }
            if (nextMove && channelMoveFailed()) {
                report(link, "channel_unavailable", "TeamSpeak rejected the gameplay channel move. Check the channel ID, password and join permissions.");
                break;
            }
            if (now - lastInChannel > 12'000) {
                if (identity) report(link, "channel_unavailable", "Could not join the gameplay channel. Check its ID, password and join permissions.");
                else report(link, "server_unavailable", "The TeamSpeak server disconnected.");
                break;
            }
            if (identity && now >= nextMove && channelRevision.load() == enteredChannel) {
                nextMove = now + 4'000;
                const auto result = requestGameplayMove(link, identity->id);
                if (result != ERROR_ok) {
                    report(link, "channel_unavailable", "TeamSpeak could not request the gameplay channel.");
                    break;
                }
            }
        } catch (const std::exception& error) {
            closeAudio();
            report(link, "session_failed", error.what());
            break;
        }
        waitForLink(link, stop, 200ms);
    }
}

void run(std::stop_token stop) {
    VoicePluginCheck pluginCheck;
    while (!stop.stop_requested()) {
        Link link;
        {
            std::unique_lock lock(control);
            wake.wait(lock, [&] { return queued.has_value() || stop.stop_requested(); });
            if (stop.stop_requested()) return;
            link = std::move(*queued);
            queued.reset();
        }
        try {
            runLink(link, stop, pluginCheck);
        } catch (const std::exception& error) {
            report(link, "session_failed", error.what());
        }
        link.transport->close();
        notifications.dismiss("voice-plugins");
    }
}

bool readEffects(const Json& profiles, std::vector<sky::AudioFilter>& effects) {
    if (!profiles.is_array() || profiles.size() > 16) return false;
    effects.reserve(profiles.size());
    constexpr std::array<float, 6> minimum{0.0f, 0.0f, 0.001f, 0.001f, 0.0f, 0.0f};
    constexpr std::array<float, 6> maximum{4.0f, 1.0f, 1.0f, 1.0f, 2000.0f, 1.0f};
    for (const auto& profile : profiles) {
        if (!profile.is_array() || profile.size() != minimum.size()) return false;
        std::array<float, 6> values{};
        for (std::size_t index = 0; index < values.size(); ++index) {
            if (!profile[index].is_number()) return false;
            const auto value = profile[index].get<float>();
            if (!(value >= minimum[index] && value <= maximum[index])) return false;
            values[index] = value;
        }
        effects.push_back({
            values[0], 0.0f, values[1], values[2], values[3] * 32768.0f,
            values[4] * (sky::fullCycle / sky::samplesPerSecond), values[4] > 0.0f ? values[5] : 0.0f
        });
    }
    return true;
}

bool acceptBootstrap(const Json& message, const std::shared_ptr<sky::Transport>& transport) {
    if (!message.is_object() || !message.contains("version") || message["version"] != sky::protocolVersion
        || !message.contains("channel") || !message["channel"].is_number_unsigned()) return false;
    for (const auto* key : { "serverUid", "channelPassword", "marker" }) {
        if (!message.contains(key) || !message.at(key).is_string()) return false;
    }

    Link link;
    link.transport = transport;
    link.serverUid = message.at("serverUid").get<std::string>();
    if (message.contains("channelNickname") && message["channelNickname"].is_string()) {
        link.channelNickname = message["channelNickname"].get<std::string>();
        if (link.channelNickname.size() > 120) return false;
    }
    link.channel = message.at("channel").get<uint64>();
    link.channelPassword = message.at("channelPassword").get<std::string>();
    link.marker = message.at("marker").get<std::string>();
    if (const auto effects = message.find("effects"); effects != message.end() && !readEffects(*effects, link.effects)) {
        return false;
    }
    if (link.serverUid.empty() || link.serverUid.size() > 64 || !link.channel
        || !sky::PeerSessions::validMarker(link.marker)) return false;
    if (const auto channels = message.find("excludedChannels"); channels != message.end()) {
        if (!channels->is_array()) return false;
        for (const auto& value : *channels) {
            if (!value.is_number_unsigned()) return false;
            const auto channel = value.get<uint64>();
            if (!channel || channel == link.channel) return false;
            link.excludedChannels.insert(channel);
        }
    }

    std::lock_guard lock(control);
    link.revision = ++revision;
    diagnostics.transport = transport;
    diagnostics.serverUid = link.serverUid;
    diagnostics.channel = link.channel;
    queued = std::move(link);
    closeAudio();
    wake.notify_all();
    return true;
}

void serveBridge(SOCKET socket, sky::bridge::Clock::time_point deadline, std::stop_token stop) {
    auto packet = sky::bridge::readMessage(socket, deadline, stop, 2048);
    if (!packet) return;
    auto bootstrap = Json::parse(*packet, nullptr, false);
    const bool reportsStatus = bootstrap.is_object() && bootstrap.contains("hello") && bootstrap["hello"] == true;
    if (reportsStatus) {
        if (!sky::bridge::writeFrame(socket, 1, Json{{"protocol", sky::protocolVersion}}.dump())) return;
        packet = sky::bridge::readMessage(socket, deadline, stop);
        if (!packet) return;
        bootstrap = Json::parse(*packet, nullptr, false);
    }
    auto transport = std::make_shared<sky::Transport>();
    if (!acceptBootstrap(bootstrap, transport)) {
        if (reportsStatus) sky::bridge::writeFrame(socket, 1, Json{{"diagnostic", "server_setup"}}.dump());
        return;
    }

    std::string_view sentStatus;
    while (!stop.stop_requested()) {
        if (const auto* status = transport->status(); reportsStatus && status && status != sentStatus) {
            if (!sky::bridge::writeFrame(socket, 1, Json{{"diagnostic", status}}.dump())) break;
            sentStatus = status;
        }
        if (!transport->connected()) break;
        auto request = transport->takeRequest();
        if (!request.empty() && !sky::bridge::writeFrame(socket, 1, request)) break;
        if (!sky::bridge::readable(socket, 25)) continue;
        auto message = sky::bridge::readMessage(socket, sky::bridge::Clock::now() + 1s, stop);
        if (!message) break;
        auto data = Json::parse(*message, nullptr, false);
        if (!data.is_object()) break;
        if (data.contains("radioHeld") && data["radioHeld"].is_boolean()) {
            radioHeld = data["radioHeld"].get<bool>();
        } else {
            transport->receive(std::move(data));
        }
    }

    transport->close();
    radioHeld = false;
    closeAudio();
    wake.notify_all();
}

bool fresh(uint64 handler) {
    return managedHandler.load() == handler && validUntil.load() > nowMs();
}
unsigned int prepareStereoVoice(short* samples, int count, int channels, const unsigned int* speakers,
                               unsigned int filled) {
    int left = -1;
    int right = -1;
    std::array<int, 32> sources{};
    size_t sourceCount = 0;
    for (int channel = 0; channel < channels; ++channel) {
        if (speakers[channel] == SPEAKER_FRONT_LEFT) left = channel;
        if (speakers[channel] == SPEAKER_FRONT_RIGHT) right = channel;
        if (filled & (1u << channel)) sources[sourceCount++] = channel;
    }
    if (left < 0 || right < 0 || !sourceCount) return filled;

    // TeamSpeak may only populate one speaker before post-processing. Build our stereo mix
    // from the populated channels so center, left and right work on every playback device.
    for (int frame = 0; frame < count; ++frame) {
        auto* row = samples + static_cast<size_t>(frame) * channels;
        int sum = 0;
        for (size_t source = 0; source < sourceCount; ++source) sum += row[sources[source]];
        const auto mono = static_cast<short>(sum / static_cast<int>(sourceCount));
        row[left] = mono;
        row[right] = mono;
    }
    return (1u << left) | (1u << right);
}

void showStatus(uint64 selectedHandler) {
    Diagnostics status;
    {
        std::lock_guard lock(control);
        status = diagnostics;
    }
    auto transport = status.transport.lock();
    const auto activeHandler = managedHandler.load();
    const auto handler = activeHandler ? activeHandler : selectedHandler;
    const auto identity = handler ? identify(handler) : std::nullopt;

    std::string report = "Sky Voice v" SKY_STRING(SKY_VOICE_VERSION);
    if (const auto active = activeVoicePlugins(); active && *active) report += "\n" + voicePluginWarning(*active);
    report += "\nLocal WebSocket (127.0.0.1:" + std::to_string(sky::bridge::port) + ") ";
    report += listenerReady ? "Listening" : "Unavailable";
    report += "\nFiveM connection ";
    report += transport && transport->connected() ? "Connected" : "Waiting";
    const auto floodWarning = lastFloodWarning.load();
    if (floodWarning && nowMs() - floodWarning < 30'000) {
        report += "\nTeamSpeak recently blocked a command for flood protection.";
    }
    if (status.channel) {
        report += "\nExpected TS3 server " + status.serverUid + ", channel " + std::to_string(status.channel);
    }
    if (identity) {
        report += "\nCurrent TS3 server " + identity->server + ", channel " + std::to_string(identity->channel);
        report += "\nMicrophone ";
        if (!microphoneEnabled(handler)) report += "Muted";
        else if (selfInt(handler, CLIENT_INPUT_DEACTIVATED, INPUT_DEACTIVATED) == INPUT_DEACTIVATED) {
            report += "Waiting for TeamSpeak PTT";
        } else {
            report += "Active";
        }
        float level = 0.0f;
        if (ts3.getPreProcessorInfoValueFloat(handler, "decibel_last_period", &level) == ERROR_ok && std::isfinite(level)) {
            report += " (" + std::to_string(std::lround(level)) + " dB input)";
        }
    } else {
        report += "\nTeamSpeak disconnected";
    }
    if (identity && supportAudio() && activeHandler == handler) {
        report += "\nVoice routing paused in the current TeamSpeak channel";
    } else if (identity && fresh(handler)) {
        report += "\nVoice routing ready, " + std::to_string(routedListeners.load()) + " authorized listeners";
        const auto range = speakingRange.load();
        if (std::isfinite(range) && range > 0.0) {
            char distance[32];
            std::snprintf(distance, sizeof(distance), "%.8g m", range);
            report += "\nSpeaking range ";
            report += distance;
        }
    } else {
        report += "\nVoice routing waiting";
    }
    if (!status.lastNotice.empty()) report += "\nLast notice " + status.lastNotice;
    notifications.show({ "status", L"Sky Voice · Test / Status", std::move(report), false, true,
        {L"Check for updates", requestUpdate} }, true);
}
} // namespace

SKY_EXPORT const char* ts3plugin_name() { return "Sky Voice"; }
SKY_EXPORT const char* ts3plugin_version() { return SKY_STRING(SKY_VOICE_VERSION); }
SKY_EXPORT int ts3plugin_apiVersion() { return 26; }
SKY_EXPORT const char* ts3plugin_author() { return "Sky Systems"; }
SKY_EXPORT const char* ts3plugin_description() { return "Voice chat for FiveM."; }

SKY_EXPORT const char* ts3plugin_infoTitle() { return "Sky Voice"; }

SKY_EXPORT void ts3plugin_infoData(uint64 handler, uint64 id, PluginItemType type, char** data) {
    *data = nullptr;
    std::string value;
    if (type == PLUGIN_SERVER) {
        char* uid = nullptr;
        if (ts3.getServerVariableAsString(handler, VIRTUALSERVER_UNIQUE_IDENTIFIER, &uid) != ERROR_ok) return;
        value = "Server UID " + takeString(uid);
    } else if (type == PLUGIN_CHANNEL) {
        value = "Channel ID " + std::to_string(id);
    } else if (type == PLUGIN_CLIENT) {
        const auto client = static_cast<anyID>(id);
        const auto uid = peerUid(handler, client);
        if (uid.empty()) return;
        value = "Unique ID " + uid;
        if (peerSessions.active(handler, client, uid)) value += " · Sky Voice active";
    } else {
        return;
    }
    *data = static_cast<char*>(std::malloc(value.size() + 1));
    if (*data) std::memcpy(*data, value.c_str(), value.size() + 1);
}

SKY_EXPORT void ts3plugin_freeMemory(void* data) { std::free(data); }

SKY_EXPORT void ts3plugin_initMenus(PluginMenuItem*** items, char** icon) {
    *items = nullptr;
    *icon = nullptr;
    constexpr std::array entries{
        std::pair{statusMenuId, "Test / Status"},
        std::pair{updateMenuId, "Check for updates"}
    };
    auto** menu = static_cast<PluginMenuItem**>(std::calloc(entries.size() + 1, sizeof(PluginMenuItem*)));
    if (!menu) return;
    for (size_t index = 0; index < entries.size(); ++index) {
        auto* entry = static_cast<PluginMenuItem*>(std::calloc(1, sizeof(PluginMenuItem)));
        if (!entry) {
            for (size_t allocated = 0; allocated < index; ++allocated) std::free(menu[allocated]);
            std::free(menu);
            return;
        }
        const auto [id, label] = entries[index];
        entry->type = PLUGIN_MENU_TYPE_GLOBAL;
        entry->id = id;
        std::memcpy(entry->text, label, std::strlen(label) + 1);
        menu[index] = entry;
    }
    *items = menu;
    std::array<char, 4096> configPath{};
    std::array<char, 4096> appPath{};
    if (ts3.getConfigPath) ts3.getConfigPath(configPath.data(), configPath.size());
    if (ts3.getAppPath) ts3.getAppPath(appPath.data(), appPath.size());
    configPath.back() = appPath.back() = '\0';

    const char* iconFile = "menu.png";
    try {
        std::string style;
        if (const auto path = settingsFile(configPath.data()); !path.empty()) {
            style = sky::AddonStates(path).styleSheet();
        }
        iconFile = sky::menuIcon(style, configPath.data(), appPath.data());
    } catch (const std::exception&) {
        // Keep the outlined icon when a custom style or config path cannot be read.
    }
    const auto size = std::strlen(iconFile) + 1;
    *icon = static_cast<char*>(std::malloc(size));
    if (*icon) std::memcpy(*icon, iconFile, size);
}

SKY_EXPORT void ts3plugin_onMenuItemEvent(uint64 handler, PluginMenuType type, int id, uint64) {
    if (type != PLUGIN_MENU_TYPE_GLOBAL) return;
    if (id == statusMenuId) showStatus(handler);
    else if (id == updateMenuId) requestUpdate();
}

SKY_EXPORT void ts3plugin_setFunctionPointers(const TS3Functions functions) {
    ts3 = functions;
}

SKY_EXPORT int ts3plugin_init() {
    if (ts3.getConfigPath) {
        std::array<char, 4096> configPath{};
        ts3.getConfigPath(configPath.data(), configPath.size());
        configPath.back() = '\0';
        if (auto path = settingsFile(configPath.data()); !path.empty()) {
            addonStates.emplace(std::move(path));
        }
    }
    notifications.start();
    worker = std::jthread(run);
    updater = std::jthread(runUpdater);
    discovery = std::jthread([](std::stop_token stop) {
        const bool ran = sky::bridge::listen(stop, serveBridge, [] { listenerReady = true; });
        listenerReady = false;
        if (!ran && !stop.stop_requested()) {
            saveNotice("The local FiveM WebSocket could not start on port 30129.");
        }
    });
    return 0;
}

SKY_EXPORT void ts3plugin_shutdown() {
    closeAudio();
    updater.request_stop();
    updateWake.notify_all();
    discovery.request_stop();
    worker.request_stop();
    wake.notify_all();
    notifications.stop();
    if (discovery.joinable()) discovery.join();
    if (worker.joinable()) worker.join();
    if (updater.joinable()) updater.join();
    addonStates.reset();
    std::lock_guard lock(updateControl);
    updateRequested = false;
    updateInstall.reset();
}

SKY_EXPORT void ts3plugin_registerPluginID(const char* id) {
    {
        std::lock_guard lock(control);
        registeredPluginId = id ? id : "";
    }
    peerSessions.registerPlugin(id);
}

SKY_EXPORT int ts3plugin_onServerErrorEvent(uint64 handler, const char*, unsigned int error,
                                            const char* returnCode, const char*) {
    if (handler == managedHandler.load() && error == ERROR_client_is_flooding) {
        lastFloodWarning = nowMs();
    }
    return recordChannelMoveError(handler, error, returnCode);
}

SKY_EXPORT int ts3plugin_onServerPermissionErrorEvent(uint64 handler, const char*, unsigned int error,
                                                      const char* returnCode, unsigned int) {
    return recordChannelMoveError(handler, error, returnCode);
}

SKY_EXPORT void ts3plugin_onPluginCommandEvent(uint64 handler, const char*, const char* message, anyID client,
                                               const char*, const char* uid) {
    if (handler == managedHandler.load() && uid && message) peerSessions.receive(ts3, handler, client, uid, message);
}

SKY_EXPORT void ts3plugin_onConnectStatusChangeEvent(uint64 handler, int status, unsigned int) {
    if (handler == managedHandler.load() && status == STATUS_DISCONNECTED) {
        ++channelRevision;
        closeAudio();
        currentChannel = 0;
        peerSessions.clear();
        talking = false;
    }
}

SKY_EXPORT void ts3plugin_onClientMoveEvent(uint64 handler, anyID client, uint64, uint64 newChannel,
                                           int, const char*) {
    if (handler != managedHandler.load()) return;
    anyID own = 0;
    if (ts3.getClientID(handler, &own) == ERROR_ok && own == client) {
        ++channelRevision;
        closeAudio();
        currentChannel = newChannel;
        peerSessions.clear();
    } else if (peerSessions.remove(handler, client)) {
        ts3.requestInfoUpdate(handler, PLUGIN_CLIENT, client);
    }
}

SKY_EXPORT void ts3plugin_onClientMoveMovedEvent(uint64 handler, anyID client, uint64 oldChannel, uint64 newChannel,
                                                int visibility, anyID, const char*, const char*, const char* message) {
    ts3plugin_onClientMoveEvent(handler, client, oldChannel, newChannel, visibility, message);
}

SKY_EXPORT void ts3plugin_onClientKickFromChannelEvent(uint64 handler, anyID client, uint64 oldChannel, uint64 newChannel,
                                                       int visibility, anyID, const char*, const char*, const char* message) {
    ts3plugin_onClientMoveEvent(handler, client, oldChannel, newChannel, visibility, message);
}

SKY_EXPORT void ts3plugin_onTalkStatusChangeEvent(uint64 handler, int status, int, anyID client) {
    if (handler != managedHandler.load()) return;
    anyID own = 0;
    if (ts3.getClientID(handler, &own) != ERROR_ok || own != client) return;
    if (status == STATUS_TALKING && managesAudio(handler)) lastMicActivity = nowMs();
    talking = status == STATUS_TALKING;
}

SKY_EXPORT void ts3plugin_onEditCapturedVoiceDataEvent(uint64 handler, short* samples, int count,
                                                       int channels, int* edited) {
    if (!managesAudio(handler) || !(*edited & 2)) return;
    lastMicActivity = nowMs();
    const auto route = captureRoute.load();
    if (!fresh(handler) || route == CaptureRoute::blocked) {
        *edited &= ~2;
    } else if (route == CaptureRoute::silent) {
        // With no listeners the native talking indicator still follows PTT and voice activation.
        // The channel receives silence, never microphone audio.
        std::fill_n(samples, static_cast<size_t>(count) * channels, short(0));
        *edited |= 1;
    } else if ((route == CaptureRoute::radio) != radioHeld.load()) {
        *edited &= ~2;
    }
}

SKY_EXPORT void ts3plugin_onEditPostProcessVoiceDataEvent(uint64 handler, anyID client, short* samples,
                                                         int count, int channels, const unsigned int* speakers,
                                                         unsigned int* filled) {
    if (!managesAudio(handler) || count <= 0 || channels <= 0 || !*filled) return;
    auto mixes = std::atomic_load(&playback);
    if (!fresh(handler) || !mixes || channels > 32) {
        *filled = 0;
        return;
    }
    const auto route = mixes->find(client);
    if (route == mixes->end()) {
        *filled = 0;
        return;
    }
    *filled = prepareStereoVoice(samples, count, channels, speakers, *filled);
    const auto& mix = route->second;
    auto* history = mix.history.get();
    // Process a concurrent block independently so the audio callback never waits for filter state.
    if (history && (static_cast<size_t>(channels) > history->channels.size()
        || history->editing.test_and_set(std::memory_order_acquire))) {
        history = nullptr;
    }
    if (history) {
        const int64_t arrival = nowMs();
        if (history->channelCount != channels || arrival - history->lastAudio > 150) {
            history->channels = {};
            history->channelCount = channels;
        }
        history->lastAudio = arrival;
    }
    for (int channel = 0; channel < channels; ++channel) {
        if (!(*filled & (1u << channel))) continue;
        float gain = mix.gain;
        if (speakers[channel] == SPEAKER_FRONT_LEFT && mix.pan > 0) gain *= 1.0f - mix.pan;
        if (speakers[channel] == SPEAKER_FRONT_RIGHT && mix.pan < 0) gain *= 1.0f + mix.pan;
        sky::mixAudioChannel(samples + channel, count, channels, gain, mix.effect ? &*mix.effect : nullptr,
            history ? &history->channels[channel] : nullptr);
    }
    if (history) history->editing.clear(std::memory_order_release);
}
