-- Voice connection notice for native FiveM voice and TeamSpeak.
Config.VoiceConnection = {
    -- Mode (string)
    --   "floating"    Show a notice and keep gameplay controls available.
    --   "fullscreen"  Cover the screen and lock gameplay controls. Esc still opens the game menu.
    --   "off"         Disable the notice and its checks.
    Mode = "floating",

    -- Position (string)  Floating notice only.
    --   "top-left",    "top-center",    "top-right"
    --   "center-left", "center",        "center-right"
    --   "bottom-left", "bottom-center", "bottom-right"
    Position = "bottom-center",

    -- JoinGraceMs (number)        Delay after the game becomes playable on join.
    -- DisconnectGraceMs (number) Delay before showing a continuous voice issue.
    JoinGraceMs = 12000,
    DisconnectGraceMs = 2500,

    -- ShowTips (boolean)  Show the troubleshooting steps.
    -- HelpText (string)  Optional support instruction, for example "Discord → #support".
    ShowTips = true,
    HelpText = "",

    -- Optional player-facing TeamSpeak details. Use "" to hide either field.
    -- TeamSpeakAddress (string)  Public hostname or IP, optionally with port, e.g. "ts.example.com:9987".
    -- TeamSpeakChannel (string)  Name of the TeamSpeak channel players should enter.
    TeamSpeakAddress = "",
    TeamSpeakChannel = "",

    Checks = {
        -- Microphone (boolean)      Also show the notice when the player's microphone is turned off.
        -- TeamSpeakOutput (boolean) Show it when the player mutes TeamSpeak output.
        -- PausedChannel (boolean)   Also apply it in TeamSpeak's excluded support channels.
        Microphone = false,
        TeamSpeakOutput = false,
        PausedChannel = false
    },

    Style = {
        -- Panel, Text, Muted, Border, Accent, Backdrop (string)  CSS colors.
        -- Width (number)            Floating panel width in vh and fullscreen fallback.
        -- FullscreenWidth (number)  Fullscreen width in vh when tips or help are shown.
        -- Offset, Radius (number)         Dimensions in vh.
        -- Omit a field to use its default in ui/voice-connection.css.
        Panel = "#141414",
        Text = "#f5f5f5",
        Muted = "#b6b6b6",
        Border = "#393939",
        Accent = "#f5f5f5",
        Backdrop = "rgba(0, 0, 0, .84)",
        Width = 56,
        FullscreenWidth = 96,
        Offset = 4,
        Radius = 0.65
    },

    -- Messages (table)  Override a particular issue. All fields are optional.
    --   Title (string)        Heading. An empty value uses the localized default.
    --   Description (string)  Explanation. Use "" to hide it.
    --   Tips (list)           Ordered list of plain-text steps. Use {} to hide them.
    -- For translations, edit the voice_connection section in config/locales.
    -- Common keys include not_ready, voice_off, mic_off, legacy_disconnected, plugin_unreachable,
    -- plugin_update, version_mismatch, server_unavailable, channel_unavailable, paused and server_setup.
    Messages = {
        -- voice_off = {
        --     Title = "Enable voice chat",
        --     Tips = { "Open the FiveM settings and turn Voice Chat on." }
        -- }
    }
}
