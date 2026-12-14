-- Room acoustics for native proximity voice. Channel calls and radio are independent.
Config.InteriorVoice = {
    -- true separates interiors, rooms and outdoors within each routing bucket.
    Enhanced = true,

    -- Legacy Native Audio applies this effect across room and interior boundaries.
    Legacy = { Enabled = true, Effect = "muffled" }
}

-- Voice effects for Legacy Native Audio and the TeamSpeak plugin.
Config.VoiceEffects = {
    --[[
        Legacy defaults by audio route

        Proximity  Normal nearby voice.
        Radio      Both radio slots.
        Call       Telephone voice.
        Megaphone  Amplified proximity voice.

        Use "clean" or any profile with a Legacy section below.
        TeamSpeak route defaults live in Config.TeamSpeak.Filters.
    ]]
    Legacy = {
        Proximity = "clean",
        Radio = "clean",
        Call = "clean",
        Megaphone = "clean"
    },

    --[[
        Named profiles for the defaults and setPlayerVoiceEffect.

        Name (string)
            Up to 32 ASCII letters, digits or underscores. "clean" is built in.
            On TeamSpeak, radio, speaker, telephone, pa and muffled are also built in.
            Use a new name to define a custom TeamSpeak profile.

        Legacy (table, optional)
            LowHz (number)          Lower frequency cutoff, 0 to 12000. Defaults to 0.
            HighHz (number)         Upper cutoff, greater than LowHz and at most 24000. Defaults to 8000.
            ModulationHz (number)   Ring modulator frequency, 0 to 2000. Defaults to 0.
            ModulationMix (number)  Ring modulation blend, 0.0 to 1.0. Defaults to 0.0.
            Gain (number)           Playback level, 0.0 to 1.0. Defaults to 1.0.

        TeamSpeak (table, optional)
            Input (number)          Linear input gain, 0.0 to 4.0. Defaults to 1.0.
            LowCut (number)         Bass removal coefficient, 0.0 to 1.0. Defaults to 0.0.
            Smoothing (number)      Low-pass blend, 0.001 to 1.0. Defaults to 1.0.
                                    Smaller values darken the sound.
            Limiter (number)        Peak level, 0.001 to 1.0. Defaults to 1.0.
            ModulationHz (number)   Ring modulator frequency, 0 to 2000. Defaults to 0.
            ModulationMix (number)  Ring modulation blend, 0.0 to 1.0. Defaults to 0.0.
    ]]
    Profiles = {
        radio = { Legacy = { LowHz = 300.0, HighHz = 3600.0 } },
        telephone = { Legacy = { LowHz = 260.0, HighHz = 3900.0 } },
        speaker = { Legacy = { LowHz = 180.0, HighHz = 5800.0 } },
        pa = { Legacy = { LowHz = 190.0, HighHz = 4500.0 } },
        muffled = { Legacy = { HighHz = 1250.0, Gain = 0.18 } },
        disguise = {
            Legacy = { LowHz = 240.0, HighHz = 4100.0, ModulationHz = 76.0, ModulationMix = 0.72 },
            TeamSpeak = { LowCut = 0.015, Smoothing = 0.45, ModulationHz = 76.0, ModulationMix = 0.72 }
        }
    }
}
