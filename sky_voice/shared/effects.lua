local config = Config.VoiceEffects or {}
local profiles = config.Profiles or {}
local legacy_defaults = config.Legacy or {}
local legacy_routes = { "Proximity", "Megaphone", "Radio", "Call" }
local teamspeak_ids = { clean = 0, radio = 1, speaker = 2, telephone = 3, pa = 4, muffled = 5 }

local function number(value, default, minimum, maximum, field)
    if value == nil then return default end
    assert(type(value) == "number" and value >= minimum and value <= maximum, field .. " is out of range.")
    return value
end

VoiceEffects = {
    legacy = {},
    legacy_defaults = legacy_defaults,
    teamspeak_ids = teamspeak_ids,
    teamspeak_profiles = {}
}

local names = {}
for name, profile in pairs(profiles) do
    assert(type(name) == "string" and name:match("^[%w_]+$") and #name <= 32
        and name ~= "clean" and name ~= "default" and type(profile) == "table",
        "Invalid Config.VoiceEffects.Profiles entry.")
    names[#names + 1] = name
end
table.sort(names)

local custom_count = 0
for _, name in ipairs(names) do
    local profile = profiles[name]
    local key = "Config.VoiceEffects.Profiles." .. name
    local legacy = profile.Legacy
    if legacy then
        assert(type(legacy) == "table", key .. ".Legacy must be a table.")
        local low = number(legacy.LowHz, 0.0, 0, 12000, key .. ".LowHz")
        local high = number(legacy.HighHz, 8000.0, 1, 24000, key .. ".HighHz")
        local modulation = number(legacy.ModulationHz, 0.0, 0, 2000, key .. ".ModulationHz")
        local blend = number(legacy.ModulationMix, 0.0, 0, 1, key .. ".ModulationMix")
        assert(low < high, key .. ".HighHz must be greater than LowHz.")
        VoiceEffects.legacy[name] = {
            low = low,
            high = high,
            modulation = modulation,
            blend = modulation > 0 and blend or 0.0,
            gain = number(legacy.Gain, 1.0, 0, 1, key .. ".Gain")
        }
    end

    local teamspeak = profile.TeamSpeak
    if teamspeak then
        assert(type(teamspeak) == "table" and teamspeak_ids[name] == nil,
            key .. ".TeamSpeak must be a table with a new effect name.")
        custom_count = custom_count + 1
        assert(custom_count <= 16, "Sky Voice supports up to 16 custom TeamSpeak effects.")
        teamspeak_ids[name] = 5 + custom_count
        VoiceEffects.teamspeak_profiles[custom_count] = {
            number(teamspeak.Input, 1.0, 0, 4, key .. ".Input"),
            number(teamspeak.LowCut, 0.0, 0, 1, key .. ".LowCut"),
            number(teamspeak.Smoothing, 1.0, 0.001, 1, key .. ".Smoothing"),
            number(teamspeak.Limiter, 1.0, 0.001, 1, key .. ".Limiter"),
            number(teamspeak.ModulationHz, 0.0, 0, 2000, key .. ".ModulationHz"),
            number(teamspeak.ModulationMix, 0.0, 0, 1, key .. ".ModulationMix")
        }
    end
end

for name, profile in pairs(Config.Megaphone.Profiles) do
    local effect = profile.effect
    assert(effect == nil or (type(effect) == "string" and (teamspeak_ids[effect] ~= nil or VoiceEffects.legacy[effect])),
        ("Unknown audio effect for Config.Megaphone.Profiles.%s."):format(name))
end

for _, route in ipairs(legacy_routes) do
    local name = legacy_defaults[route]
    assert(name == nil or name == "clean" or VoiceEffects.legacy[name],
        "Unknown Legacy voice effect for " .. route .. ".")
end
