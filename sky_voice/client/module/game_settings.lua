local voice_enabled_setting = 720
local voice_volume_setting = 722
local mic_enabled_setting = 723

local profile = {
    { "voice_enabled", voice_enabled_setting, true },
    { "voice_volume", voice_volume_setting },
    { "mic_enabled", mic_enabled_setting, true },
    { "voice_mode", 725 },
    { "mic_volume", 726 },
    { "mic_sensitivity", 727 }
}

local switches = {
    { "echo_cancellation", "voice_enableEchoCancellation" },
    { "mic_normalization", "voice_enableVoiceNormalization" },
    { "noise_suppression", "voice_enableNoiseSuppression" }
}

local function profile_toggle(value)
    if value == 0 or value == 1 then return value == 1 end
end

function VoiceClient.ReadGameVoiceProfile()
    local voice_enabled = profile_toggle(GetProfileSetting(voice_enabled_setting))
    local mic_enabled = profile_toggle(GetProfileSetting(mic_enabled_setting))
    local volume = GetProfileSetting(voice_volume_setting)
    if type(volume) ~= "number" or volume < 0 then volume = nil end
    return voice_enabled, mic_enabled, volume
end

local voice_observers = {}
local watching_voice = false

function VoiceClient.ObserveVoice(name, listener)
    voice_observers[name] = listener
    if watching_voice or not listener then return end
    watching_voice = true
    CreateThread(function()
        local player = PlayerId()
        local next_profile_read = 0
        local reading = {}
        while next(voice_observers) do
            local state = VoiceClient.state
            if not state or state.error then break end

            local now = GetGameTimer()
            local teamspeak = state.backend == "teamspeak"
            reading.teamspeak = teamspeak
            local ts = teamspeak and VoiceClient.teamspeak_status
            if teamspeak then
                reading.voice_enabled = ts and ts.sound
                reading.mic_enabled = ts and ts.mic
                reading.volume = nil
            elseif now >= next_profile_read then
                reading.voice_enabled, reading.mic_enabled, reading.volume = VoiceClient.ReadGameVoiceProfile()
                next_profile_read = now + 1000
            end

            reading.ready = state.backend == "enhanced" or LegacyVoice.ready or state.teamspeak_connected == true
            local blocked = state.muted and "muted"
                or teamspeak and not reading.ready and "teamspeak_disconnected"
                or reading.voice_enabled == false and "voice_off"
                or reading.mic_enabled == false and "mic_off"
            reading.mic_muted = not not blocked
            local can_talk = reading.ready and not blocked
            local talking = can_talk and (teamspeak and ts and ts.talking or not teamspeak and NetworkIsPlayerTalking(player))
            reading.talking = talking and talking ~= 0 or false
            reading.status = blocked or (not reading.ready and "unavailable") or (reading.talking and "speaking" or "idle")

            for _, observe in pairs(voice_observers) do observe(reading) end
            Wait(can_talk and 150 or 500)
        end
        watching_voice = false
    end)
end

function VoiceClient.ReadGameVoiceSettings()
    local values = {}
    for _, setting in ipairs(profile) do
        local label, index, boolean = table.unpack(setting)
        local value = GetProfileSetting(index)
        if label == "voice_mode" then
            value = (value == 1 and "voice_ptt") or (value == 0 and "voice_activated") or nil
        elseif boolean then
            value = profile_toggle(value)
        elseif type(value) ~= "number" or value < 0 then
            value = nil
        end
        if value ~= nil then values[#values + 1] = { label, value } end
    end
    for _, setting in ipairs(switches) do
        local value = GetConvar(setting[2], "")
        if value == "true" or value == "false" or value == "1" or value == "0" then
            values[#values + 1] = { setting[1], value == "true" or value == "1" }
        end
    end
    local bitrate = GetConvarInt("voice_inBitrate", 0)
    if bitrate > 0 then values[#values + 1] = { "voice_bitrate", bitrate / 1000 } end
    return values
end
