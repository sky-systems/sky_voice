#pragma once

#include <atomic>
#include <chrono>
#include <condition_variable>
#include <cstdint>
#include <mutex>
#include <string>
#include <string_view>
#include <utility>

#include "json.hpp"

namespace sky {
using Json = nlohmann::json;
constexpr unsigned protocolVersion = 3;

class Transport {
public:
    bool connected() const { return connected_; }
    const char* status() const { return status_; }
    void setStatus(const char* status) { status_ = status; }

    void close() {
        std::lock_guard lock(mutex_);
        connected_ = false;
        changed_.notify_all();
    }

    Json post(Json body) {
        std::unique_lock lock(mutex_);
        if (!connected_) return Json::object();
        response_ = Json{};
        body["version"] = protocolVersion;
        request_ = Json{{"id", ++id_}, {"body", std::move(body)}}.dump();

        if (!changed_.wait_for(lock, std::chrono::seconds(6), [&] { return response_.is_object() || !connected_; })) {
            connected_ = false;
        }
        if (!connected_) return Json::object();
        return std::exchange(response_, Json{});
    }

    std::string takeRequest() {
        std::lock_guard lock(mutex_);
        return std::exchange(request_, {});
    }

    void receive(Json message) {
        if (!message.contains("id") || !message["id"].is_number_unsigned() || !message.contains("body")
            || !message["body"].is_object()) return;
        std::lock_guard lock(mutex_);
        if (!connected_ || !id_ || message["id"] != id_) return;
        response_ = std::move(message["body"]);
        changed_.notify_all();
    }

private:
    std::mutex mutex_;
    std::condition_variable changed_;
    std::atomic<bool> connected_{true};
    std::atomic<const char*> status_{nullptr};
    uint64_t id_ = 0;
    std::string request_;
    Json response_;
};
} // namespace sky
