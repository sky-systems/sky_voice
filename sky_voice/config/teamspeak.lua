-- Applies when Config.Provider is "teamspeak". See teamspeak_plugin/README.md for setup.
Config.TeamSpeak = {
    -- Unique Identifier of the TeamSpeak server.
    ServerUid = "",

    -- Positive gameplay channel ID. Set sky_voice_ts3_channel_password in server.cfg for a protected channel.
    ChannelId = 0,

    --[[
        Excluded channels

        Each entry (integer)
            The positive ID of a TeamSpeak channel where in-game voice and automatic moves pause.
            Add each channel and subchannel separately. Keep ChannelId out of this list.

        Example
            ExcludedChannels = { 12, 14 }
    ]]
    ExcludedChannels = {},

    -- Gameplay nickname. Supports {serverid}, {playername}, {channelid} and {guid}. Set false to keep the current name.
    NamePattern = "[{serverid}] {playername}",

    -- Both radio slots use the same rules. A single frequency wins over the first matching range, then Default.
    RadioCoverage = {
        --[[
            Default coverage for all frequencies

            Mode (string, optional)
                "global"  Uses the channel's existing routing and playback settings.
                "direct"  Radios must be within Distance of each other and in the same routing bucket.
                "tower"   Both radios must reach an enabled tower in Network and be in the same routing bucket.
                          The shipped default uses the vanilla network.
            Distance (number)          Positive radius in metres. Required for "direct".
            Network (string)           Name from an enabled vanilla or custom tower network. Required for "tower".
            Fade (boolean, optional)   true reduces volume at the edge of direct or tower coverage. Defaults to true.
            Filter (string, optional)  Built-in or custom TeamSpeak profile from config/effects.lua. Defaults to Filters.Radio.
        ]]
        Default = { Mode = "tower", Network = "vanilla" },

        --[[
            Single-frequency overrides

            Key (number)               Exact positive frequency, for example [101] or [101.5].
            Mode (string, optional)    "global" uses channel routing, "direct" uses nearby radios, "tower" uses a tower network.
            Distance (number)          Positive radius in metres for "direct". Required when switching to this mode.
            Network (string)           Vanilla or custom network name for "tower". Required when switching to this mode.
            Fade (boolean, optional)   true fades at the coverage edge. Inherits from the same mode or defaults to true.
            Filter (string, optional)  Built-in or custom TeamSpeak profile from config/effects.lua.

            Omitted values come from the matching range or Default. Distance and Network only inherit within the same mode.
        ]]
        Channels = {
            -- [101] = {
            --     Mode = "direct",
            --     Distance = 800.0,
            --     Fade = false
            -- },
            -- [201] = {
            --     Filter = "clean"
            -- }
        },

        --[[
            Frequency ranges, checked from top to bottom

            From (number)              First included positive frequency. Decimals are allowed.
            To (number)                Last included frequency. Must be at least From.
            Mode (string, optional)    "global" uses channel routing, "direct" uses nearby radios, "tower" uses a tower network.
            Distance (number)          Positive radius in metres for "direct". Required when switching to this mode.
            Network (string)           Vanilla or custom network name for "tower". Required when switching to this mode.
            Fade (boolean, optional)   true fades at the coverage edge. Inherits from the same mode or defaults to true.
            Filter (string, optional)  Built-in or custom TeamSpeak profile from config/effects.lua.

            Omitted values come from Default. Distance and Network only inherit within the same mode.
            Configure at least one tower in Network before enabling the example.
        ]]
        Ranges = {
            -- {
            --     From = 200,
            --     To = 299,
            --     Mode = "tower",
            --     Network = "city"
            -- }
        }
    },

    --[[
        GTA V map towers from config/radio_towers.lua

        Enabled (boolean)  true loads the GTA V coordinates. The shipped config enables them.
        Network (string)   Shared name referenced by tower-mode rules. Defaults to "vanilla".
        Distance (number)  Positive reception radius in metres for each loaded position. Starts at 1200.0.

        Before disabling this network, change its coverage rules to another tower network, "global" or "direct".
        Entries in RadioTowers with the same key replace that specific tower.
    ]]
    VanillaRadioTowers = {
        Enabled = true,
        Network = "vanilla",
        Distance = 1200.0
    },

    --[[
        Custom radio towers

        Key (string)               Unique tower name used by setRadioTowerEnabled, e.g. custom_hq.
        Network (string)           Shared non-empty name. Radios can use different towers in the same network.
                                   Use the vanilla Network value to connect to the enabled GTA V towers.
        Position (table|vector3)   GTA world position. Use { x = ..., y = ..., z = ... } with three numbers or vector3.
        Distance (number)          Positive tower coverage radius in metres.
        Enabled (boolean, optional)
            true starts the tower online. false starts it offline. Defaults to true.
        Bucket (integer, optional)
            Non-negative FiveM routing bucket ID. Omit to make this tower available in every bucket.
    ]]
    RadioTowers = {
        -- custom_hq = {
        --     Network = "city",
        --     Position = { x = 440.0, y = -981.0, z = 55.0 },
        --     Distance = 2200.0,
        --     Enabled = true,
        --     Bucket = 0
        -- },
        -- sandy_shores = {
        --     Network = "city",
        --     Position = { x = 1853.0, y = 3689.0, z = 55.0 },
        --     Distance = 2200.0
        -- }
    },

    --[[
        Receiver audio presets

        Available values for each field (string)
            Use a built-in name below or a profile with a TeamSpeak section in config/effects.lua.
            "clean"      Unfiltered speech.
            "radio"      Brighter, distorted radio sound.
            "speaker"    Softer device speaker.
            "telephone"  Narrower voice band.
            "pa"         Amplified public-address speaker.
            "muffled"    Reduced high frequencies.

        Proximity    Nearby speech. Default "clean".
        Megaphone    Handheld megaphones and microphones without a speaker group. Default "clean".
        Radio        Primary and secondary radio reception. Default "radio".
        RadioSpeaker Radio audio for nearby players while the device's speaker is on. Default "radio".
        Call         Audio between call participants. Default "clean".
        CallSpeaker  Call audio for nearby players while speakerphone is on. Default "speaker".
        Announcement
            Fixed microphone speaker groups. Default "pa". A group can override it with its filter field.
    ]]
    Filters = {
        Proximity = "clean",
        Megaphone = "clean",
        Radio = "radio",
        RadioSpeaker = "radio",
        Call = "clean",
        CallSpeaker = "speaker",
        Announcement = "pa"
    },

    --[[
        Proximity acoustics

        Rooms    Attenuates speech between different GTA interior rooms or between indoors and outdoors.
        Floors   Mutes speech between indoor floors by default. Takes priority over Rooms.
        Vehicles Attenuates speech between a vehicle and the outside. Applies after Floors and Rooms.

        Fields for each rule
            Enabled (boolean)  true applies the rule. false skips it.
            Filter (string)    Built-in or custom TeamSpeak profile from config/effects.lua.
            Volume (number)    Multiplier from 0.0 (silent) to 1.0 (full volume within speaking range).

        Floors.VerticalDistance (number)       Positive height difference in metres.
        Vehicles.IncludeOtherVehicles (boolean) true also applies between occupants of separate vehicles.

        Players must be in the same FiveM routing bucket to hear proximity voice.
    ]]
    Acoustics = {
        Rooms = { Enabled = true, Filter = "muffled", Volume = 0.18 },
        Floors = { Enabled = true, Filter = "muffled", Volume = 0.0, VerticalDistance = 3.0 },
        Vehicles = { Enabled = false, Filter = "muffled", Volume = 0.7, IncludeOtherVehicles = false }
    },

    -- Routing update interval in milliseconds. Use a whole number from 80 to 500.
    UpdateMs = 120,

    -- Radio and phone speaker range in metres, from 0.5 to 32.
    SpeakerDistance = 8.0
}
