fx_version "cerulean"
games { "gta5", "gta5enhanced" }

author "Sky Systems"
description "Standalone voice for FiveM Legacy and Enhanced"
version "1.0.1"

dependency "/onesync"
node_version "22"
provide "pma-voice"

shared_scripts {
    "config/config.lua",
    "config/teamspeak.lua",
    "shared/ranges.lua",
    "shared/stations.lua",
    "compat/exports.lua"
}

server_scripts {
    "server/module/settings.lua",
    "server/module/enhanced.lua",
    "server/module/channels.lua",
    "server/main.lua",
    "server/module/radio.lua",
    "server/module/phone.lua",
    "server/module/pma.lua",
    "server/module/moderation.lua",
    "server/module/megaphone.lua",
    "server/module/chat.lua",
    "server/module/teamspeak.lua",
    "server/teamspeak/session.js",
    "server/update_check.lua"
}

client_scripts {
    "client/init/init.lua",
    "config/locales/*.lua",
    "client/init/proximity.lua",
    "client/module/game_settings.lua",
    "client/module/saltychat.lua",
    "client/init/main.lua",
    "client/module/hud.lua",
    "client/module/stations.lua",
    "client/module/radio.lua",
    "client/module/settings.lua",
    "client/module/pma.lua",
    "client/module/chat.lua",
    "client/module/teamspeak.lua"
}

ui_page "ui/index.html"

files {
    "ui/index.html",
    "ui/settings.css",
    "ui/settings.js",
    "ui/teamspeak.js"
}
