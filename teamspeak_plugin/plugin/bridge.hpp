#pragma once

#include <winsock2.h>
#include <windows.h>
#include <bcrypt.h>
#include <wincrypt.h>

#include <algorithm>
#include <array>
#include <cctype>
#include <chrono>
#include <cstdint>
#include <optional>
#include <stop_token>
#include <string>
#include <string_view>
#include <unordered_map>

namespace sky {
namespace bridge {

constexpr unsigned short port = 30129;
constexpr size_t messageLimit = 512 * 1024;

class Socket {
public:
    explicit Socket(SOCKET value) : value_(value) {}
    ~Socket() { if (value_ != INVALID_SOCKET) closesocket(value_); }
    Socket(const Socket&) = delete;
    Socket& operator=(const Socket&) = delete;
    operator SOCKET() const { return value_; }

private:
    SOCKET value_;
};

using Clock = std::chrono::steady_clock;

struct Winsock {
    bool ready = false;
    Winsock() {
        WSADATA data{};
        ready = WSAStartup(MAKEWORD(2, 2), &data) == 0;
    }
    ~Winsock() { if (ready) WSACleanup(); }
};

inline bool readable(SOCKET socket, long milliseconds) {
    fd_set readers;
    FD_ZERO(&readers);
    FD_SET(socket, &readers);
    timeval timeout{ milliseconds / 1000, (milliseconds % 1000) * 1000 };
    return select(0, &readers, nullptr, nullptr, &timeout) == 1;
}

inline bool readExact(SOCKET socket, char* buffer, size_t count, Clock::time_point deadline,
                      std::stop_token stop) {
    while (count != 0 && !stop.stop_requested() && Clock::now() < deadline) {
        if (!readable(socket, 100)) continue;
        const auto size = recv(socket, buffer, static_cast<int>(count), 0);
        if (size <= 0) return false;
        buffer += size;
        count -= static_cast<size_t>(size);
    }
    return count == 0;
}

inline bool sendAll(SOCKET socket, std::string_view message) {
    while (!message.empty()) {
        const auto size = send(socket, message.data(), static_cast<int>(message.size()), 0);
        if (size <= 0) return false;
        message.remove_prefix(static_cast<size_t>(size));
    }
    return true;
}

inline std::string lower(std::string_view value) {
    std::string result(value);
    std::transform(result.begin(), result.end(), result.begin(), [](unsigned char ch) {
        return static_cast<char>(std::tolower(ch));
    });
    return result;
}

inline std::string_view trim(std::string_view value) {
    const auto first = value.find_first_not_of(" \t");
    if (first == std::string_view::npos) return {};
    return value.substr(first, value.find_last_not_of(" \t") - first + 1);
}

inline std::string acceptKey(std::string_view key) {
    std::string input(key);
    input += "258EAFA5-E914-47DA-95CA-C5AB0DC85B11";
    BCRYPT_ALG_HANDLE algorithm{};
    std::array<unsigned char, 20> digest{};
    if (BCryptOpenAlgorithmProvider(&algorithm, BCRYPT_SHA1_ALGORITHM, nullptr, 0) != 0) return {};
    const auto status = BCryptHash(algorithm, nullptr, 0, reinterpret_cast<PUCHAR>(input.data()),
                                   static_cast<ULONG>(input.size()), digest.data(), digest.size());
    BCryptCloseAlgorithmProvider(algorithm, 0);
    if (status != 0) return {};
    char encoded[48]{};
    DWORD size = sizeof(encoded);
    if (!CryptBinaryToStringA(digest.data(), digest.size(), CRYPT_STRING_BASE64 | CRYPT_STRING_NOCRLF,
                              encoded, &size)) return {};
    return encoded;
}

inline bool upgrade(SOCKET socket, Clock::time_point deadline, std::stop_token stop) {
    std::string request;
    char ch;
    while (request.size() < 4096 && readExact(socket, &ch, 1, deadline, stop)) {
        request.push_back(ch);
        if (request.ends_with("\r\n\r\n")) break;
    }
    if (!request.starts_with("GET /sky-voice HTTP/1.1\r\n") || !request.ends_with("\r\n\r\n")) return false;

    std::unordered_map<std::string, std::string_view> headers;
    std::string_view remaining(request);
    remaining.remove_prefix(remaining.find("\r\n") + 2);
    while (!remaining.starts_with("\r\n")) {
        const auto end = remaining.find("\r\n");
        if (end == std::string_view::npos) return false;
        const auto field = remaining.substr(0, end);
        const auto colon = field.find(':');
        if (colon == std::string_view::npos) return false;
        headers.emplace(lower(field.substr(0, colon)), trim(field.substr(colon + 1)));
        remaining.remove_prefix(end + 2);
    }

    auto key = headers["sec-websocket-key"];
    if (headers["origin"] != "https://cfx-nui-sky_voice"
        || headers["host"] != "127.0.0.1:30129"
        || lower(headers["upgrade"]) != "websocket" || headers["sec-websocket-version"] != "13"
        || key.size() != 24 || !key.ends_with("==")) return false;
    const auto accepted = acceptKey(key);
    if (accepted.empty()) return false;
    return sendAll(socket, "HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\n"
                           "Connection: Upgrade\r\nSec-WebSocket-Accept: " + accepted + "\r\n\r\n");
}

inline bool writeFrame(SOCKET socket, unsigned char opcode, std::string_view message) {
    std::string packet(1, char(0x80 | opcode));
    const auto size = uint64_t(message.size());
    if (size < 126) {
        packet.push_back(char(size));
    } else {
        const int length = size <= 0xffff ? 2 : 8;
        packet.push_back(char(length == 2 ? 126 : 127));
        for (int shift = (length - 1) * 8; shift >= 0; shift -= 8) packet.push_back(char(size >> shift));
    }
    packet += message;
    return sendAll(socket, packet);
}

inline std::optional<std::string> readMessage(SOCKET socket, Clock::time_point deadline,
                                               std::stop_token stop, size_t limit = messageLimit) {
    std::string message;
    bool fragmented = false;
    while (!stop.stop_requested()) {
        std::array<unsigned char, 2> header{};
        if (!readExact(socket, reinterpret_cast<char*>(header.data()), header.size(), deadline, stop)
            || (header[0] & 0x70) || !(header[1] & 0x80)) return {};
        const bool finished = (header[0] & 0x80) != 0;
        const auto opcode = header[0] & 15;
        uint64_t size = header[1] & 0x7f;
        const bool control = opcode >= 8;
        if (control && (!finished || size > 125)) return {};
        if (size >= 126) {
            std::array<unsigned char, 8> bytes{};
            const int count = size == 126 ? 2 : 8;
            if (!readExact(socket, reinterpret_cast<char*>(bytes.data()), count, deadline, stop)) return {};
            size = 0;
            for (int index = 0; index < count; ++index) size = (size << 8) | bytes[index];
        }
        if (size > limit - message.size()) return {};

        std::array<unsigned char, 4> key{};
        if (!readExact(socket, reinterpret_cast<char*>(key.data()), key.size(), deadline, stop)) return {};
        std::string payload(static_cast<size_t>(size), '\0');
        if (!readExact(socket, payload.data(), payload.size(), deadline, stop)) return {};
        for (size_t index = 0; index < payload.size(); ++index) payload[index] ^= key[index % key.size()];

        if (opcode == 8) {
            writeFrame(socket, 8, payload);
            return {};
        }
        if (opcode == 9) {
            if (!writeFrame(socket, 10, payload)) return {};
            continue;
        }
        if (opcode == 10) continue;
        if ((fragmented && opcode != 0) || (!fragmented && opcode != 1)) return {};
        message += payload;
        if (finished) return message;
        fragmented = true;
    }
    return {};
}

template <typename Receive, typename Ready>
bool listen(std::stop_token stop, Receive receive, Ready ready) {
    Winsock runtime;
    if (!runtime.ready) return false;
    const Socket listener(socket(AF_INET, SOCK_STREAM, IPPROTO_TCP));
    if (listener == INVALID_SOCKET) return false;
    BOOL exclusive = TRUE;
    if (setsockopt(listener, SOL_SOCKET, SO_EXCLUSIVEADDRUSE, reinterpret_cast<const char*>(&exclusive),
                   sizeof(exclusive)) != 0) return false;
    sockaddr_in local{};
    local.sin_family = AF_INET;
    local.sin_port = htons(port);
    local.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    if (bind(listener, reinterpret_cast<const sockaddr*>(&local), sizeof(local)) != 0
        || ::listen(listener, 4) != 0) return false;
    ready();

    while (!stop.stop_requested()) {
        if (!readable(listener, 200)) continue;
        const Socket client(accept(listener, nullptr, nullptr));
        if (client == INVALID_SOCKET) continue;
        const DWORD timeout = 1000;
        setsockopt(client, SOL_SOCKET, SO_SNDTIMEO, reinterpret_cast<const char*>(&timeout), sizeof(timeout));
        const auto deadline = Clock::now() + std::chrono::seconds(5);
        if (!upgrade(client, deadline, stop)) continue;
        receive(client, deadline, stop);
    }
    return true;
}

} // namespace bridge
} // namespace sky
