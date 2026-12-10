-- Applies when Config.Provider is "teamspeak". See teamspeak_plugin/README.md for setup.
Config.TeamSpeak = {
    -- Copy the Unique Identifier of the virtual server from TeamSpeak.
    ServerUid = "",

    -- Numeric ID of the gameplay channel. For protected channels, set
    -- sky_voice_ts3_channel_password in server.cfg before starting the resource.
    ChannelId = 0,

    -- Skip automatic moves in these TeamSpeak channels and pause in-game voice there.
    -- List each support, AFK or waiting room by its numeric TeamSpeak channel ID.
    ExcludedChannels = {},

    -- Optional. Let the plugin open this address when a matching TeamSpeak tab is missing.
    -- Use the address players enter in TeamSpeak, for example "ts.example.com:9988".
    ServerAddress = "",

    -- TeamSpeak nickname in the gameplay channel. Set false to keep the player's nickname.
    -- Placeholders are {serverid}, {playername}, {channelid}, and {guid}.
    NamePattern = "[{serverid}] {playername}",

    -- Commands omit the + and - prefixes. Players can rebind the keys in FiveM.
    -- Normal speaking mode and its PTT key are set in TeamSpeak.
    Controls = {
        PrimaryRadio = { Command = Config.Commands.Radio, Key = Config.radio_key }, -- voice_radio, Left Alt
        SecondaryRadio = { Command = "voice_radio_secondary", Key = "CAPITAL" } -- Caps Lock
    },

    UpdateMs = 120,
    SpeakerDistance = 8.0
}
