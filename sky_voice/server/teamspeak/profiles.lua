local config = Config.TeamSpeak
local filter_ids = VoiceEffects.teamspeak_ids
local defaults = {
    Proximity = "clean",
    Megaphone = "clean",
    Radio = "radio",
    RadioSpeaker = "radio",
    Call = "clean",
    CallSpeaker = "speaker",
    Announcement = "pa"
}

local function finite(value)
    return type(value) == "number" and math.abs(value) < math.huge
end

local function read_position(value, key)
    local kind = type(value)
    assert((kind == "table" or kind == "vector3") and finite(value.x) and finite(value.y) and finite(value.z),
        key .. " must contain finite x, y and z coordinates.")
    return vector3(value.x, value.y, value.z)
end

local function read_distance(value, key)
    assert(finite(value) and value > 0, key .. " must be a positive distance in metres.")
    return value
end

local function read_filter(value, default, key)
    if value == nil then return default end
    local id = filter_ids[value]
    assert(id, key .. " must name a built-in or configured TeamSpeak effect.")
    return id
end

local profiles = {
    presets = filter_ids,
    filters = {},
    radio = {},
    radio_ranges = {},
    coverage_revision = 0,
    towers = {},
    speaker_groups = {}
}

local filters = config.Filters or {}
assert(type(filters) == "table", "Config.TeamSpeak.Filters must be a table.")
for name, default in pairs(defaults) do
    profiles.filters[name] = read_filter(filters[name], filter_ids[default], "Config.TeamSpeak.Filters." .. name)
end

local acoustics = config.Acoustics or {}
assert(type(acoustics) == "table", "Config.TeamSpeak.Acoustics must be a table.")
profiles.acoustics = {}
local acoustic_defaults = { Rooms = 0.18, Floors = 0.0, Vehicles = 0.7 }
for name, default_volume in pairs(acoustic_defaults) do
    local rule = acoustics[name] or {}
    local key = "Config.TeamSpeak.Acoustics." .. name
    assert(type(rule) == "table" and (rule.Enabled == nil or type(rule.Enabled) == "boolean"), key .. " must be a rule.")
    if rule.Enabled then
        local volume = rule.Volume == nil and default_volume or rule.Volume
        assert(finite(volume) and volume >= 0 and volume <= 1, key .. ".Volume must be between 0 and 1.")
        profiles.acoustics[name] = { filter = read_filter(rule.Filter, filter_ids.muffled, key .. ".Filter"), volume = volume }
        if name == "Floors" then
            profiles.acoustics[name].height = read_distance(rule.VerticalDistance or 3.0, key .. ".VerticalDistance")
        elseif name == "Vehicles" then
            assert(rule.IncludeOtherVehicles == nil or type(rule.IncludeOtherVehicles) == "boolean",
                key .. ".IncludeOtherVehicles must be a boolean.")
            profiles.acoustics[name].different = rule.IncludeOtherVehicles == true
        end
    end
end

local towers = config.RadioTowers or {}
local networks = {}
assert(type(towers) == "table", "Config.TeamSpeak.RadioTowers must be a table.")

local function add_tower(name, tower)
    local key = "Config.TeamSpeak.RadioTowers." .. tostring(name)
    assert(type(name) == "string" and name ~= "" and type(tower) == "table", key .. " must be a named tower.")
    assert(type(tower.Network) == "string" and tower.Network ~= "", key .. ".Network must be a name.")
    assert(tower.Bucket == nil or (type(tower.Bucket) == "number" and math.tointeger(tower.Bucket) and tower.Bucket >= 0),
        key .. ".Bucket must be a non-negative integer.")
    assert(tower.Enabled == nil or type(tower.Enabled) == "boolean", key .. ".Enabled must be a boolean.")
    local entry = {
        position = read_position(tower.Position, key .. ".Position"),
        distance = read_distance(tower.Distance, key .. ".Distance"),
        bucket = tower.Bucket,
        enabled = tower.Enabled ~= false
    }
    entry.distance_squared = entry.distance * entry.distance
    profiles.towers[name] = entry
    local network = networks[tower.Network]
    if not network then
        network = {}
        networks[tower.Network] = network
    end
    network[#network + 1] = entry
end

for name, tower in pairs(towers) do
    add_tower(name, tower)
end

local vanilla_towers = config.VanillaRadioTowers or {}
local vanilla_key = "Config.TeamSpeak.VanillaRadioTowers"
assert(type(vanilla_towers) == "table"
    and (vanilla_towers.Enabled == nil or type(vanilla_towers.Enabled) == "boolean"), vanilla_key .. " must be a table with boolean Enabled.")
if vanilla_towers.Enabled then
    assert(type(vanilla_towers.Network) == "string" and vanilla_towers.Network ~= "", vanilla_key .. ".Network must be a name.")
    local distance = read_distance(vanilla_towers.Distance, vanilla_key .. ".Distance")
    LoadVoiceModule("config/radio_towers.lua")
    for name, position in pairs(config.VanillaTowerPositions) do
        if not profiles.towers[name] then
            add_tower(name, { Network = vanilla_towers.Network, Position = position, Distance = distance })
        end
    end
end

local coverage = config.RadioCoverage or {}
assert(type(coverage) == "table", "Config.TeamSpeak.RadioCoverage must be a table.")

local function read_radio_rule(rule, base, key)
    assert(type(rule) == "table", key .. " must be a coverage rule.")
    local mode = rule.Mode or (base and base.mode) or "global"
    assert(mode == "global" or mode == "direct" or mode == "tower", key .. ".Mode must be global, direct or tower.")
    assert(rule.Fade == nil or type(rule.Fade) == "boolean", key .. ".Fade must be a boolean.")
    local inherited = base and base.mode == mode and base or nil
    local distance, network
    if mode == "direct" then
        distance = rule.Distance
        if distance == nil and inherited then distance = inherited.distance end
        distance = read_distance(distance, key .. ".Distance")
    elseif mode == "tower" then
        if rule.Network == nil then
            network = inherited and inherited.network
        else
            network = networks[rule.Network]
        end
        assert(network, key .. ".Network must match a configured radio tower network.")
    end
    local fade = rule.Fade
    if fade == nil then fade = not inherited or inherited.fade end
    return {
        mode = mode,
        distance = distance,
        network = network,
        fade = mode ~= "global" and fade,
        filter = read_filter(rule.Filter, base and base.filter or profiles.filters.Radio, key .. ".Filter")
    }
end

profiles.default_radio = read_radio_rule(coverage.Default or {}, nil, "Config.TeamSpeak.RadioCoverage.Default")
local ranges = coverage.Ranges or {}
assert(type(ranges) == "table", "Config.TeamSpeak.RadioCoverage.Ranges must be an ordered list.")
for index, range in ipairs(ranges) do
    local key = ("Config.TeamSpeak.RadioCoverage.Ranges[%d]"):format(index)
    assert(type(range) == "table" and VoiceServer.IsRadioFrequency(range.From) and VoiceServer.IsRadioFrequency(range.To)
        and range.From <= range.To,
        key .. " must contain inclusive From and To frequencies in ascending order.")
    profiles.radio_ranges[index] = {
        first = range.From,
        last = range.To,
        rule = read_radio_rule(range, profiles.default_radio, key)
    }
end

local function range_rule(channel)
    for _, range in ipairs(profiles.radio_ranges) do
        if channel >= range.first and channel <= range.last then return range.rule end
    end
    return profiles.default_radio
end

local channels = coverage.Channels or {}
assert(type(channels) == "table", "Config.TeamSpeak.RadioCoverage.Channels must be a table.")
for channel, rule in pairs(channels) do
    local key = "Config.TeamSpeak.RadioCoverage.Channels[" .. tostring(channel) .. "]"
    assert(VoiceServer.IsRadioFrequency(channel), key .. " must be indexed by a valid frequency.")
    profiles.radio[channel] = read_radio_rule(rule, range_rule(channel), key)
end

local compatible_towers
local compatible_rules = {}

function VoiceServer.SetCompatibleRadioTowers(values, require_distance)
    if values == nil then
        compatible_towers, compatible_rules = nil, {}
        profiles.coverage_revision = profiles.coverage_revision + 1
        VoiceServer.InvalidateRadioCoverage()
        return true
    end
    if type(values) ~= "table" then return false, "invalid_setting" end

    local entries = {}
    local default_distance = vanilla_towers.Distance or 1600.0
    for index, tower in ipairs(values) do
        if type(tower) ~= "table" or not finite(tower[1]) or not finite(tower[2]) or not finite(tower[3]) then
            return false, "invalid_setting"
        end
        local distance = tower[4]
        if distance == nil and not require_distance then distance = default_distance end
        if not finite(distance) or distance <= 0 then return false, "invalid_setting" end
        entries[index] = {
            position = vector3(tower[1], tower[2], tower[3]),
            distance = distance,
            distance_squared = distance * distance,
            enabled = true
        }
    end
    compatible_towers, compatible_rules = entries, {}
    profiles.coverage_revision = profiles.coverage_revision + 1
    VoiceServer.InvalidateRadioCoverage()
    return true
end

function VoiceServer.GetCompatibleRadioTowers()
    local positions = {}
    if compatible_towers then
        for index, tower in ipairs(compatible_towers) do
            local position = tower.position
            positions[index] = { position.x, position.y, position.z }
        end
    else
        local names = {}
        for name in pairs(profiles.towers) do names[#names + 1] = name end
        table.sort(names)
        for _, name in ipairs(names) do
            local tower = profiles.towers[name]
            if tower.enabled then
                local position = tower.position
                positions[#positions + 1] = { position.x, position.y, position.z }
            end
        end
    end
    return positions
end

function profiles.AdminTowers()
    return compatible_towers or profiles.towers
end

function profiles.RadioRule(channel)
    local rule = profiles.radio[channel] or range_rule(channel)
    if not compatible_towers or rule.mode ~= "tower" then return rule end
    local compatible = compatible_rules[rule]
    if not compatible then
        compatible = { mode = rule.mode, network = compatible_towers, fade = rule.fade, filter = rule.filter }
        compatible_rules[rule] = compatible
    end
    return compatible
end

local groups = (Config.Megaphone.Enabled and Config.Megaphone.SpeakerGroups) or {}
assert(type(groups) == "table", "Config.Megaphone.SpeakerGroups must be a table.")
for name, group in pairs(groups) do
    local key = "Config.Megaphone.SpeakerGroups." .. tostring(name)
    assert(type(name) == "string" and name ~= "" and type(group) == "table"
        and type(group.speakers) == "table" and #group.speakers > 0, key .. " must contain a list of speakers.")
    local speakers = {}
    for index, speaker in ipairs(group.speakers) do
        local path = ("%s.speakers[%d]"):format(key, index)
        assert(type(speaker) == "table", path .. " must be a speaker.")
        local volume = speaker.volume == nil and 1.0 or speaker.volume
        assert(finite(volume) and volume >= 0 and volume <= 1, path .. ".volume must be between 0 and 1.")
        speakers[index] = {
            position = read_position(speaker.position, path .. ".position"),
            distance = read_distance(speaker.distance, path .. ".distance"),
            volume = volume
        }
    end
    profiles.speaker_groups[name] = {
        filter = read_filter(group.filter, profiles.filters.Announcement, key .. ".filter"),
        speakers = speakers
    }
end

VoiceTeamSpeakProfiles = profiles
