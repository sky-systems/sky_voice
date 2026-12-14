local profiles = VoiceEffects.legacy
local defaults = VoiceEffects.legacy_defaults
local interior_config = Config.InteriorVoice and Config.InteriorVoice.Legacy
local room_effect = interior_config and interior_config.Enabled and interior_config.Effect
if room_effect then
    assert(room_effect == "clean" or profiles[room_effect], "Config.InteriorVoice.Legacy.Effect must name a Legacy effect.")
    if not (GetInteriorFromEntity and GetRoomKeyFromEntity) then room_effect = nil end
end

local submixes = {}

local function get_submix(name, side)
    name = name or "clean"
    if name == "clean" and side == "center" then return nil end
    local profile = profiles[name]
    if not profile and name ~= "clean" then return nil end

    local key = name .. ":" .. side
    local cached = submixes[key]
    if cached ~= nil then return cached or nil end

    local submix = CreateAudioSubmix("sky_voice_" .. name .. "_" .. side)
    if submix < 0 then
        submixes[key] = false
        return nil
    end
    if profile then
        SetAudioSubmixEffectRadioFx(submix, 0)
        SetAudioSubmixEffectParamInt(submix, 0, joaat("default"), 1)
        SetAudioSubmixEffectParamFloat(submix, 0, joaat("freq_low"), profile.low + 0.0)
        SetAudioSubmixEffectParamFloat(submix, 0, joaat("freq_hi"), profile.high + 0.0)
        SetAudioSubmixEffectParamFloat(submix, 0, joaat("fudge"), 0.0)
        SetAudioSubmixEffectParamFloat(submix, 0, joaat("rm_mod_freq"), profile.modulation + 0.0)
        SetAudioSubmixEffectParamFloat(submix, 0, joaat("rm_mix"), profile.blend + 0.0)
    end
    AddAudioSubmixOutput(submix, 1)
    local gain = profile and profile.gain or 1.0
    local left = side == "right" and 0.0 or gain + 0.0
    local right = side == "left" and 0.0 or gain + 0.0
    SetAudioSubmixOutputVolumes(submix, 0, left, right, left, right, 0.0, 0.0)
    submixes[key] = submix
    return submix
end

local function player_effect(bag, route)
    local effects = bag["sky_voice:effects"]
    local name = type(effects) == "table" and effects[route]
    if name == "clean" or (type(name) == "string" and profiles[name]) then return name end
end

local function for_channel(src, route, side, compatibility)
    local selected = player_effect(Player(src).state, route)
    if selected then
        local submix = get_submix(selected, side)
        if submix then return submix end
        if side == "center" then return -1 end
    elseif compatibility ~= nil then
        if side == "center" then return compatibility end
    else
        local submix = get_submix(defaults[route], side)
        if submix then return submix end
    end
    return get_submix("clean", side)
end

local function room_of(ped)
    local interior = GetInteriorFromEntity(ped)
    return interior, interior ~= 0 and GetRoomKeyFromEntity(ped) or 0
end

local function for_nearby(ped, players, channel_gains, assignments)
    local interior, room
    if room_effect then interior, room = room_of(ped) end
    for src, other in pairs(players) do
        if channel_gains[src] == nil then
            local other_interior, other_room
            if room_effect then other_interior, other_room = room_of(other) end
            if room_effect and (interior ~= other_interior or room ~= other_room) then
                assignments[src] = get_submix(room_effect, "center")
            else
                local bag = Player(src).state
                local route = bag["sky_voice:megaphone"] == true and "Megaphone" or "Proximity"
                local selected = player_effect(bag, route)
                local profile = route == "Megaphone" and bag["sky_voice:megaphoneEffect"]
                local external = LegacyVoice.custom_effects[bag.submix]
                if selected then
                    assignments[src] = get_submix(selected, "center")
                elseif profile == "clean" or (type(profile) == "string" and profiles[profile]) then
                    assignments[src] = get_submix(profile, "center")
                elseif external ~= nil then
                    assignments[src] = external
                else
                    assignments[src] = get_submix(defaults[route], "center")
                end
            end
        end
    end
end

LegacyVoice.AudioEffects = { GetSubmix = get_submix, Channel = for_channel, Nearby = for_nearby }
