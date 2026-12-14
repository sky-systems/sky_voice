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
            marker_ = marker;
            peers_.clear();
            replyPending_ = false;
            pluginId = pluginId_;
            message = std::string(announcePrefix) + std::string(marker);
        }
        ts3.sendPluginCommand(handler, pluginId.c_str(), message.c_str(),
                              PluginCommandTarget_CURRENT_CHANNEL, nullptr, nullptr);
        return true;
    }

    void clear() {
        std::lock_guard lock(mutex_);
        reset();
    }

    void end(const TS3Functions& ts3) {
        uint64 handler, channel;
        anyID own;
        std::string pluginId, message;
        {
            std::lock_guard lock(mutex_);
            if (!handler_) return;
            handler = handler_;
            channel = channel_;
            own = ownId_;
            pluginId = pluginId_;
            message = std::string(leavePrefix) + marker_;
            reset();
        }
        uint64 current = 0;
        if (ts3.getChannelOfClient(handler, own, &current) == ERROR_ok && current == channel) {
            ts3.sendPluginCommand(handler, pluginId.c_str(), message.c_str(),
                                  PluginCommandTarget_CURRENT_CHANNEL, nullptr, nullptr);
        }
    }

    bool remove(uint64 handler, anyID peer) {
        std::lock_guard lock(mutex_);
        return handler == handler_ && peers_.erase(peer) != 0;
    }

    bool active(uint64 handler, anyID peer, std::string_view uid) const {
        std::lock_guard lock(mutex_);
        if (handler != handler_) return false;
        if (peer == ownId_) return true;
        const auto it = peers_.find(peer);
        return it != peers_.end() && it->second.uid == uid;
    }

    bool matches(anyID peer, std::string_view uid, std::string_view marker) const {
        std::lock_guard lock(mutex_);
        const auto it = peers_.find(peer);
        return it != peers_.end() && it->second.uid == uid && it->second.marker == marker;
    }

    void flushReply(const TS3Functions& ts3, uint64 handler) {
        std::string pluginId, reply;
        uint64 channel;
        anyID own;
        {
            std::lock_guard lock(mutex_);
            const auto now = Clock::now();
            if (handler != handler_ || !replyPending_ || now < nextReply_) return;
            replyPending_ = false;
            nextReply_ = now + std::chrono::seconds(1);
            pluginId = pluginId_;
            reply = std::string(replyPrefix) + marker_;
            channel = channel_;
            own = ownId_;
        }
        uint64 current = 0;
        if (ts3.getChannelOfClient(handler, own, &current) == ERROR_ok && current == channel) {
            ts3.sendPluginCommand(handler, pluginId.c_str(), reply.c_str(),
                                  PluginCommandTarget_CURRENT_CHANNEL, nullptr, nullptr);
        }
    }

    void receive(const TS3Functions& ts3, uint64 handler, anyID peer, std::string_view uid, std::string_view message) {
        const bool announced = message.starts_with(announcePrefix);
        const bool leaving = message.starts_with(leavePrefix);
        if (!announced && !leaving && !message.starts_with(replyPrefix)) return;
        const auto prefix = announced ? announcePrefix : leaving ? leavePrefix : replyPrefix;
        message.remove_prefix(prefix.size());
        if (!peer || uid.empty() || !validMarker(message)) return;

        uint64 channel = 0;
        if (ts3.getChannelOfClient(handler, peer, &channel) != ERROR_ok) return;
        bool changed;
        {
            std::lock_guard lock(mutex_);
            if (handler != handler_ || peer == ownId_ || channel != channel_) return;
            if (leaving) {
                const auto it = peers_.find(peer);
                changed = it != peers_.end() && it->second.uid == uid && it->second.marker == message;
                if (changed) peers_.erase(it);
            } else {
                auto& observed = peers_[peer];
                changed = observed.uid != uid || observed.marker != message;
                observed.uid = uid;
                observed.marker = message;

                if (announced) replyPending_ = true;
            }
        }
        if (changed) ts3.requestInfoUpdate(handler, PLUGIN_CLIENT, peer);
    }

private:
    using Clock = std::chrono::steady_clock;
    static constexpr std::string_view announcePrefix = "sky_voice:announce:";
    static constexpr std::string_view replyPrefix = "sky_voice:peer:";
    static constexpr std::string_view leavePrefix = "sky_voice:leave:";

    void reset() {
        handler_ = 0;
        marker_.clear();
        peers_.clear();
        replyPending_ = false;
    }

    struct Peer {
        std::string uid;
        std::string marker;
    };

    mutable std::mutex mutex_;
    std::string pluginId_;
    std::string marker_;
    bool replyPending_ = false;
    Clock::time_point nextReply_{};
    uint64 handler_ = 0;
    uint64 channel_ = 0;
    anyID ownId_ = 0;
    std::unordered_map<anyID, Peer> peers_;
};

} // namespace sky
