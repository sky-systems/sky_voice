-- Applies when Config.Provider is "teamspeak". See teamspeak_plugin/README.md for setup.
Config.TeamSpeak = {
    -- Use the address players enter in TeamSpeak 3. Include a custom voice port if needed.
    -- Example: "ts.example.com" or "ts.example.com:9988".
    ServerAddress = "",

    -- Create a dedicated gameplay channel. Copy its numeric cid from ServerQuery channellist.
    -- For a protected channel set sky_voice_ts3_channel_password in server.cfg.
    ChannelId = 0,

    -- Commands omit the + and - prefixes. Players can rebind the keys in FiveM.
    -- Normal speaking mode and its PTT key are set in TeamSpeak.
    Controls = {
        PrimaryRadio = { Command = Config.Commands.Radio, Key = Config.radio_key }, -- voice_radio, Left Alt
        SecondaryRadio = { Command = "voice_radio_secondary", Key = "CAPITAL" } -- Caps Lock
    },

    UpdateMs = 120,
    SpeakerDistance = 8.0
}
