fx_version "cerulean"
games { "gta5", "gta5enhanced" }

author "Sky Systems"
description "Standalone voice for FiveM Legacy and Enhanced"
version "1.0.0"

dependency "/onesync"
node_version "22"
sky_voice_provider "true"
sky_voice_api "1"
sky_voice_death_voice "true"
provide "pma-voice"
provide "saltychat"
provide "yaca-voice"

shared_scripts {
    "config/config.lua",
    "config/effects.lua",
    "shared/modules.lua",
    "shared/ranges.lua",
    "shared/stations.lua",
    "shared/effects.lua",
    "shared/capabilities.lua",
    "compat/exports.lua"
}

server_scripts {
    "server/module/settings.lua",
    "server/module/channels.lua",
    "server/main.lua",
    "server/module/radio.lua",
    "server/module/phone.lua",
    "server/module/phone_integrations.lua",
    "server/module/pma.lua",
    "server/module/moderation.lua",
    "server/module/death.lua",
    "server/module/management.lua",
    "server/module/megaphone.lua",
    "server/module/megaphone_players.lua",
    "server/module/chat.lua",
    "server/module/compatible_calls.lua",
    "server/module/compatible_radio_access.lua",
    "server/module/voice_compatibility.lua",
    "server/init.lua",
    "server/module/effects.lua",
    "server/module/test.lua",
    "server/teamspeak/bootstrap.js"
}

client_scripts {
    "client/init/init.lua",
    "config/locales/*.lua",
    "client/module/voice_activity.lua",
    "client/module/mic_clicks.lua",
    "client/module/saltychat.lua",
    "client/module/yaca.lua",
    "client/init/main.lua",
    "client/module/hud.lua",
    "client/module/hud_integrations.lua",
    "client/module/death.lua",
    "client/module/stations.lua",
    "client/module/megaphone.lua",
    "client/module/radio_animation.lua",
    "client/module/radio.lua",
    "client/module/settings.lua",
    "client/module/management.lua",
    "client/module/pma.lua",
    "client/module/chat.lua",
    "client/module/test.lua",
    "client/init/backend.lua",
    "config/voice_connection.lua",
    "client/module/voice_connection.lua"
}

ui_page "ui/index.html"

files {
    "config/teamspeak.lua",
    "client/init/proximity.lua",
    "client/module/legacy_effects.lua",
    "client/module/interiors.lua",
    "client/module/game_settings.lua",
    "client/module/lipsync.lua",
    "client/module/teamspeak.lua",
    "ui/index.html",
    "ui/settings.css",
    "ui/settings.js",
    "ui/voice-connection.css",
    "ui/voice-connection.js",
    "ui/management.js",
    "ui/management-map.js",
    "ui/maps/san-andreas.webp",
    "ui/maps/cayo-perico.webp",
    "ui/audio/mic-click-start.wav",
    "ui/audio/mic-click-end.wav",
    "ui/items/megaphone.png",
    "ui/teamspeak.js",
    "ui/voice-test.js"
}
