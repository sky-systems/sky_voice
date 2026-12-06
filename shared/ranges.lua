VoiceRanges = {
    max_custom_distance = 0.0,
    max_megaphone_distance = 0.0
}

function VoiceRanges.SetModes(modes, default_mode)
    local indices = {}
    local max_distance = 0.0
    for index, mode in ipairs(modes) do
        indices[mode.name] = index
        max_distance = math.max(max_distance, mode.distance)
    end
    VoiceRanges.modes = modes
    VoiceRanges.default_mode = default_mode
    VoiceRanges.mode_indices = indices
    VoiceRanges.max_mode_distance = max_distance
end

VoiceRanges.SetModes(Config.modes, Config.default_mode)

local megaphone = Config.Megaphone
if megaphone.Enabled then
    local max_profile_distance = 0.0
    for name, profile in pairs(megaphone.Profiles) do
        local distance = profile.distance
        assert(type(distance) == "number" and distance >= 0.5 and distance < math.huge,
            ("Invalid megaphone distance in profile %s."):format(name))
        max_profile_distance = math.max(max_profile_distance, distance)
    end

    local custom_limit = megaphone.MaxCustomDistance
    if custom_limit ~= nil then
        assert(type(custom_limit) == "number" and custom_limit >= 0.5 and custom_limit < math.huge,
            "Invalid Config.Megaphone.MaxCustomDistance.")
    end
    VoiceRanges.max_custom_distance = custom_limit or max_profile_distance
    VoiceRanges.max_megaphone_distance = math.max(max_profile_distance, VoiceRanges.max_custom_distance)
end
