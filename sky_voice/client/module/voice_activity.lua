local voice_observers = {}
local voice_reading
local watching_native = false

function VoiceClient.IsProximityReady(state)
    if not state.proximity_ready then return false end
    if state.proximity_generation == nil then return true end
    return state.proximity_request ~= nil and state.proximity_request == VoiceClient.proximity_request
end

local function publish_voice(state, voice_enabled, mic_enabled, volume, talking, native_player)
    local teamspeak = state.backend == "teamspeak"
    local ready = (state.backend == "enhanced" and VoiceClient.IsProximityReady(state))
        or (LegacyVoice and LegacyVoice.ready) or state.teamspeak_connected == true
    local blocked = state.muted and "muted"
        or teamspeak and not ready and "teamspeak_disconnected"
        or voice_enabled == false and "voice_off"
        or mic_enabled == false and "mic_off"
    local can_talk = ready and not blocked
    if can_talk and native_player then talking = NetworkIsPlayerTalking(native_player) end
    talking = can_talk and talking and talking ~= 0 or false

    local status = blocked or (not ready and "unavailable") or (talking and "speaking" or "idle")
    local previous = voice_reading
    if previous and previous.status == status and previous.ready == ready and previous.teamspeak == teamspeak
        and previous.voice_enabled == voice_enabled and previous.mic_enabled == mic_enabled and previous.volume == volume then
        return can_talk
    end

    local reading = {
        teamspeak = teamspeak,
        ready = ready,
        voice_enabled = voice_enabled,
        mic_enabled = mic_enabled,
        volume = volume,
        mic_muted = not not blocked,
        talking = talking,
        status = status
    }
    voice_reading = reading
    for _, observe in pairs(voice_observers) do observe(reading) end
    return can_talk
end

function VoiceClient.RefreshTeamSpeakVoice()
    local state = VoiceClient.state
    if not state or state.error then
        voice_reading = nil
        return
    end
    local status = state.teamspeak_connected and VoiceClient.teamspeak_status or nil
    publish_voice(state, status and status.sound, status and status.mic, nil, status and status.talking)
end

function VoiceClient.ObserveVoice(name, listener)
    local previous = voice_observers[name]
    voice_observers[name] = listener
    if not listener then return end
    if previous ~= listener and voice_reading then listener(voice_reading) end
    if Config.Provider == "teamspeak" or watching_native then return end

    watching_native = true
    CreateThread(function()
        local player = PlayerId()
        local next_profile_read = 0
        local voice_enabled, mic_enabled, volume
        while next(voice_observers) do
            local state = VoiceClient.state
            if not state or state.error then break end

            local now = GetGameTimer()
            if now >= next_profile_read then
                voice_enabled, mic_enabled, volume = VoiceClient.ReadGameVoiceProfile()
                next_profile_read = now + 1000
            end
            local can_talk = publish_voice(state, voice_enabled, mic_enabled, volume, nil, player)
            Wait(can_talk and 150 or 500)
        end
        voice_reading = nil
        watching_native = false
    end)
end
