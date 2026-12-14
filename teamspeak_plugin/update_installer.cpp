#include <windows.h>
#include <restartmanager.h>
#include <shellapi.h>

#include <array>
#include <cstdint>
#include <cwchar>
#include <filesystem>
#include <memory>
#include <string>
#include <string_view>

namespace {

using Handle = std::unique_ptr<void, decltype(&CloseHandle)>;

bool closeClient(HANDLE client, RM_UNIQUE_PROCESS identity) {
    if (WaitForSingleObject(client, 0) == WAIT_OBJECT_0) return true;

    DWORD session{};
    std::array<wchar_t, CCH_RM_SESSION_KEY + 1> key{};
    if (RmStartSession(&session, 0, key.data()) == ERROR_SUCCESS) {
        if (RmRegisterResources(session, 0, nullptr, 1, &identity, 0, nullptr) == ERROR_SUCCESS) {
            RmShutdown(session, 0, nullptr);
        }
        RmEndSession(session);
    }

    if (WaitForSingleObject(client, 5000) == WAIT_OBJECT_0) return true;
    const auto response = MessageBoxW(nullptr,
        L"TeamSpeak is still open. Exit it completely, then select Retry to install the update.",
        L"Sky Voice · Update", MB_RETRYCANCEL | MB_ICONWARNING | MB_SETFOREGROUND);
    return response == IDRETRY && WaitForSingleObject(client, 10'000) == WAIT_OBJECT_0;
}

bool installPackage(const std::filesystem::path& installer, const std::filesystem::path& package) {
    const auto argument = L"\"" + package.wstring() + L"\"";
    const auto appDirectory = installer.parent_path();
    SHELLEXECUTEINFOW launch{};
    launch.cbSize = sizeof(launch);
    launch.fMask = SEE_MASK_NOCLOSEPROCESS | SEE_MASK_NOASYNC | SEE_MASK_FLAG_NO_UI;
    launch.lpVerb = L"open";
    launch.lpFile = installer.c_str();
    launch.lpParameters = argument.c_str();
    launch.lpDirectory = appDirectory.c_str();
    launch.nShow = SW_SHOWNORMAL;
    if (!ShellExecuteExW(&launch) || !launch.hProcess) return false;

    const Handle process(launch.hProcess, CloseHandle);
    return WaitForSingleObject(process.get(), INFINITE) == WAIT_OBJECT_0;
}

int fail(const wchar_t* message) {
    MessageBoxW(nullptr, message, L"Sky Voice · Update", MB_OK | MB_ICONWARNING | MB_SETFOREGROUND);
    return 1;
}

} // namespace

int wmain(int argc, wchar_t** argv) {
    if (argc != 3) return 1;
    auto pid = std::wcstoul(argv[1], nullptr, 10);
    auto started = std::wcstoull(argv[2], nullptr, 10);
    if (!pid || !started) return 1;

    std::array<wchar_t, 32768> name{};
    const auto nameLength = GetModuleFileNameW(nullptr, name.data(), static_cast<DWORD>(name.size()));
    if (!nameLength || nameLength >= name.size()) return 1;
    const auto stage = std::filesystem::path(name.data()).parent_path();
    if (!stage.filename().wstring().starts_with(L"sky-voice-update-")) return 1;
    const auto package = stage / L"sky_voice.ts3_plugin";
    if (GetFileAttributesW(package.c_str()) == INVALID_FILE_ATTRIBUTES) return 1;
    struct PackageCleanup {
        const std::filesystem::path& file;
        ~PackageCleanup() { DeleteFileW(file.c_str()); }
    } cleanup{package};

    const Handle updateLock(CreateMutexW(nullptr, TRUE, L"Local\\SkySystems.SkyVoice.Update"), CloseHandle);
    if (!updateLock || GetLastError() == ERROR_ALREADY_EXISTS) {
        return fail(L"A Sky Voice update is already running.");
    }

    const Handle client(OpenProcess(SYNCHRONIZE | PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid), CloseHandle);
    FILETIME created{}, exited{}, kernel{}, user{};
    if (!client || !GetProcessTimes(client.get(), &created, &exited, &kernel, &user)
        || ((static_cast<uint64_t>(created.dwHighDateTime) << 32) | created.dwLowDateTime) != started) {
        return fail(L"The TeamSpeak process could not be verified. Open the update from GitHub after exiting TeamSpeak.");
    }

    DWORD pathLength = static_cast<DWORD>(name.size());
    if (!QueryFullProcessImageNameW(client.get(), 0, name.data(), &pathLength)) {
        return fail(L"The TeamSpeak installation could not be found.");
    }
    const auto app = std::filesystem::path(name.data());
    const auto installer = app.parent_path() / L"package_inst.exe";
    const auto installerAttributes = GetFileAttributesW(installer.c_str());
    if (_wcsicmp(app.filename().c_str(), L"ts3client_win64.exe") != 0
        || installerAttributes == INVALID_FILE_ATTRIBUTES || (installerAttributes & FILE_ATTRIBUTE_DIRECTORY)) {
        return fail(L"The TeamSpeak 3 Package Installer could not be found.");
    }

    if (!closeClient(client.get(), {pid, created})) return 1;
    if (!installPackage(installer, package)) return fail(L"The TeamSpeak 3 Package Installer could not be opened.");
    return 0;
}
