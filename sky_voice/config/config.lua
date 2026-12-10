Config = {}

-- Use "native" for FiveM voice or "teamspeak" with config/teamspeak.lua.
Config.Provider = "native"

Config.Commands = {
    Settings = "voice_settings",
    Admin = "voice_admin",
    Cycle = "voice_cycle",
    Radio = "voice_radio", -- Primary radio push-to-talk.
    Volume = "voice_volume",
    Intent = "voice_intent",
    Mute = "voice_mute",
    Microphone = "voice_microphone",
}

Config.RangeHud = {
    Enabled = true,
    Position = "bottom-right"
}

Config.MuteHud = {
    Enabled = true,
    Position = "top-center"
}

-- Voice encoding bitrate in bits per second. Try 48000 if players hear dropouts.
-- Set to false to manage voice_inBitrate in server.cfg.
Config.VoiceBitrate = 64000

-- Enhanced and TeamSpeak. Non-spatial channels reach members at any distance.
-- Spatial channels use 3D audio. The player's speaking range also limits reception.
Config.EnhancedChannels = {
    Radio = { Mode = "non-spatial", MaxDistance = 25.0 },
    Call = { Mode = "non-spatial", MaxDistance = 25.0 }
}

Config.Megaphone = {
    Enabled = true,
    Target = "none", -- "none" uses E, "ox_target" uses Ox when available, "code" uses server exports only.
    MaxCustomDistance = 150.0,
    TemporaryStationRadius = 2.0,
    Profiles = {
        megaphone = { distance = 35.0 },
        microphone = { distance = 80.0 }
    },
    Stations = {
        -- Example position at the Vespucci Beach Festival booth.
        festival_stage = {
            position = { x = -1752.9060, y = -830.9851, z = 13.55 },
            radius = 2.0,
            bucket = 0,
            profile = "microphone",
            interact = true
        }
    }
}

-- When false, speaking range presets and their default are read from this file.
Config.allow_ingame_range_edit = true
Config.modes = {
    { name = "whisper", distance = 1.5 },
    { name = "normal", distance = 5.0 },
    { name = "shout", distance = 12.0 }
}
Config.default_mode = 2
Config.max_modes = 16
Config.max_proximity_distance = 50.0
Config.mode_key = "F11"
Config.radio_key = "LMENU" -- Left Alt, primary radio.

Config.public_radio_limit = 99
Config.allow_radio_ace = false -- Enable sky_voice.radio.<channel> for client joins.
Config.max_radio_channel = 9999
Config.legacy_interval_ms = 200

-- Opt in for phone resources that authorize calls entirely on the client.
Config.allow_client_calls = false
