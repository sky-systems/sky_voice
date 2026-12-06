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
