#pragma once

#include <winsock2.h>
#include <windows.h>

#include <algorithm>
#include <chrono>
#include <condition_variable>
#include <cstdint>
#include <deque>
#include <functional>
#include <mutex>
#include <string>
#include <string_view>
#include <thread>
#include <unordered_map>
#include <utility>
#include <vector>

namespace sky {

struct DialogAction {
    std::wstring label;
    std::function<void()> invoke;
};

struct Notification {
    std::string key;
    std::wstring title;
    std::string body;
    bool warning = false;
    bool report = false;
    DialogAction primary;
    DialogAction secondary;
    std::wstring closeText = L"Close";
};

class Notifications {
public:
    void start() {
        std::lock_guard lock(control);
        stopped = false;
        worker = std::jthread([this] { run(); });
    }

    void stop() {
        {
            std::lock_guard lock(control);
            stopped = true;
            pending.clear();
            if (dialog) PostMessageW(dialog, WM_CLOSE, 0, 0);
        }
        wake.notify_all();
        if (worker.joinable()) worker.join();
        lastShown.clear();
    }

    void show(Notification notice, bool manual = false) {
        std::lock_guard lock(control);
        if (stopped || active == notice.key) return;
        const auto queued = std::find_if(pending.begin(), pending.end(), [&](const auto& item) { return item.key == notice.key; });
        if (queued != pending.end()) {
            *queued = std::move(notice);
            return;
        }
        const auto previous = lastShown.find(notice.key);
        if (!manual && previous != lastShown.end()
            && std::chrono::steady_clock::now() - previous->second < std::chrono::seconds(30)) return;
        pending.push_back(std::move(notice));
        wake.notify_one();
    }

    void dismiss(std::string_view key) {
        std::lock_guard lock(control);
        std::erase_if(pending, [&](const auto& notice) { return notice.key == key; });
        if (active == key && dialog) PostMessageW(dialog, WM_CLOSE, 0, 0);
    }

private:
    struct Template {
        std::vector<std::uint16_t> bytes;

        void word(std::uint16_t value) { bytes.push_back(value); }
        void dword(std::uint32_t value) { word(static_cast<std::uint16_t>(value)); word(static_cast<std::uint16_t>(value >> 16)); }
        void text(std::wstring_view value) {
            for (const auto letter : value) word(letter);
            word(0);
        }

        void control(DWORD style, DWORD extended, short x, short y, short width, short height,
                     WORD id, WORD systemClass, std::wstring_view label) {
            // Each DLGITEMTEMPLATE starts on a DWORD boundary.
            if (bytes.size() % 2) word(0);
            dword(style); dword(extended);
            word(x); word(y); word(width); word(height); word(id);
            word(0xFFFF); word(systemClass);
            text(label);
            word(0);
        }
    };

    static std::wstring wide(const std::string& value) {
        if (value.empty()) return {};
        const auto length = MultiByteToWideChar(CP_UTF8, 0, value.data(), static_cast<int>(value.size()), nullptr, 0);
        if (length <= 0) return {};
        std::wstring result(length, L'\0');
        MultiByteToWideChar(CP_UTF8, 0, value.data(), static_cast<int>(value.size()), result.data(), length);
        std::wstring lines;
        lines.reserve(result.size());
        for (const auto letter : result) {
            if (letter == L'\n' && (lines.empty() || lines.back() != L'\r')) lines += L'\r';
            lines += letter;
        }
        return lines;
    }

    static Template makeDialog(const Notification& notice, std::wstring_view body) {
        const short width = notice.report ? 330 : 270;
        const short height = notice.report ? 198 : 104;
        const bool hasPrimary = static_cast<bool>(notice.primary.invoke);
        const bool hasSecondary = static_cast<bool>(notice.secondary.invoke);
        Template layout;
        layout.dword(WS_POPUP | WS_CAPTION | WS_SYSMENU | DS_SETFONT | DS_CENTER | DS_MODALFRAME);
        layout.dword(WS_EX_DLGMODALFRAME);
        layout.word(3 + hasPrimary + hasSecondary);
        layout.word(0); layout.word(0); layout.word(width); layout.word(height);
        layout.word(0); // Default menu.
        layout.word(0); // Default dialog class.
        layout.text(notice.title);
        layout.word(9);
        layout.text(L"Segoe UI");

        layout.control(WS_CHILD | WS_VISIBLE | SS_ICON, 0, 12, 14, 17, 18, 100, 0x0082, L"");
        if (notice.report) {
            layout.control(WS_CHILD | WS_VISIBLE | WS_TABSTOP | WS_VSCROLL | ES_MULTILINE | ES_AUTOVSCROLL | ES_READONLY,
                           WS_EX_CLIENTEDGE, 38, 12, width - 49, height - 45, 101, 0x0081, body);
        } else {
            layout.control(WS_CHILD | WS_VISIBLE | SS_LEFT | SS_NOPREFIX, 0, 38, 13, width - 52, height - 47, 101, 0x0082, body);
        }
        constexpr DWORD buttonStyle = WS_CHILD | WS_VISIBLE | WS_TABSTOP;
        if (hasPrimary) {
            layout.control(buttonStyle | BS_PUSHBUTTON, 0, width - (hasSecondary ? 246 : 159),
                           height - 24, 90, 15, IDYES, 0x0080, notice.primary.label);
        }
        if (hasSecondary) {
            layout.control(buttonStyle | BS_PUSHBUTTON, 0, width - 149,
                           height - 24, 82, 15, IDNO, 0x0080, notice.secondary.label);
        }
        layout.control(buttonStyle | BS_DEFPUSHBUTTON, 0,
                       width - 62, height - 24, 49, 15, IDOK, 0x0080, notice.closeText);
        return layout;
    }

    static RECT measureText(HDC dc, std::wstring_view text, int width, UINT flags) {
        RECT bounds{0, 0, width, 0};
        DrawTextW(dc, text.data(), static_cast<int>(text.size()), &bounds, DT_CALCRECT | DT_NOPREFIX | flags);
        return bounds;
    }

    static void fitDialog(HWND window, const Notification& notice, std::wstring_view body) {
        const auto text = GetDlgItem(window, 101);
        const auto close = GetDlgItem(window, IDOK);
        const auto primary = GetDlgItem(window, IDYES);
        const auto secondary = GetDlgItem(window, IDNO);
        const auto icon = GetDlgItem(window, 100);
        const auto resource = MAKEINTRESOURCEW(notice.warning ? 32515 : 32516);
        const auto dc = GetDC(text);
        if (!dc) {
            SendMessageW(icon, STM_SETICON, reinterpret_cast<WPARAM>(LoadIconW(nullptr, resource)), 0);
            return;
        }

        RECT units{0, 0, 4, 8};
        MapDialogRect(window, &units);
        const auto x = [&](int value) { return MulDiv(value, units.right, 4); };
        const auto y = [&](int value) { return MulDiv(value, units.bottom, 8); };
        const auto font = reinterpret_cast<HFONT>(SendMessageW(text, WM_GETFONT, 0, 0));
        const auto previousFont = font ? SelectObject(dc, font) : nullptr;

        const int horizontalPadding = x(8);
        const int verticalPadding = y(7);
        const int iconSize = x(10);
        const int textLeft = horizontalPadding + iconSize + x(6);
        const int buttonGap = x(6);
        const int buttonHeight = y(14);
        const auto buttonWidth = [&](std::wstring_view label) {
            return std::max(x(40), static_cast<int>(measureText(dc, label, 0, DT_SINGLELINE).right) + x(16));
        };
        const int closeWidth = buttonWidth(notice.closeText);
        const int primaryWidth = primary ? buttonWidth(notice.primary.label) : 0;
        const int secondaryWidth = secondary ? buttonWidth(notice.secondary.label) : 0;
        const int buttonsWidth = closeWidth + primaryWidth + secondaryWidth + (primary != nullptr) * buttonGap
            + (secondary != nullptr) * buttonGap;
        const int textInset = notice.report ? GetSystemMetrics(SM_CXVSCROLL) + x(6) : 0;
        const int maxTextWidth = x(notice.report ? 260 : 232);
        const UINT textFlags = DT_WORDBREAK | (notice.report ? DT_EDITCONTROL : 0);
        const int preferredTextWidth = measureText(dc, body, maxTextWidth, textFlags).right + textInset;
        const int titleWidth = measureText(dc, notice.title, 0, DT_SINGLELINE).right + x(34);
        const int width = std::min(textLeft + maxTextWidth + horizontalPadding,
            std::max({x(128), titleWidth, textLeft + preferredTextWidth + horizontalPadding,
                buttonsWidth + 2 * horizontalPadding}));
        const int textWidth = width - textLeft - horizontalPadding;
        const int lineHeight = measureText(dc, L"Ag", 0, DT_SINGLELINE).bottom;
        int textHeight = measureText(dc, body, textWidth - textInset, textFlags).bottom;
        if (notice.report) textHeight = std::min(textHeight + y(5), y(142));
        if (previousFont) SelectObject(dc, previousFont);
        ReleaseDC(text, dc);

        const int textOffset = notice.report ? 0 : std::max(0, (iconSize - lineHeight) / 2);
        const int buttonsTop = verticalPadding + std::max(iconSize, textOffset + textHeight) + y(7);
        const int height = buttonsTop + buttonHeight + verticalPadding;
        const int closeLeft = width - horizontalPadding - closeWidth;

        RECT outer, client;
        GetWindowRect(window, &outer);
        GetClientRect(window, &client);
        const int oldWidth = outer.right - outer.left;
        const int oldHeight = outer.bottom - outer.top;
        const int outerWidth = width + oldWidth - client.right;
        const int outerHeight = height + oldHeight - client.bottom;
        constexpr UINT positionFlags = SWP_NOZORDER | SWP_NOACTIVATE;
        SetWindowPos(window, nullptr, outer.left + (oldWidth - outerWidth) / 2,
            outer.top + (oldHeight - outerHeight) / 2, outerWidth, outerHeight, positionFlags);

        const auto image = LoadImageW(nullptr, resource, IMAGE_ICON, iconSize, iconSize, LR_SHARED);
        SendMessageW(icon, STM_SETICON, reinterpret_cast<WPARAM>(image), 0);
        SetWindowPos(icon, nullptr, horizontalPadding, verticalPadding, iconSize, iconSize, positionFlags);
        SetWindowPos(text, nullptr, textLeft, verticalPadding + textOffset, textWidth, textHeight, positionFlags);
        const int secondaryLeft = secondary ? closeLeft - buttonGap - secondaryWidth : closeLeft;
        if (secondary) SetWindowPos(secondary, nullptr, secondaryLeft, buttonsTop, secondaryWidth, buttonHeight, positionFlags);
        if (primary) SetWindowPos(primary, nullptr, secondaryLeft - buttonGap - primaryWidth, buttonsTop, primaryWidth, buttonHeight, positionFlags);
        SetWindowPos(close, nullptr, closeLeft, buttonsTop, closeWidth, buttonHeight, positionFlags);
    }

    struct DialogContext {
        Notifications& owner;
        const Notification& notice;
        std::wstring_view body;
    };

    static INT_PTR CALLBACK procedure(HWND window, UINT message, WPARAM parameter, LPARAM data) {
        if (message == WM_INITDIALOG) {
            auto* context = reinterpret_cast<DialogContext*>(data);
            auto& owner = context->owner;
            SetWindowLongPtrW(window, DWLP_USER, reinterpret_cast<LONG_PTR>(&owner));
            fitDialog(window, context->notice, context->body);
            std::lock_guard lock(owner.control);
            owner.dialog = window;
            if (owner.stopped) PostMessageW(window, WM_CLOSE, 0, 0);
            return TRUE;
        }
        if (message == WM_COMMAND) {
            const auto action = LOWORD(parameter);
            if (action == IDOK || action == IDYES || action == IDNO || action == IDCANCEL) {
                EndDialog(window, action);
                return TRUE;
            }
        }
        if (message == WM_CLOSE) {
            EndDialog(window, IDCANCEL);
            return TRUE;
        }
        if (message == WM_DESTROY) {
            auto* owner = reinterpret_cast<Notifications*>(GetWindowLongPtrW(window, DWLP_USER));
            if (owner) {
                std::lock_guard lock(owner->control);
                owner->dialog = nullptr;
            }
        }
        return FALSE;
    }

    void run() {
        while (true) {
            Notification notice;
            {
                std::unique_lock lock(control);
                wake.wait(lock, [&] { return stopped || !pending.empty(); });
                if (stopped) return;
                notice = std::move(pending.front());
                pending.pop_front();
                active = notice.key;
                lastShown[active] = std::chrono::steady_clock::now();
            }

            const auto body = wide(notice.body);
            const auto layout = makeDialog(notice, body);
            DialogContext context{*this, notice, body};
            const auto action = DialogBoxIndirectParamW(GetModuleHandleW(nullptr),
                reinterpret_cast<const DLGTEMPLATE*>(layout.bytes.data()), nullptr, procedure,
                reinterpret_cast<LPARAM>(&context));
            const auto& invoke = action == IDYES ? notice.primary.invoke : notice.secondary.invoke;
            bool runAction;
            {
                std::lock_guard lock(control);
                active.clear();
                runAction = !stopped && (action == IDYES || action == IDNO) && invoke;
            }
            if (runAction) invoke();
        }
    }

    std::mutex control;
    std::condition_variable wake;
    std::deque<Notification> pending;
    std::unordered_map<std::string, std::chrono::steady_clock::time_point> lastShown;
    std::jthread worker;
    std::string active;
    HWND dialog = nullptr;
    bool stopped = true;
};

} // namespace sky
