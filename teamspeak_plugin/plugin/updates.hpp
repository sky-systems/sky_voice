#pragma once

#include <winsock2.h>
#include <windows.h>
#include <winhttp.h>
#include <bcrypt.h>

#include <array>
#include <charconv>
#include <chrono>
#include <cstdint>
#include <filesystem>
#include <fstream>
#include <memory>
#include <optional>
#include <span>
#include <stop_token>
#include <string>
#include <string_view>

#include "json.hpp"

namespace sky {

struct ReleaseUpdate {
    std::string tag;
    std::wstring url;
    size_t size = 0;
    std::string digest;
};

inline constexpr size_t maxPackageBytes = 16 * 1024 * 1024;
inline constexpr wchar_t stagedUpdatePrefix[] = L"sky-voice-update-";
inline constexpr wchar_t updateHelperName[] = L"sky_voice_update.exe";
inline constexpr wchar_t updatePackageName[] = L"sky_voice.ts3_plugin";

class ReleaseCheck {
public:
    enum class State { current, unavailable, update };
    State state = State::unavailable;
    ReleaseUpdate release;
};

inline std::optional<std::array<unsigned, 3>> versionNumber(std::string_view text) {
    if (text.starts_with('v')) text.remove_prefix(1);
    std::array<unsigned, 3> version{};
    for (size_t i = 0; i < version.size(); ++i) {
        if (text.empty()) return std::nullopt;
        const auto [end, status] = std::from_chars(text.data(), text.data() + text.size(), version[i]);
        if (status != std::errc{}) return std::nullopt;
        if (i == version.size() - 1) {
            if (end != text.data() + text.size()) return std::nullopt;
        } else {
            if (end == text.data() + text.size() || *end != '.') return std::nullopt;
            text.remove_prefix(static_cast<size_t>(end - text.data()) + 1);
        }
    }
    return version;
}

inline std::optional<std::string> download(const wchar_t* host, const wchar_t* path, const wchar_t* accept,
                                           size_t limit, DWORD redirectPolicy, std::chrono::seconds timeout,
                                           std::stop_token stop) {
    using Handle = std::unique_ptr<void, decltype(&WinHttpCloseHandle)>;
    if (stop.stop_requested()) return std::nullopt;
    const auto deadline = std::chrono::steady_clock::now() + timeout;
    Handle session(WinHttpOpen(L"Sky Voice TeamSpeak", WINHTTP_ACCESS_TYPE_DEFAULT_PROXY,
        WINHTTP_NO_PROXY_NAME, WINHTTP_NO_PROXY_BYPASS, 0), WinHttpCloseHandle);
    if (!session || !WinHttpSetTimeouts(session.get(), 1800, 1800, 1800, 2000)) return std::nullopt;

    Handle connection(WinHttpConnect(session.get(), host, INTERNET_DEFAULT_HTTPS_PORT, 0), WinHttpCloseHandle);
    if (!connection) return std::nullopt;
    Handle request(WinHttpOpenRequest(connection.get(), L"GET", path,
        nullptr, WINHTTP_NO_REFERER, WINHTTP_DEFAULT_ACCEPT_TYPES, WINHTTP_FLAG_SECURE), WinHttpCloseHandle);
    if (!request) return std::nullopt;
    if (!WinHttpSetOption(request.get(), WINHTTP_OPTION_REDIRECT_POLICY, &redirectPolicy, sizeof(redirectPolicy))) return std::nullopt;
    if (stop.stop_requested() || !WinHttpSendRequest(request.get(), accept, static_cast<DWORD>(-1),
        WINHTTP_NO_REQUEST_DATA, 0, 0, 0)) return std::nullopt;
    if (stop.stop_requested() || !WinHttpReceiveResponse(request.get(), nullptr)) return std::nullopt;

    DWORD status = 0;
    DWORD size = sizeof(status);
    if (!WinHttpQueryHeaders(request.get(), WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER,
        WINHTTP_HEADER_NAME_BY_INDEX, &status, &size, WINHTTP_NO_HEADER_INDEX) || status != 200) return std::nullopt;

    std::string body;
    std::array<char, 4096> chunk{};
    while (!stop.stop_requested() && std::chrono::steady_clock::now() < deadline) {
        DWORD read = 0;
        if (!WinHttpReadData(request.get(), chunk.data(), static_cast<DWORD>(chunk.size()), &read)) return std::nullopt;
        if (!read) return body;
        if (body.size() + read > limit) return std::nullopt;
        body.append(chunk.data(), read);
    }
    return std::nullopt;
}

inline ReleaseCheck checkPluginRelease(std::string_view installed, std::stop_token stop) {
    const auto current = versionNumber(installed);
    const auto body = download(L"api.github.com", L"/repos/sky-systems/sky_voice/releases/latest",
        L"Accept: application/vnd.github+json\r\n", 256 * 1024, WINHTTP_OPTION_REDIRECT_POLICY_NEVER,
        std::chrono::seconds(7), stop);
    if (!current || !body) return {};
    const auto json = nlohmann::json::parse(*body, nullptr, false);
    const auto tagField = json.find("tag_name");
    const auto assets = json.find("assets");
    if (tagField == json.end() || !tagField->is_string() || assets == json.end() || !assets->is_array()) return {};
    const auto& tag = tagField->get_ref<const std::string&>();
    const auto latest = versionNumber(tag);
    if (!latest) return {};
    if (*latest <= *current) return { ReleaseCheck::State::current };

    for (const auto& asset : *assets) {
        if (!asset.is_object()) continue;
        const auto name = asset.find("name");
        const auto state = asset.find("state");
        if (name == asset.end() || *name != "sky_voice.ts3_plugin" || state == asset.end() || *state != "uploaded") continue;
        ReleaseUpdate release{tag, L"https://github.com/sky-systems/sky_voice/releases/tag/" + std::wstring(tag.begin(), tag.end())};
        const auto size = asset.find("size");
        const auto digest = asset.find("digest");
        if (size != asset.end() && size->is_number_unsigned() && digest != asset.end() && digest->is_string()) {
            const auto bytes = size->get<uint64_t>();
            const auto& hash = digest->get_ref<const std::string&>();
            if (bytes && bytes <= maxPackageBytes && hash.size() == 71 && hash.starts_with("sha256:")
                && hash.find_first_not_of("0123456789abcdef", 7) == std::string::npos) {
                release.size = static_cast<size_t>(bytes);
                release.digest = hash.substr(7);
            }
        }
        return { ReleaseCheck::State::update, std::move(release) };
    }
    return { ReleaseCheck::State::current };
}

inline std::string hex(std::span<const unsigned char> bytes) {
    constexpr std::string_view digits = "0123456789abcdef";
    std::string result;
    result.reserve(bytes.size() * 2);
    for (const auto byte : bytes) {
        result.push_back(digits[byte >> 4]);
        result.push_back(digits[byte & 15]);
    }
    return result;
}

inline bool verifyPackage(std::string& bytes, const ReleaseUpdate& release) {
    if (bytes.size() != release.size) return false;
    BCRYPT_ALG_HANDLE algorithm{};
    if (BCryptOpenAlgorithmProvider(&algorithm, BCRYPT_SHA256_ALGORITHM, nullptr, 0) < 0) return false;
    std::array<unsigned char, 32> hash{};
    const auto status = BCryptHash(algorithm, nullptr, 0, reinterpret_cast<PUCHAR>(bytes.data()),
        static_cast<ULONG>(bytes.size()), hash.data(), static_cast<ULONG>(hash.size()));
    BCryptCloseAlgorithmProvider(algorithm, 0);
    return status >= 0 && hex(hash) == release.digest;
}

inline void cleanUpdateHelpers() {
    namespace fs = std::filesystem;
    std::error_code error;
    const auto temporary = fs::temp_directory_path(error);
    if (error) return;

    WIN32_FIND_DATAW entry;
    const auto search = temporary / (std::wstring(stagedUpdatePrefix) + std::wstring(32, L'?'));
    const auto find = FindFirstFileW(search.c_str(), &entry);
    if (find == INVALID_HANDLE_VALUE) return;
    do {
        const std::wstring_view name(entry.cFileName);
        if (!name.starts_with(stagedUpdatePrefix) || name.size() != std::size(stagedUpdatePrefix) - 1 + 32
            || name.find_first_not_of(L"0123456789abcdef", std::size(stagedUpdatePrefix) - 1) != std::wstring_view::npos
            || !(entry.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY)
            || (entry.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT)) continue;
        const auto stage = temporary / name;
        if (GetFileAttributesW((stage / updatePackageName).c_str()) != INVALID_FILE_ATTRIBUTES
            || GetLastError() != ERROR_FILE_NOT_FOUND) continue;
        const auto helper = stage / updateHelperName;
        const auto attributes = GetFileAttributesW(helper.c_str());
        if (attributes == INVALID_FILE_ATTRIBUTES || (attributes & (FILE_ATTRIBUTE_DIRECTORY | FILE_ATTRIBUTE_REPARSE_POINT))) continue;
        if (DeleteFileW(helper.c_str())) RemoveDirectoryW(stage.c_str());
    } while (FindNextFileW(find, &entry));
    FindClose(find);
}

inline bool launchUpdate(const ReleaseUpdate& release, std::stop_token stop) {
    namespace fs = std::filesystem;
    if (!release.size || stop.stop_requested()) return false;
    const auto module = GetModuleHandleW(L"sky_voice_win64.dll");
    std::array<wchar_t, 32768> moduleName{};
    const auto length = module ? GetModuleFileNameW(module, moduleName.data(), static_cast<DWORD>(moduleName.size())) : 0;
    if (!length || length >= moduleName.size()) return false;

    const fs::path currentPlugin(moduleName.data());
    const auto installedHelper = currentPlugin.parent_path() / currentPlugin.stem() / updateHelperName;
    std::error_code error;
    if (!fs::is_regular_file(installedHelper, error)) return false;
    const auto asset = L"/sky-systems/sky_voice/releases/download/" + std::wstring(release.tag.begin(), release.tag.end()) + L"/" + updatePackageName;
    auto bytes = download(L"github.com", asset.c_str(), L"Accept: application/octet-stream\r\n",
        release.size, WINHTTP_OPTION_REDIRECT_POLICY_DISALLOW_HTTPS_TO_HTTP, std::chrono::seconds(20), stop);
    if (!bytes || !verifyPackage(*bytes, release) || stop.stop_requested()) return false;

    const auto temporary = fs::temp_directory_path(error);
    if (error) return false;
    std::array<unsigned char, 16> nonce{};
    if (BCryptGenRandom(nullptr, nonce.data(), static_cast<ULONG>(nonce.size()), BCRYPT_USE_SYSTEM_PREFERRED_RNG) < 0) return false;
    const auto token = hex(nonce);
    const auto stage = temporary / (stagedUpdatePrefix + std::wstring(token.begin(), token.end()));
    if (!CreateDirectoryW(stage.c_str(), nullptr)) return false;

    const auto helper = stage / updateHelperName;
    const auto package = stage / updatePackageName;
    std::ofstream file(package, std::ios::binary);
    file.write(bytes->data(), static_cast<std::streamsize>(bytes->size()));
    file.close();

    FILETIME created{}, exited{}, kernel{}, user{};
    if (file && !stop.stop_requested() && CopyFileW(installedHelper.c_str(), helper.c_str(), TRUE)
        && GetProcessTimes(GetCurrentProcess(), &created, &exited, &kernel, &user)) {
        const auto started = (static_cast<uint64_t>(created.dwHighDateTime) << 32) | created.dwLowDateTime;
        std::wstring command = L"\"" + helper.wstring() + L"\" " + std::to_wstring(GetCurrentProcessId())
            + L" " + std::to_wstring(started);
        STARTUPINFOW startup{};
        startup.cb = sizeof(startup);
        PROCESS_INFORMATION process{};
        if (!stop.stop_requested() && CreateProcessW(helper.c_str(), command.data(), nullptr, nullptr, FALSE,
                CREATE_NO_WINDOW, nullptr, stage.c_str(), &startup, &process)) {
            CloseHandle(process.hThread);
            CloseHandle(process.hProcess);
            return true;
        }
    }

    DeleteFileW(package.c_str());
    DeleteFileW(helper.c_str());
    RemoveDirectoryW(stage.c_str());
    return false;
}

} // namespace sky
