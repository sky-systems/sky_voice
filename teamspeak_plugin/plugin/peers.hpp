#pragma once

#include <chrono>
#include <mutex>
#include <string>
#include <string_view>
#include <unordered_map>

#include "plugin_definitions.h"
#include "teamspeak/public_errors.h"
#include "teamspeak/public_rare_definitions.h"
#include "ts3_functions.h"

namespace sky {

class PeerSessions {
public:
    static bool validMarker(std::string_view marker) {
        return marker.size() == 32 && marker.find_first_not_of("0123456789abcdef") == std::string_view::npos;
    }

    void registerPlugin(const char* id) {
        std::lock_guard lock(mutex_);
        pluginId_ = id ? id : "";
    }

    bool begin(const TS3Functions& ts3, uint64 handler, anyID ownId, uint64 channel, std::string_view marker) {
        std::string pluginId;
        std::string message;
        {
            std::lock_guard lock(mutex_);
            if (pluginId_.empty()) return false;
            handler_ = handler;
            ownId_ = ownId;
            channel_ = channel;
            reply_ = std::string(replyPrefix) + std::string(marker);
            peers_.clear();
            pluginId = pluginId_;
            message = std::string(announcePrefix) + std::string(marker);
        }
        ts3.sendPluginCommand(handler, pluginId.c_str(), message.c_str(),
                              PluginCommandTarget_CURRENT_CHANNEL, nullptr, nullptr);
        return true;
    }

    void clear() {
        std::lock_guard lock(mutex_);
        handler_ = 0;
        peers_.clear();
    }

    void remove(uint64 handler, anyID peer) {
        std::lock_guard lock(mutex_);
        if (handler == handler_) peers_.erase(peer);
    }

    bool matches(anyID peer, std::string_view uid, std::string_view marker) const {
        std::lock_guard lock(mutex_);
        const auto it = peers_.find(peer);
        return it != peers_.end() && it->second.uid == uid && it->second.marker == marker;
    }

    void receive(const TS3Functions& ts3, uint64 handler, anyID peer, std::string_view uid, std::string_view message) {
        const bool announced = message.starts_with(announcePrefix);
        if (!announced && !message.starts_with(replyPrefix)) return;
        message.remove_prefix(announced ? announcePrefix.size() : replyPrefix.size());
        if (!peer || uid.empty() || !validMarker(message)) return;

        uint64 channel = 0;
        if (ts3.getChannelOfClient(handler, peer, &channel) != ERROR_ok) return;
        std::string pluginId;
        std::string reply;
        {
            std::lock_guard lock(mutex_);
            if (handler != handler_ || peer == ownId_ || channel != channel_) return;
            auto& observed = peers_[peer];
            observed.uid = uid;
            observed.marker = message;

            const auto now = Clock::now();
            if (announced && now - observed.lastReply >= std::chrono::seconds(1)) {
                observed.lastReply = now;
                pluginId = pluginId_;
                reply = reply_;
            }
        }
        if (reply.empty()) return;
        const anyID target[] = { peer, 0 };
        ts3.sendPluginCommand(handler, pluginId.c_str(), reply.c_str(), PluginCommandTarget_CLIENT, target, nullptr);
    }

private:
    using Clock = std::chrono::steady_clock;
    static constexpr std::string_view announcePrefix = "sky_voice:announce:";
    static constexpr std::string_view replyPrefix = "sky_voice:peer:";

    struct Peer {
        std::string uid;
        std::string marker;
        Clock::time_point lastReply{};
    };

    mutable std::mutex mutex_;
    std::string pluginId_;
    std::string reply_;
    uint64 handler_ = 0;
    uint64 channel_ = 0;
    anyID ownId_ = 0;
    std::unordered_map<anyID, Peer> peers_;
};

} // namespace sky
