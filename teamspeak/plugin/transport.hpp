#pragma once

#include <windows.h>
#include <winhttp.h>

#include <array>
#include <stdexcept>
#include <string>
#include <string_view>

#include "json.hpp"

namespace sky {
using Json = nlohmann::json;

class Handle {
public:
    explicit Handle(HINTERNET value) : value_(value) {
        if (!value_) throw std::runtime_error("WinHTTP handle could not be opened.");
    }
    ~Handle() { WinHttpCloseHandle(value_); }
    Handle(const Handle&) = delete;
    Handle& operator=(const Handle&) = delete;
    operator HINTERNET() const { return value_; }

private:
    HINTERNET value_;
};

inline std::wstring wide(std::string_view input) {
    auto length = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, input.data(),
                                      static_cast<int>(input.size()), nullptr, 0);
    if (!length) throw std::runtime_error("Invalid HTTPS endpoint.");
    std::wstring result(length, L'\0');
    MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, input.data(),
                        static_cast<int>(input.size()), result.data(), length);
    return result;
}

class Transport {
public:
    explicit Transport(std::string_view endpoint)
        : parts_(parse(endpoint)),
          session_(WinHttpOpen(L"Sky Voice TS3/1", WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY,
                               WINHTTP_NO_PROXY_NAME, WINHTTP_NO_PROXY_BYPASS, 0)),
          connection_(WinHttpConnect(session_, parts_.host.c_str(), parts_.port, 0)) {
        WinHttpSetTimeouts(session_, 1800, 1800, 1800, 2500);
    }

    Json post(Json body) const {
        body["version"] = 1;
        const auto payload = body.dump();
        Handle request(WinHttpOpenRequest(connection_, L"POST", L"/sky-voice/v1/session", nullptr,
                                          WINHTTP_NO_REFERER, WINHTTP_DEFAULT_ACCEPT_TYPES,
                                          WINHTTP_FLAG_SECURE));
        DWORD disabled = WINHTTP_DISABLE_REDIRECTS;
        if (!WinHttpSetOption(request, WINHTTP_OPTION_DISABLE_FEATURE, &disabled, sizeof(disabled))
            || !WinHttpSendRequest(request, L"Content-Type: application/json\r\n", DWORD(-1),
                                   const_cast<char*>(payload.data()), DWORD(payload.size()),
                                   DWORD(payload.size()), 0)
            || !WinHttpReceiveResponse(request, nullptr)) {
            throw std::runtime_error("The HTTPS voice gateway is unavailable.");
        }

        DWORD status = 0;
        DWORD size = sizeof(status);
        if (!WinHttpQueryHeaders(request, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER,
                                 WINHTTP_HEADER_NAME_BY_INDEX, &status, &size, WINHTTP_NO_HEADER_INDEX)) {
            throw std::runtime_error("The voice gateway did not return HTTP status.");
        }
        std::string buffer;
        std::array<char, 4096> chunk;
        for (;;) {
            DWORD read = 0;
            if (!WinHttpReadData(request, chunk.data(), DWORD(chunk.size()), &read)) {
                throw std::runtime_error("The voice gateway reply was interrupted.");
            }
            if (!read) break;
            if (buffer.size() + read > 256 * 1024) throw std::runtime_error("Voice gateway reply is too large.");
            buffer.append(chunk.data(), read);
        }

        auto result = Json::parse(buffer, nullptr, false);
        if (!result.is_object()) throw std::runtime_error("Invalid reply from the voice gateway.");
        result["httpStatus"] = status;
        return result;
    }

private:
    struct Endpoint {
        std::wstring host;
        INTERNET_PORT port;
    };

    static Endpoint parse(std::string_view input) {
        const auto value = wide(input);
        URL_COMPONENTS parts{};
        parts.dwStructSize = sizeof(parts);
        parts.dwHostNameLength = parts.dwUserNameLength = parts.dwPasswordLength = DWORD(-1);
        parts.dwUrlPathLength = parts.dwExtraInfoLength = DWORD(-1);
        if (!WinHttpCrackUrl(value.c_str(), DWORD(value.size()), 0, &parts)
            || parts.nScheme != INTERNET_SCHEME_HTTPS || !parts.dwHostNameLength
            || parts.dwUserNameLength || parts.dwPasswordLength || parts.dwExtraInfoLength
            || (parts.dwUrlPathLength && std::wstring_view(parts.lpszUrlPath, parts.dwUrlPathLength) != L"/")) {
            throw std::runtime_error("Use the configured HTTPS voice gateway origin.");
        }
        return { std::wstring(parts.lpszHostName, parts.dwHostNameLength), parts.nPort };
    }

    Endpoint parts_;
    Handle session_;
    Handle connection_;
};
} // namespace sky
