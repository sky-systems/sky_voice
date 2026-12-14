#pragma once

#include <winsock2.h>
#include <windows.h>

#include <memory>
#include <optional>
#include <string>
#include <utility>

namespace sky {

inline constexpr unsigned saltyChatPlugin = 1u << 0;
inline constexpr unsigned yacaVoicePlugin = 1u << 1;

class AddonStates {
    struct Database;
    struct Statement;
    using Open = int (*)(const char*, Database**, int, const char*);
    using Close = int (*)(Database*);
    using Prepare = int (*)(Database*, const char*, int, Statement**, const char**);
    using Finalize = int (*)(Statement*);
    using Step = int (*)(Statement*);
    using ReadInt = int (*)(Statement*, int);
    using ReadText = const unsigned char* (*)(Statement*, int);

public:
    explicit AddonStates(std::string path) : filename(std::move(path)) {}
    AddonStates(const AddonStates&) = delete;
    AddonStates& operator=(const AddonStates&) = delete;

    ~AddonStates() {
        if (sqlite) FreeLibrary(sqlite);
    }

    std::optional<unsigned> enabledVoicePlugins() const {
        const auto readInt = api<ReadInt>("sqlite3_column_int");
        if (!readInt) return std::nullopt;

        // TeamSpeak stores add-on metadata as newline-delimited key-value pairs.
        constexpr auto query = R"sql(
WITH records AS (
    SELECT char(10) || replace(lower(value), char(13), '') || char(10) AS lines
    FROM Addons
    WHERE lower(value) LIKE '%info=saltychat%' OR lower(value) LIKE '%info=yaca%'
)
SELECT
    coalesce(max(instr(lines, char(10) || 'info=saltychat' || char(10)) > 0), 0),
    coalesce(max(instr(lines, char(10) || 'info=yaca' || char(10)) > 0), 0)
FROM records
WHERE instr(lines, char(10) || 'type=plugin' || char(10)) > 0
  AND instr(lines, char(10) || 'enabled=true' || char(10)) > 0
)sql";
        return select(query, [readInt](Statement* statement) {
            return (readInt(statement, 0) ? saltyChatPlugin : 0u)
                | (readInt(statement, 1) ? yacaVoicePlugin : 0u);
        });
    }

    std::string styleSheet() const {
        const auto readText = api<ReadText>("sqlite3_column_text");
        if (!readText) return {};
        return select("SELECT value FROM Application WHERE key = 'QtStyleSheet' LIMIT 1", [readText](Statement* statement) {
            const auto value = readText(statement, 0);
            return value ? std::string(reinterpret_cast<const char*>(value)) : std::string{};
        }).value_or("");
    }

private:
    template <typename Read>
    auto select(const char* query, Read read) const -> std::optional<decltype(read(static_cast<Statement*>(nullptr)))> {
        const auto open = api<Open>("sqlite3_open_v2");
        const auto close = api<Close>("sqlite3_close");
        const auto prepare = api<Prepare>("sqlite3_prepare_v2");
        const auto finalize = api<Finalize>("sqlite3_finalize");
        const auto step = api<Step>("sqlite3_step");
        if (!open || !close || !prepare || !finalize || !step) return std::nullopt;

        Database* handle = nullptr;
        constexpr int readOnly = 1;
        const auto status = open(filename.c_str(), &handle, readOnly, nullptr);
        const std::unique_ptr<Database, Close> database(handle, close);
        if (status != 0) return std::nullopt;

        Statement* raw = nullptr;
        const auto prepared = prepare(database.get(), query, -1, &raw, nullptr);
        const std::unique_ptr<Statement, Finalize> statement(raw, finalize);
        constexpr int resultRow = 100;
        if (prepared != 0 || step(statement.get()) != resultRow) return std::nullopt;
        return read(statement.get());
    }

    template <typename Function>
    Function api(const char* name) const {
        return sqlite ? reinterpret_cast<Function>(GetProcAddress(sqlite, name)) : nullptr;
    }

    std::string filename;
    HMODULE sqlite = LoadLibraryExW(L"winsqlite3.dll", nullptr, LOAD_LIBRARY_SEARCH_SYSTEM32);
};

} // namespace sky
