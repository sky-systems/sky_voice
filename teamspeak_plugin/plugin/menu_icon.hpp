#pragma once

#include <windows.h>

#include <filesystem>
#include <fstream>
#include <optional>
#include <regex>
#include <string>
#include <string_view>

namespace sky {

inline std::optional<bool> darkMenuStylesheet(const std::filesystem::path& path) {
    std::ifstream stylesheet(path, std::ios::binary);
    if (!stylesheet) return std::nullopt;

    std::string css(256 * 1024, '\0');
    stylesheet.read(css.data(), static_cast<std::streamsize>(css.size()));
    css.resize(static_cast<size_t>(stylesheet.gcount()));
    css = std::regex_replace(css, std::regex(R"(/\*[\s\S]*?\*/)"), "");

    static const std::regex rule(R"(([^{}]+)\{([^{}]*)\})");
    static const std::regex menuSelector(R"((?:^|,)\s*QMenu\s*(?:,|$))");
    static const std::regex widgetSelector(R"((?:^|,)\s*QWidget\s*(?:,|$))");
    static const std::regex background(
        R"((?:^|;)\s*background(?:-color)?\s*:\s*(?:#([0-9a-f]{6}|[0-9a-f]{3})\b|rgba?\(\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})|((?:white|black)\b)))",
        std::regex::icase);

    std::optional<bool> widget;
    std::optional<bool> menu;
    for (auto item = std::sregex_iterator(css.begin(), css.end(), rule); item != std::sregex_iterator(); ++item) {
        const auto selectors = (*item)[1].str();
        const bool menuRule = std::regex_search(selectors, menuSelector);
        if (!menuRule && !std::regex_search(selectors, widgetSelector)) continue;
        const auto block = (*item)[2].str();
        auto& selected = menuRule ? menu : widget;
        for (auto color = std::sregex_iterator(block.begin(), block.end(), background); color != std::sregex_iterator(); ++color) {
            unsigned red, green, blue;
            if ((*color)[1].matched) {
                const auto hex = (*color)[1].str();
                const auto value = std::stoul(hex, nullptr, 16);
                red = hex.size() == 3 ? (value >> 8) * 17 : value >> 16;
                green = hex.size() == 3 ? ((value >> 4) & 15) * 17 : (value >> 8) & 255;
                blue = hex.size() == 3 ? (value & 15) * 17 : value & 255;
            } else if ((*color)[2].matched) {
                red = std::stoul((*color)[2].str());
                green = std::stoul((*color)[3].str());
                blue = std::stoul((*color)[4].str());
            } else {
                const auto name = (*color)[5].str();
                selected = name.front() == 'b' || name.front() == 'B';
                continue;
            }
            selected = red * 299 + green * 587 + blue * 114 < 128000;
        }
    }
    return menu.has_value() ? menu : widget;
}

inline const char* menuIcon(std::string_view style, std::string_view configPath, std::string_view appPath) {
    if (!style.empty() && style != "default" && style.find_first_of("/\\:") == std::string_view::npos) {
        const auto file = std::filesystem::path(std::u8string(style.begin(), style.end()) + u8".qss");
        for (const auto path : {configPath, appPath}) {
            if (path.empty()) continue;
            const auto directory = std::filesystem::path(std::u8string(path.begin(), path.end()));
            if (const auto dark = darkMenuStylesheet(directory / "styles" / file); dark.has_value()) {
                return *dark ? "menu.png" : "menu-light.png";
            }
        }
        // Unrecognized styles still get the outlined mark, visible on either background.
        return "menu.png";
    }

    const auto background = GetSysColor(COLOR_MENU);
    return GetRValue(background) * 299 + GetGValue(background) * 587 + GetBValue(background) * 114 < 128000
        ? "menu.png" : "menu-light.png";
}

} // namespace sky
