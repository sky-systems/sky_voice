#include "bridge.hpp"
#include "peers.hpp"
#include "transport.hpp"

#include <algorithm>
#include <array>
#include <atomic>
#include <chrono>
#include <cmath>
#include <condition_variable>
#include <cstdint>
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
std::atomic<unsigned> revision{0};
std::atomic<uint64> managedHandler{0};
std::atomic<unsigned> channelRevision{0};
// A channel move invalidates TeamSpeak pass-through until the worker verifies the new channel.
std::atomic<int64_t> supportAudioRevision{-1};
std::atomic<int64_t> validUntil{0};
std::atomic<bool> listenerReady{false};
std::atomic<size_t> routedListeners{0};
constexpr int statusMenuId = 1;
enum class CaptureRoute { blocked, proximity, radio };
std::atomic<CaptureRoute> captureRoute{CaptureRoute::blocked};
std::atomic<bool> radioHeld{false};
std::atomic<bool> talking{false};
sky::PeerSessions peerSessions;

struct Link {
    uint64 handler = 0;
    unsigned revision = 0;
    std::shared_ptr<sky::Transport> transport;
    std::string server;
    std::string serverUid;
    std::string nickname;
    std::string channelNickname;
    uint64 channel = 0;
    std::string channelPassword;
    std::string marker;
    std::unordered_set<uint64> excludedChannels;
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

struct Mix {
    float gain;
    float pan;
    int filter;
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

void print(const std::string& message) {
    {
        std::lock_guard lock(control);
        diagnostics.lastNotice = message;
    }
    ts3.printMessageToCurrentTab(("[Sky Voice] " + message).c_str());
}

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
    std::atomic_store(&playback, std::shared_ptr<const Mixes>{});
}

bool supportAudio() {
    return supportAudioRevision.load() == channelRevision.load();
}

void report(const Link& link, const char* status, const char* message) {
    link.transport->setStatus(status);
    print(message);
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
    Audio(uint64 handler, uint64 previousChannel, uint64 channel, bool ownsConnection)
        : handler_(handler), previousChannel_(previousChannel), ownsConnection_(ownsConnection), channel_(channel) {
        talking = false;
        managedHandler = handler_;
    }

    ~Audio() {
        const bool keepConnection = supportAudio();
        clearChannelMove();
        reset();
        restoreNickname();
        peerSessions.end(ts3);
        auto identity = identify(handler_);
        if (!ownsConnection_ && identity && channel_ && identity->channel == channel_ && previousChannel_ != channel_) {
            ts3.requestClientMove(handler_, identity->id, previousChannel_, "", nullptr);
        }
        if (ownsConnection_ && !keepConnection) ts3.stopConnection(handler_, "");
        supportAudioRevision = -1;
        managedHandler = 0;
    }

    void reset() {
        closeAudio();
        talking = false;
        releaseRadioInput();
        if (targets_.empty()) return;
        anyID id = 0;
        if (ts3.getClientID(handler_, &id) == ERROR_ok) {
            const anyID empty[] = { 0 };
            ts3.requestClientSetWhisperList(handler_, id, nullptr, empty, nullptr);
        }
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
        std::vector<anyID> targets;
        if (frame.is_object()) {
            for (const auto& peer : frame.at("targets")) {
                auto id = peer.at(0).get<anyID>();
                if (id != identity.id && validPeer(id, peer)) targets.push_back(id);
            }
            for (const auto& entry : frame.at("mix")) {
                auto id = entry.at(0).get<anyID>();
                if (id == identity.id || !validPeer(id, entry)) continue;
                routes->emplace(id, Mix{
                    std::clamp(entry.at(3).get<float>(), 0.0f, 1.0f),
                    std::clamp(entry.at(4).get<float>(), -1.0f, 1.0f),
                    entry.at(5).get<int>()
                });
            }
        }
        std::atomic_store(&playback, std::shared_ptr<const Mixes>(std::move(routes)));
        validUntil = nowMs() + 1500;

        const bool radio = frame.is_object() && frame.value("force", false);
        if (targets != targets_) {
            captureRoute = CaptureRoute::blocked;
            routedListeners = 0;
            auto terminated = targets;
            terminated.push_back(0);
            if (ts3.requestClientSetWhisperList(handler_, identity.id, nullptr, terminated.data(), nullptr) != ERROR_ok) {
                releaseRadioInput();
                return;
            }
            targets_ = std::move(targets);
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
        if (targets_.empty()) captureRoute = CaptureRoute::blocked;
        else captureRoute = radio ? CaptureRoute::radio : CaptureRoute::proximity;
    }

private:
    bool validPeer(anyID id, const Json& route) const {
        const auto& uid = route.at(1).get_ref<const std::string&>();
        const auto& marker = route.at(2).get_ref<const std::string&>();
        uint64 channel = 0;
        return peerSessions.matches(id, uid, marker)
            && ts3.getChannelOfClient(handler_, id, &channel) == ERROR_ok && channel == channel_
            && peerUid(handler_, id) == uid;
    }

    void releaseRadioInput() {
        if (openedForRadio_ && setInput(handler_, INPUT_DEACTIVATED)) openedForRadio_ = false;
    }

    uint64 handler_;
    uint64 previousChannel_;
    bool ownsConnection_;
    uint64 channel_;
    bool openedForRadio_ = false;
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

void runLink(Link link, std::stop_token stop) {
    link.handler = findConnectedServer(link.serverUid);
    if (!link.handler && link.server.empty()) {
        report(link, "server_unavailable", "Waiting for the configured TeamSpeak server.");
        while (!link.handler && !interrupted(stop, link)) {
            waitForLink(link, stop, 500ms);
            link.handler = findConnectedServer(link.serverUid);
        }
    }
    if (interrupted(stop, link)) return;

    const bool ownsConnection = !link.handler;
    if (ownsConnection) {
        const auto result = ts3.guiConnect(PLUGIN_CONNECT_TAB_NEW_IF_CURRENT_CONNECTED, "Sky Voice",
            link.server.c_str(), "", link.nickname.c_str(), "", "", "", "", "", "", "", "", "", &link.handler);
        if (result != ERROR_ok || !link.handler) {
            report(link, "server_unavailable", "Could not open the TeamSpeak server configured by FiveM.");
            return;
        }
    }

    auto initial = identify(link.handler);
    const auto deadline = nowMs() + 10'000;
    while (!initial && !interrupted(stop, link) && nowMs() < deadline) {
        waitForLink(link, stop, 150ms);
        initial = identify(link.handler);
    }
    if (interrupted(stop, link) || !initial || initial->server != link.serverUid) {
        if (ownsConnection) ts3.stopConnection(link.handler, "");
        if (!interrupted(stop, link)) report(link, "server_unavailable", "Could not verify the configured TeamSpeak server UID.");
        return;
    }

    Audio audio(link.handler, initial->channel, link.channel, ownsConnection);
    anyID pairedId = 0;
    unsigned pairedChannelRevision = 0;
    int frameRevision = -1;
    auto lastInChannel = nowMs();
    int64_t nextMove = 0;
    bool paused = false;
    while (!interrupted(stop, link)) {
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
                        link.transport->setStatus("session_failed");
                        print("Voice connection failed (" + reply.value("error", std::string("connection_error")) + ").");
                        break;
                    }
                    pairedId = identity->id;
                    pairedChannelRevision = enteredChannel;
                    frameRevision = -1;
                    if (channelRevision.load() != enteredChannel) continue;
                    if (!peerSessions.begin(ts3, link.handler, identity->id, link.channel, link.marker)) {
                        report(link, "session_failed", "Could not start the TeamSpeak plugin session.");
                        break;
                    }
                    audio.applyNickname(link.channelNickname);
                    report(link, "connecting", "Linked to FiveM voice.");
                }

                auto poll = Json{
                    {"action", "poll"}, {"revision", frameRevision},
                    {"status", {talking.load(), microphoneEnabled(link.handler),
                                selfInt(link.handler, CLIENT_OUTPUT_MUTED, 1) == 0}}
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
            runLink(link, stop);
        } catch (const std::exception& error) {
            report(link, "session_failed", error.what());
        }
        link.transport->close();
    }
}

bool acceptBootstrap(const Json& message, const std::shared_ptr<sky::Transport>& transport) {
    if (!message.is_object() || !message.contains("version") || message["version"] != sky::protocolVersion
        || !message.contains("channel") || !message["channel"].is_number_unsigned()) return false;
    for (const auto* key : { "server", "serverUid", "channelPassword", "marker", "nickname" }) {
        if (!message.contains(key) || !message.at(key).is_string()) return false;
    }

    Link link;
    link.transport = transport;
    link.server = message.at("server").get<std::string>();
    link.serverUid = message.at("serverUid").get<std::string>();
    link.nickname = message.at("nickname").get<std::string>();
    if (message.contains("channelNickname") && message["channelNickname"].is_string()) {
        link.channelNickname = message["channelNickname"].get<std::string>();
        if (link.channelNickname.size() > 120) return false;
    }
    link.channel = message.at("channel").get<uint64>();
    link.channelPassword = message.at("channelPassword").get<std::string>();
    link.marker = message.at("marker").get<std::string>();
    if (link.server.size() > 253 || link.serverUid.empty() || link.serverUid.size() > 64 || !link.channel
        || !sky::PeerSessions::validMarker(link.marker) || link.nickname.empty() || link.nickname.size() > 120) return false;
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
void printStatus(uint64 selectedHandler) {
    Diagnostics status;
    {
        std::lock_guard lock(control);
        status = diagnostics;
    }
    auto transport = status.transport.lock();
    const auto activeHandler = managedHandler.load();
    const auto handler = activeHandler ? activeHandler : selectedHandler;
    const auto identity = handler ? identify(handler) : std::nullopt;

    std::string report = "[Sky Voice] Test / Status · v" SKY_STRING(SKY_VOICE_VERSION);
    report += "\nLocal WebSocket (127.0.0.1:" + std::to_string(sky::bridge::port) + ") ";
    report += listenerReady ? "Listening" : "Unavailable";
    report += "\nFiveM connection ";
    report += transport && transport->connected() ? "Connected" : "Waiting";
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
    } else {
        report += "\nVoice routing waiting";
    }
    if (!status.lastNotice.empty()) report += "\nLast notice " + status.lastNotice;
    ts3.printMessageToCurrentTab(report.c_str());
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
    auto** menu = static_cast<PluginMenuItem**>(std::calloc(2, sizeof(PluginMenuItem*)));
    if (!menu) return;
    auto* entry = static_cast<PluginMenuItem*>(std::calloc(1, sizeof(PluginMenuItem)));
    if (!entry) {
        std::free(menu);
        return;
    }
    entry->type = PLUGIN_MENU_TYPE_GLOBAL;
    entry->id = statusMenuId;
    constexpr char label[] = "Test / Status";
    std::memcpy(entry->text, label, sizeof(label));
    menu[0] = entry;
    *items = menu;
}

SKY_EXPORT void ts3plugin_onMenuItemEvent(uint64 handler, PluginMenuType type, int id, uint64) {
    if (type == PLUGIN_MENU_TYPE_GLOBAL && id == statusMenuId && ts3.printMessageToCurrentTab) printStatus(handler);
}

SKY_EXPORT void ts3plugin_setFunctionPointers(const TS3Functions functions) {
    ts3 = functions;
}

SKY_EXPORT int ts3plugin_init() {
    worker = std::jthread(run);
    discovery = std::jthread([](std::stop_token stop) {
        const bool ran = sky::bridge::listen(stop, serveBridge, [] { listenerReady = true; });
        listenerReady = false;
        if (!ran && ts3.printMessageToCurrentTab) {
            print("The local FiveM WebSocket could not start on port 30129.");
        }
    });
    return 0;
}

SKY_EXPORT void ts3plugin_shutdown() {
    closeAudio();
    discovery.request_stop();
    if (discovery.joinable()) discovery.join();
    worker.request_stop();
    wake.notify_all();
    if (worker.joinable()) worker.join();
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
        peerSessions.clear();
        talking = false;
    }
}

SKY_EXPORT void ts3plugin_onClientMoveEvent(uint64 handler, anyID client, uint64, uint64,
                                           int, const char*) {
    if (handler != managedHandler.load()) return;
    anyID own = 0;
    if (ts3.getClientID(handler, &own) == ERROR_ok && own == client) {
        ++channelRevision;
        closeAudio();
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
    if (ts3.getClientID(handler, &own) == ERROR_ok && own == client) talking = status == STATUS_TALKING;
}

SKY_EXPORT void ts3plugin_onEditCapturedVoiceDataEvent(uint64 handler, short* samples, int count,
                                                       int channels, int* edited) {
    if (handler != managedHandler.load() || supportAudio()) return;
    const auto route = captureRoute.load();
    if (!fresh(handler) || route == CaptureRoute::blocked || (route == CaptureRoute::radio) != radioHeld.load()) {
        std::fill_n(samples, static_cast<size_t>(count) * channels, short(0));
        *edited = 1;
    }
}

SKY_EXPORT void ts3plugin_onEditPostProcessVoiceDataEvent(uint64 handler, anyID client, short* samples,
                                                         int count, int channels, const unsigned int* speakers,
                                                         unsigned int*) {
    if (handler != managedHandler.load() || supportAudio()) return;
    auto mixes = std::atomic_load(&playback);
    if (!fresh(handler) || !mixes || !mixes->contains(client)) {
        std::fill_n(samples, static_cast<size_t>(count) * channels, short(0));
        return;
    }
    const auto& mix = mixes->at(client);
    for (int channel = 0; channel < channels; ++channel) {
        float gain = mix.gain;
        if (speakers[channel] == SPEAKER_FRONT_LEFT && mix.pan > 0) gain *= 1.0f - mix.pan;
        if (speakers[channel] == SPEAKER_FRONT_RIGHT && mix.pan < 0) gain *= 1.0f + mix.pan;
        float previous = samples[channel];
        for (int sample = 0; sample < count; ++sample) {
            auto& current = samples[sample * channels + channel];
            float value = current;
            if (mix.filter == 1) value = std::clamp(value * 1.5f - previous * 0.6f, -12500.0f, 12500.0f);
            if (mix.filter == 2) value = value * 0.7f + previous * 0.3f;
            previous = current;
            current = static_cast<short>(std::clamp(value * gain, -32768.0f, 32767.0f));
        }
    }
}
