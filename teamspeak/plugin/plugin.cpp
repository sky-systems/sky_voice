#include "discovery.hpp"
#include "transport.hpp"

#include <algorithm>
#include <atomic>
#include <chrono>
#include <cmath>
#include <condition_variable>
#include <cstdint>
#include <memory>
#include <mutex>
#include <optional>
#include <thread>
#include <unordered_map>
#include <vector>

#include "plugin_definitions.h"
#include "teamspeak/public_definitions.h"
#include "teamspeak/public_errors.h"
#include "ts3_functions.h"

#define SKY_EXPORT extern "C" __declspec(dllexport)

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
std::atomic<int64_t> validUntil{0};
std::atomic<bool> captureAllowed{false};
std::atomic<bool> talking{false};
std::string receivedProof;

struct Link {
    uint64 handler = 0;
    unsigned revision = 0;
    std::string endpoint;
    std::string server;
    std::string serverUid;
    std::string nickname;
    std::string code;
};
std::optional<Link> queued;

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

struct Session {
    std::string token;
    anyID id = 0;
    uint64 channel = 0;
    bool voiceActivation = false;
};

int64_t nowMs() {
    return std::chrono::duration_cast<std::chrono::milliseconds>(
        std::chrono::steady_clock::now().time_since_epoch()).count();
}

void print(const std::string& message) {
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

void setInput(uint64 handler, int value) {
    if (ts3.setClientSelfVariableAsInt(handler, CLIENT_INPUT_DEACTIVATED, value) == ERROR_ok) {
        ts3.flushClientSelfUpdates(handler, nullptr);
    }
}

void closeAudio() {
    captureAllowed = false;
    validUntil = 0;
    std::atomic_store(&playback, std::shared_ptr<const Mixes>{});
}

bool interrupted(std::stop_token stop, const Link& link) {
    return stop.stop_requested() || revision.load() != link.revision;
}

std::optional<Session> authenticate(const sky::Transport& transport, const Identity& identity,
                                   const Link& link, const Session& previous, std::stop_token stop) {
    {
        std::lock_guard lock(control);
        receivedProof.clear();
    }
    auto body = identity.fields();
    body["action"] = "pair";
    if (previous.token.empty()) body["code"] = link.code;
    else body["token"] = previous.token;
    auto response = transport.post(std::move(body));
    if (response.value("httpStatus", 0) != 200) {
        print("Pairing failed (" + response.value("error", std::string("gateway_error")) + ").");
        return {};
    }
    std::string proof;
    {
        std::unique_lock lock(control);
        wake.wait_for(lock, 2s, [&] { return !receivedProof.empty() || interrupted(stop, link); });
        proof = std::move(receivedProof);
    }
    if (proof.empty() || interrupted(stop, link)) {
        if (!interrupted(stop, link)) print("TeamSpeak did not deliver the private pairing message.");
        return {};
    }
    response = transport.post({ {"action", "prove"}, {"challenge", response.at("challenge")},
                                {"proof", proof} });
    if (response.value("httpStatus", 0) != 200) {
        print("Pairing failed (" + response.value("error", std::string("gateway_error")) + ").");
        return {};
    }
    return Session{ response.at("token").get<std::string>(), identity.id,
                    response.at("channel").get<uint64>(), response.at("voiceActivation").get<bool>() };
}

class Audio {
public:
    Audio(uint64 handler, uint64 previousChannel, bool ownsConnection)
        : handler_(handler), previousChannel_(previousChannel), ownsConnection_(ownsConnection) {
        savedInput_ = selfInt(handler_, CLIENT_INPUT_DEACTIVATED, INPUT_DEACTIVATED);
        char* value = nullptr;
        if (ts3.getPreProcessorConfigValue(handler_, "vad", &value) == ERROR_ok) {
            savedVad_ = takeString(value);
        }
        setInput(handler_, INPUT_DEACTIVATED);
        talking = false;
        managedHandler = handler_;
    }

    ~Audio() {
        closeAudio();
        auto identity = identify(handler_);
        if (identity) {
            clearTargets(identity->id);
            if (!ownsConnection_ && channel_ && identity->channel == channel_ && previousChannel_ != channel_) {
                ts3.requestClientMove(handler_, identity->id, previousChannel_, "", nullptr);
            }
            restoreVad();
            setInput(handler_, savedInput_);
        }
        if (ownsConnection_) ts3.stopConnection(handler_, "");
        managedHandler = 0;
        talking = false;
    }

    void reset() {
        closeAudio();
        talking = false;
        setInput(handler_, INPUT_DEACTIVATED);
        input_ = INPUT_DEACTIVATED;
        targets_.clear();
    }

    void setChannel(uint64 channel) {
        channel_ = channel;
    }

    void apply(const Json& frame, const Identity& identity, bool voiceActivation) {
        auto routes = std::make_shared<Mixes>();
        std::vector<anyID> targets;
        if (frame.is_object()) {
            for (const auto& peer : frame.at("targets")) {
                auto id = peer.at(0).get<anyID>();
                if (id != identity.id && peerUid(handler_, id) == peer.at(1).get<std::string>()) targets.push_back(id);
            }
            for (const auto& entry : frame.at("mix")) {
                auto id = entry.at(0).get<anyID>();
                if (id == identity.id || peerUid(handler_, id) != entry.at(1).get<std::string>()) continue;
                routes->emplace(id, Mix{
                    std::clamp(entry.at(2).get<float>(), 0.0f, 1.0f),
                    std::clamp(entry.at(3).get<float>(), -1.0f, 1.0f),
                    entry.at(4).get<int>()
                });
            }
        }
        std::atomic_store(&playback, std::shared_ptr<const Mixes>(std::move(routes)));
        validUntil = nowMs() + 1500;

        const bool force = frame.is_object() && frame.value("force", false);
        const int vad = force ? 0 : (voiceActivation ? 1 : -1);
        auto input = !targets.empty() && (force || voiceActivation) ? INPUT_ACTIVE : INPUT_DEACTIVATED;
        if (targets != targets_ || input != input_ || vad != vad_) {
            captureAllowed = false;
            setInput(handler_, INPUT_DEACTIVATED);
            if (targets != targets_) {
                if (targets.empty()) {
                    clearTargets(identity.id);
                } else {
                    auto terminated = targets;
                    terminated.push_back(0);
                    if (ts3.requestClientSetWhisperList(handler_, identity.id, nullptr, terminated.data(), nullptr) != ERROR_ok) {
                        input_ = INPUT_DEACTIVATED;
                        return;
                    }
                }
                targets_ = std::move(targets);
            }
            if (vad != vad_) {
                if (vad == -1) restoreVad();
                else if (!savedVad_.empty()) ts3.setPreProcessorConfigValue(handler_, "vad", vad ? "true" : "false");
                vad_ = vad;
            }
            input_ = input;
            if (input_ == INPUT_ACTIVE) setInput(handler_, INPUT_ACTIVE);
        }
        captureAllowed = input_ == INPUT_ACTIVE;
    }

private:
    void clearTargets(anyID id) const {
        const anyID empty[] = { 0 };
        ts3.requestClientSetWhisperList(handler_, id, nullptr, empty, nullptr);
    }

    void restoreVad() const {
        if (!savedVad_.empty()) ts3.setPreProcessorConfigValue(handler_, "vad", savedVad_.c_str());
    }

    uint64 handler_;
    uint64 previousChannel_;
    bool ownsConnection_;
    uint64 channel_ = 0;
    int savedInput_ = INPUT_DEACTIVATED;
    int input_ = INPUT_DEACTIVATED;
    int vad_ = -1;
    std::string savedVad_;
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

void runLink(Link link, std::stop_token stop) {
    sky::Transport transport(link.endpoint);
    link.handler = findConnectedServer(link.serverUid);
    bool ownsConnection = false;
    if (!link.handler) {
        const auto result = ts3.guiConnect(PLUGIN_CONNECT_TAB_NEW_IF_CURRENT_CONNECTED, "Sky Voice",
            link.server.c_str(), "", link.nickname.c_str(), "", "", "", "", "", "", "", "", "", &link.handler);
        if (result != ERROR_ok || !link.handler) {
            print("Could not open the TeamSpeak server configured by FiveM.");
            return;
        }
        ownsConnection = true;
    }

    auto initial = identify(link.handler);
    const auto deadline = nowMs() + 10'000;
    while (!initial && !interrupted(stop, link) && nowMs() < deadline) {
        std::unique_lock lock(control);
        wake.wait_for(lock, 150ms, [&] { return interrupted(stop, link); });
        lock.unlock();
        initial = identify(link.handler);
    }
    if (interrupted(stop, link) || !initial || initial->server != link.serverUid) {
        if (ownsConnection) ts3.stopConnection(link.handler, "");
        if (!interrupted(stop, link)) print("Could not verify the configured TeamSpeak server.");
        return;
    }

    Audio audio(link.handler, initial->channel, ownsConnection);
    Session session;
    int frameRevision = -1;
    auto lastSuccess = nowMs();
    bool reportedLoss = false;
    while (!interrupted(stop, link)) {
        auto identity = identify(link.handler);
        if (identity && identity->server != initial->server) break;
        try {
            if (identity && (session.token.empty() || session.id != identity->id)) {
                auto paired = authenticate(transport, *identity, link, session, stop);
                if (!paired) break;
                session = std::move(*paired);
                audio.setChannel(session.channel);
                audio.reset();
                frameRevision = -1;
                print("Linked to FiveM voice.");
                identity = identify(link.handler);
            }
            if (identity && identity->id == session.id && identity->channel == session.channel) {
                auto poll = identity->fields();
                poll["action"] = "poll";
                poll["token"] = session.token;
                poll["revision"] = frameRevision;
                poll["status"] = { talking.load(), selfInt(link.handler, CLIENT_INPUT_MUTED, 1) == 0,
                                    selfInt(link.handler, CLIENT_OUTPUT_MUTED, 1) == 0 };
                auto response = transport.post(std::move(poll));
                if (interrupted(stop, link)) break;
                if (response.value("httpStatus", 0) != 200) {
                    print("Voice session expired. Run the FiveM link command again.");
                    break;
                }
                const auto current = identify(link.handler);
                if (!current || current->id != session.id || current->channel != session.channel
                    || current->server != initial->server) {
                    audio.reset();
                    continue;
                }
                const auto& frame = response.at("frame");
                frameRevision = response.at("revision").get<int>();
                const bool activation = frame.is_object()
                    && frame.value("voiceActivation", session.voiceActivation);
                audio.apply(frame, *current, activation);
                lastSuccess = nowMs();
                if (reportedLoss) print("Voice connection restored.");
                reportedLoss = false;
                continue;
            }
        } catch (const std::exception& error) {
            if (session.token.empty()) throw;
            if (!reportedLoss) print(error.what());
            reportedLoss = true;
        }

        audio.reset();
        if (nowMs() - lastSuccess > 25'000) {
            print("Voice connection lost. Run the FiveM link command again.");
            break;
        }
        std::unique_lock lock(control);
        wake.wait_for(lock, 400ms, [&] { return interrupted(stop, link); });
    }
    audio.reset();
    if (!session.token.empty() && !reportedLoss) {
        try {
            transport.post({ {"action", "leave"}, {"token", session.token} });
        } catch (const std::exception&) {
            // The gateway expires the session if it cannot receive the leave request.
        }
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
            print(error.what());
        }
    }
}

bool acceptDiscovery(std::string_view data) {
    auto message = Json::parse(data, nullptr, false);
    if (!message.is_object()) return false;
    for (const auto* key : { "endpoint", "server", "serverUid", "nickname", "ticket" }) {
        if (!message.contains(key) || !message.at(key).is_string()) return false;
    }

    Link link;
    link.endpoint = message.at("endpoint").get<std::string>();
    link.server = message.at("server").get<std::string>();
    link.serverUid = message.at("serverUid").get<std::string>();
    link.nickname = message.at("nickname").get<std::string>();
    link.code = message.at("ticket").get<std::string>();
    if (!link.endpoint.starts_with("https://") || link.endpoint.size() > 253
        || link.server.empty() || link.server.size() > 253 || link.serverUid.empty() || link.serverUid.size() > 64
        || link.nickname.empty() || link.nickname.size() > 120 || link.code.size() != 20
        || !std::all_of(link.code.begin(), link.code.end(), [](unsigned char ch) {
            return (ch >= '0' && ch <= '9') || (ch >= 'a' && ch <= 'f');
        })) return false;

    std::lock_guard lock(control);
    link.revision = ++revision;
    queued = std::move(link);
    closeAudio();
    wake.notify_all();
    return true;
}

bool fresh(uint64 handler) {
    return managedHandler.load() == handler && validUntil.load() > nowMs();
}
} // namespace

SKY_EXPORT const char* ts3plugin_name() { return "Sky Voice"; }
SKY_EXPORT const char* ts3plugin_version() { return "0.1.0"; }
SKY_EXPORT int ts3plugin_apiVersion() { return 26; }
SKY_EXPORT const char* ts3plugin_author() { return "Sky Systems"; }
SKY_EXPORT const char* ts3plugin_description() { return "Voice chat for FiveM."; }

SKY_EXPORT void ts3plugin_setFunctionPointers(const TS3Functions functions) {
    ts3 = functions;
}

SKY_EXPORT int ts3plugin_init() {
    worker = std::jthread(run);
    discovery = std::jthread([](std::stop_token stop) {
        if (!sky::discovery::listen(stop, acceptDiscovery) && ts3.printMessageToCurrentTab) {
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

SKY_EXPORT int ts3plugin_onTextMessageEvent(uint64 handler, anyID mode, anyID, anyID, const char*, const char*,
                                           const char* message, int) {
    const std::string_view prefix = "skyvoice-proof:";
    std::string_view text(message ? message : "");
    if (handler != managedHandler.load() || mode != TextMessageTarget_CLIENT || !text.starts_with(prefix)
        || text.size() != prefix.size() + 32) return 0;
    std::lock_guard lock(control);
    receivedProof.assign(text.substr(prefix.size()));
    wake.notify_all();
    return 1;
}

SKY_EXPORT void ts3plugin_onConnectStatusChangeEvent(uint64 handler, int status, unsigned int) {
    if (handler == managedHandler.load() && status == STATUS_DISCONNECTED) {
        closeAudio();
        talking = false;
    }
}

SKY_EXPORT void ts3plugin_onClientMoveEvent(uint64 handler, anyID client, uint64, uint64,
                                           int, const char*) {
    if (handler != managedHandler.load()) return;
    anyID own = 0;
    if (ts3.getClientID(handler, &own) == ERROR_ok && own == client) closeAudio();
}

SKY_EXPORT void ts3plugin_onTalkStatusChangeEvent(uint64 handler, int status, int, anyID client) {
    if (handler != managedHandler.load()) return;
    anyID own = 0;
    if (ts3.getClientID(handler, &own) == ERROR_ok && own == client) talking = status == STATUS_TALKING;
}

SKY_EXPORT void ts3plugin_onEditCapturedVoiceDataEvent(uint64 handler, short* samples, int count,
                                                       int channels, int* edited) {
    if (handler == managedHandler.load() && (!fresh(handler) || !captureAllowed.load())) {
        std::fill_n(samples, static_cast<size_t>(count) * channels, short(0));
        *edited = 1;
    }
}

SKY_EXPORT void ts3plugin_onEditPostProcessVoiceDataEvent(uint64 handler, anyID client, short* samples,
                                                         int count, int channels, const unsigned int* speakers,
                                                         unsigned int*) {
    if (handler != managedHandler.load()) return;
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
