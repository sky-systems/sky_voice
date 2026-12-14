VoiceCapabilities = {}

function VoiceCapabilities.LegacyNativeAudio()
    local value = GetConvar("voice_useNativeAudio", "false")
    return value == "true" or value == "1"
end

function VoiceCapabilities.Read(backend, failure)
    local ready = backend ~= nil and failure == nil
    local legacy = ready and backend == "legacy"
    local enhanced = ready and backend == "enhanced"
    local teamspeak = ready and backend == "teamspeak"
    local legacy_native_audio = legacy and VoiceCapabilities.LegacyNativeAudio()
    local megaphone = ready and Config.Megaphone.Enabled == true
    return {
        backend = backend,
        ready = ready,
        error = failure,
        proximity = ready,
        deathVoice = ready and (not Config.DeathVoice or Config.DeathVoice.Enabled ~= false),
        muteOverrides = ready,
        radio = ready,
        secondaryRadio = ready,
        phone = ready,
        megaphone = megaphone,
        fixedMicrophone = megaphone,
        rangeEditing = ready and Config.allow_ingame_range_edit ~= false,
        channelModes = enhanced or teamspeak,
        radioVolume = legacy or teamspeak,
        secondaryRadioVolume = teamspeak,
        callVolume = legacy or teamspeak,
        radioStereo = legacy_native_audio or teamspeak,
        callStereo = teamspeak,
        localProximityOverride = legacy,
        localPlayerMute = legacy,
        submixes = legacy_native_audio,
        voiceEffects = legacy_native_audio or teamspeak,
        interiorIsolation = enhanced and Config.InteriorVoice ~= nil and Config.InteriorVoice.Enhanced == true,
        interiorMuffling = legacy_native_audio and Config.InteriorVoice ~= nil and Config.InteriorVoice.Legacy ~= nil
            and Config.InteriorVoice.Legacy.Enabled == true,
        callSpeaker = teamspeak,
        radioSpeaker = teamspeak,
        radioCoverage = teamspeak,
        teamSpeakStatus = teamspeak,
        announcementSpeakers = megaphone and teamspeak
    }
end
