local config = Config.Megaphone
local target = config.Target or "code"
VoiceStations = {}

if not config.Enabled then return end

assert(target == "none" or target == "ox_target" or target == "code", "Invalid Config.Megaphone.Target.")

local function finite(value)
    return type(value) == "number" and math.abs(value) < math.huge
end

for name, station in pairs(config.Stations) do
    local position = station.position
    local position_type = type(position)
    local bucket = station.bucket
    local group = station.speaker_group
    assert((position_type == "table" or position_type == "vector3")
        and finite(position.x) and finite(position.y) and finite(position.z)
        and config.Profiles[station.profile] and finite(station.radius) and station.radius > 0
        and (bucket == nil or (type(bucket) == "number" and math.tointeger(bucket) and bucket >= 0)),
        ("Invalid megaphone station %s."):format(name))
    if group ~= nil and Config.Provider == "teamspeak" then
        assert(type(group) == "string" and type(config.SpeakerGroups) == "table" and config.SpeakerGroups[group],
            ("Unknown speaker group on megaphone station %s."):format(name))
    end
    VoiceStations[name] = {
        position = vector3(position.x, position.y, position.z),
        radius = station.radius,
        bucket = bucket,
        profile = station.profile,
        speaker_group = group,
        interact = target ~= "code" and station.interact == true
    }
end
