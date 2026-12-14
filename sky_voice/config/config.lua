Config = {}

-- Use "native" for FiveM voice or "teamspeak" with config/teamspeak.lua.
Config.Provider = "native"

-- true lets admins save range presets in Voice Management. false uses the list below.
Config.allow_ingame_range_edit = true

-- Outgoing voice is muted by default while a player is dead or downed.
-- "listen" keeps receive audio, "none" also silences receive audio, and "full" keeps voice enabled.
-- A trusted medical resource can choose an explicit mode for its own unconsciousness state.
Config.DeathVoice = { Enabled = true, Mode = "listen" }

-- Voice Management map. Coordinates are available only to players with the sky_voice.admin ACE.
Config.Admin = { Map = true }

--[[
    Speaking range presets, in the order the hotkey cycles through them

    name (string)             Unique preset ID up to 32 letters, digits or underscores.
    distance (number)         Range in metres, from 0.5 to Config.max_proximity_distance. Use distinct distances.
    label (string, optional)  Custom display name up to 96 bytes. "whisper", "normal" and "shout" use translations
                              by default. Other presets fall back to their name.

    Config.default_mode is the 1-based position of the initial preset in this list.
]]
Config.modes = {
    { name = "whisper", distance = 1.5 },
    { name = "normal", distance = 5.0 },
    { name = "shout", distance = 12.0 }
}
Config.default_mode = 2
Config.max_modes = 16
Config.max_proximity_distance = 50.0

--[[
    Command names

    Use command names without the leading slash.
        Settings    Opens personal Voice Settings.
        Admin       Opens Voice Management. Requires the sky_voice.admin ACE.
        Test        Opens Voice Test. Requires VoiceTest and the sky_voice.admin ACE.
        Cycle       Switches to the next speaking range.
        RangePreview
            Shows the effective speaking radius for three seconds. Set false to disable.
        Radio       Primary push-to-talk. Supply the name without the + or - prefix.
        SecondaryRadio
                    Secondary push-to-talk. Use a distinct name without the + or - prefix.
        Volume      Sets the supported radio and call playback levels.
        Intent      Changes Legacy Mumble input to speech or music.
        Mute        Mutes or unmutes a player on the server. Requires moderation permission.
        Microphone  Places or removes a temporary microphone. Available with interactive megaphone targets.
        VehicleMegaphone
                    Vehicle megaphone push-to-talk. Supply the name without the + or - prefix.
]]
Config.Commands = {
    Settings = "voice_settings",
    Admin = "voice_admin",
    Test = "voice_test",
    Cycle = "voice_cycle",
    RangePreview = "voice_range",
    Radio = "voice_radio",
    SecondaryRadio = "voice_radio_secondary",
    Volume = "voice_volume",
    Intent = "voice_intent",
    Mute = "voice_mute",
    Microphone = "voice_microphone",
    VehicleMegaphone = "voice_vehicle_megaphone",
}

-- Default FiveM keyboard bindings. Players can rebind them in FiveM Settings.
-- An empty string leaves a key unbound. "LMENU" is left Alt.
Config.mode_key = "F11"
Config.radio_key = "LMENU"
Config.secondary_radio_key = ""

--[[
    Animation for both radio PTT bindings

    Enabled (boolean)  Enables Sky Voice's animation. Disable if a separate script plays it.
    Default (string)   Preset to use when no clothing rule matches.
    Presets (table)    Named dict and clip pairs available on the client.
                       Use streamed dictionaries for custom animations.

    Clothing (list)    First matching entry wins. An empty list uses Default for everyone.
        Model (string, optional)  Ped model name, e.g. mp_m_freemode_01.
        Component (integer)      Clothing slot from 0 to 11, e.g. 9 for body armour.
        Drawable (integer)       Drawable index as seen in the server's clothing menu.
        Texture (integer, optional)
                                 Texture index. Omit to match every texture of the drawable.
        Preset (string)          Entry from Presets.

    Existing pma-voice animation exports can override the clip or disable the animation.
]]
Config.RadioAnimation = {
    Enabled = true,
    Default = "shoulder",
    Presets = {
        shoulder = { dict = "random@arrests", clip = "generic_radio_chatter" },
        earpiece = { dict = "cellphone@", clip = "cellphone_call_listen_base" }
    },
    Clothing = {
        -- { Model = "mp_m_freemode_01", Component = 9, Drawable = 14, Texture = 0, Preset = "earpiece" }
    }
}

-- Default radio mic clicks. Players can override this in Voice Settings.
-- "script" follows setVoiceProperty("micClicks", enabled), "always" plays, "never" silences.
Config.MicClickMode = "script"

-- Enable the admin test panel on a test server.
Config.VoiceTest = false

--[[
    Speaking range and connection HUD

    Enabled (boolean)  true shows the HUD, false hides it. Players can override this default.
    Position (string)  Default position. Players can override it.

    Position values
        "top-left",    "top-center",    "top-right"
        "center-left", "center",        "center-right"
        "bottom-left", "bottom-center", "bottom-right"
]]
Config.RangeHud = {
    Enabled = true,
    Position = "bottom-right"
}

--[[
    Server mute notice

    Enabled (boolean)  true shows the notice, false hides it. Players can override this default.
    Position (string)  Default position. Players can override it.

    Position values
        "top-left",    "top-center",    "top-right"
        "center-left", "center",        "center-right"
        "bottom-left", "bottom-center", "bottom-right"
]]
Config.MuteHud = {
    Enabled = true,
    Position = "top-center"
}

-- Voice encoding bitrate in bits per second. Try 48000 if players hear dropouts.
-- Set to false to manage voice_inBitrate in server.cfg.
Config.VoiceBitrate = 64000

--[[
    Default channel playback for FiveM Enhanced and TeamSpeak

    Radio (table)  Default for radio channels.
    Call (table)   Default for calls.

    Fields for each entry
        Mode (string, optional)
            "non-spatial"  2D playback for channel members. Default.
            "spatial"      3D playback positioned at the speaker.
        MaxDistance (number)
            Required for "spatial". Greater than 0 and at most 512 metres.
            The player's speaking range can reduce the distance. TeamSpeak radio coverage can set its own reach.
]]
Config.EnhancedChannels = {
    Radio = {
        Mode = "non-spatial",
        MaxDistance = 25.0
    },
    Call = {
        Mode = "non-spatial",
        MaxDistance = 25.0
    }
}

--[[
    Megaphone and microphone options

    Enabled (boolean)
        true enables handheld megaphones and microphone stations.
    Target (string, optional)
        "none"       In-game E prompt.
        "ox_target"  Target zone, with an E-prompt fallback when ox_target is unavailable.
        "code"       Activate from a server export. Default when omitted.
    MaxCustomDistance (number, optional)
        Maximum custom range in metres, at least 0.5. Defaults to the highest configured profile distance.
    TemporaryStationRadius (number, optional)
        Positive interaction radius in metres for temporary stations. Defaults to 2.0.
]]
Config.Megaphone = {
    Enabled = true,
    Target = "none",
    MaxCustomDistance = 150.0,
    TemporaryStationRadius = 2.0,

    --[[
        Handheld megaphone items

        Key (string)               Inventory item ID. Existing inventory definitions are kept.
        Enabled (boolean, optional)
                                   true registers the item through sky_base. Defaults to true for custom entries.
        Label (string)             Display name for integrations that register items from this config.
        Weight (number)            Weight in grams.
        Profile (string)           Name from Profiles, which sets the range and optional audio effect.
        Image (string, optional)   Inventory image filename. Copy the file to your inventory's image folder.

        ox_inventory requires an item in data/items.lua with consume = 0. Bind the item through sky_base,
        then use it on foot to toggle it or switch directly to a different handheld megaphone.
    ]]
    Items = {
        megaphone = {
            Enabled = false,
            Label = "Megaphone",
            Weight = 600,
            Profile = "megaphone",
            Image = "megaphone.png"
        }
    },

    --[[
        Vehicle megaphone

        Enabled (boolean)  Enables a hold-to-use keybind. Release it to restore normal range.
        Key (string)       Default FiveM keyboard key, or "" to leave it unbound.
        Profile (string)   Amplification profile from Profiles.
        Classes (list)     Allowed GTA vehicle classes as a numeric ID or an alias.
                           Set {} to require a server-verified entry in Models.

             0  "compacts"
             1  "sedans"
             2  "suvs"
             3  "coupes"
             4  "muscle"
             5  "sports_classics"
             6  "sports"
             7  "super"
             8  "motorcycles"
             9  "off_road"
            10  "industrial"
            11  "utility"
            12  "vans"
            13  "cycles"
            14  "boats"
            15  "helicopters"
            16  "planes"
            17  "service"
            18  "emergency"
            19  "military"
            20  "commercial"
            21  "trains"
            22  "open_wheel"

            Example: Classes = { "emergency", "helicopters" }
        Models (list)      Additional allowed spawn names. Add-ons with class 18 match Classes by default.
        ExcludedModels (list, optional)
                           Spawn names always denied, even when their class is allowed.
        Seats (list)       Allowed seat indices. -1 is the driver, 0 is the front passenger.
                           Other passengers are numbered starting at 1.
        Jobs (table)       Job names mapped to their minimum grade, e.g. police = 0.
                           {} allows any job. A non-empty list uses sky_jobs_base.
    ]]
    Vehicle = {
        Enabled = true,
        Key = "",
        Profile = "megaphone",
        Classes = { "emergency" },
        Models = {},
        ExcludedModels = {},
        Seats = { -1, 0 },
        Jobs = {
            -- police = 0,
            -- sheriff = 1,
        }
    },

    --[[
        Amplification profiles

        Key (string)       Unique profile name referenced by stations and the megaphone API.
        distance (number)         Amplified speaking range in metres. Use 0.5 or greater.
        effect (string, optional)
                                  Effect from config/effects.lua for Legacy Native Audio or TeamSpeak.
                                  Omit to use the Megaphone route's default. "clean" selects unfiltered voice.
    ]]
    Profiles = {
        megaphone = { distance = 35.0, effect = "pa" },
        microphone = { distance = 80.0 }
    },

    --[[
        Fixed TeamSpeak speaker groups

        Key (string)               Unique group name used by a station's speaker_group field.
        filter (string, optional)  Built-in or custom TeamSpeak profile from config/effects.lua.
                                   Defaults to Config.TeamSpeak.Filters.Announcement.
        speakers (list)           One or more loudspeakers. Each listener hears the strongest speaker in range.

        Fields for each speaker
            position (table|vector3)    GTA world position. Use { x = ..., y = ..., z = ... } with three numbers or vector3.
            distance (number)          Positive audible radius in metres from this speaker.
            volume (number, optional)  0.0 is silent. 1.0 is full volume and the default.
    ]]
    SpeakerGroups = {
        -- festival = {
        --     filter = "pa",
        --     speakers = {
        --         {
        --             position = { x = -1748.0, y = -829.0, z = 14.0 },
        --             distance = 45.0,
        --             volume = 1.0
        --         },
        --         {
        --             position = { x = -1700.0, y = -804.0, z = 14.0 },
        --             distance = 30.0,
        --             volume = 0.8
        --         }
        --     }
        -- },
    },

    --[[
        Permanent microphone stations

        Key (string)                     Unique station name used by the microphone API.
        position (table|vector3)         GTA world position. Use { x = ..., y = ..., z = ... } with three numbers or vector3.
        radius (number)                  Positive interaction radius in metres.
        bucket (integer, optional)        Limit this station to a non-negative FiveM routing bucket ID. Omit for all buckets.
        profile (string)                 Existing name from Profiles, e.g. "microphone".
        speaker_group (string, optional)  Name from SpeakerGroups for TeamSpeak output. Omit to use the profile at the mic.
                                          Each group allows one active microphone per routing bucket.
        interact (boolean, optional)      true shows the prompt/target defined by Target. Defaults to false.
                                          With Target = "code" the station is available through the server API.
    ]]
    Stations = {
        -- Example position at the Vespucci Beach Festival booth.
        festival_stage = {
            position = { x = -1752.9060, y = -830.9851, z = 13.55 },
            radius = 2.0,
            bucket = 0,
            profile = "microphone",
            -- speaker_group = "festival",
            interact = true
        }
    }
}

Config.legacy_interval_ms = 200

-- Opt in for phone resources that authorize calls entirely on the client.
Config.allow_client_calls = false

-- Validates client-initiated LB Phone joins against the vendor's active server call.
-- SD Phone and D-Phone server adapters use the existing server-side PMA exports.
Config.PhoneIntegrations = {
    LBPhone = true
}
