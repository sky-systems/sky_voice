local config = Config.Megaphone
local custom_limit = VoiceRanges.max_custom_distance
local stations = VoiceStations
local resource = GetCurrentResourceName()
local active = {}
local occupied = {}
local checking = false

local function release_station(megaphone)
    if megaphone and megaphone.slot then occupied[megaphone.slot] = nil end
end

local function apply(player, megaphone, bucket)
    local src = player.source
    local previous = player.megaphone
    player.megaphone = megaphone

    local ok, failure = VoiceServer.ApplyProximity(player, nil, bucket)
    if not ok then
        if megaphone then
            player.megaphone = previous
            return false, failure
        end

        -- Stop an old amplified range even if it cannot be reset in place.
        EnhancedVoice.LeaveProximity(src)
        if VoiceServer.ConnectedPlayer(src) then
            ok, failure = VoiceServer.ApplyProximity(player, nil, bucket)
            if not ok then
                print(("[sky_voice] Could not restore proximity for player %d (%s)."):format(src, failure))
            end
        end
    end

    release_station(previous)
    if megaphone and megaphone.slot then occupied[megaphone.slot] = player end
    active[src] = megaphone and player or nil
    VoiceServer.Publish(player)
    return ok, failure
end

local function at_station(src, station)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end
    local position = GetEntityCoords(ped)
    return position and #(position - station.position) <= station.radius
end

local function watch_stations()
    if checking or not next(occupied) then return end
    checking = true
    CreateThread(function()
        while next(occupied) do
            Wait(500)
            for _, player in pairs(occupied) do
                local src = player.source
                local megaphone = player.megaphone
                if VoiceServer.players[src] ~= player then
                    release_station(megaphone)
                    if active[src] == player then active[src] = nil end
                else
                    local bucket = GetPlayerRoutingBucket(src)
                    if bucket ~= megaphone.bucket or not at_station(src, stations[megaphone.station]) then
                        apply(player, nil, bucket)
                    end
                end
            end
        end
        checking = false
    end)
end

function VoiceServer.ReleaseMegaphoneOnBucketChange(player, bucket)
    local megaphone = player.megaphone
    if megaphone and megaphone.station and megaphone.bucket ~= bucket then
        apply(player, nil, bucket)
        return true
    end
    return false
end

local function set_megaphone(value, selection, station_name, owner)
    local src = VoiceServer.ConnectedPlayer(value)
    if not src or not owner then return false, "invalid_setting" end
    if selection == false then selection = nil end
    if not config.Enabled and (selection ~= nil or station_name) then return false, "megaphone_disabled" end

    local player = VoiceServer.players[src]
    local current = player and player.megaphone
    if current and current.owner ~= owner then return false, "megaphone_busy" end

    local bucket, slot
    if station_name then
        local station = stations[station_name]
        if not station then return false, "megaphone_station" end

        bucket = GetPlayerRoutingBucket(src)
        if (station.bucket ~= nil and station.bucket ~= bucket) or not at_station(src, station) then
            return false, "megaphone_station_range"
        end
        slot = ("%s:%d"):format(station_name, bucket)
        if occupied[slot] and occupied[slot] ~= player then return false, "megaphone_station_busy" end
        selection = station.profile
    end

    local name, distance
    if type(selection) == "number" then
        if not (selection >= 0.5 and selection <= custom_limit) then return false, "megaphone_range" end
        distance = selection + 0.0
    elseif selection ~= nil or station_name then
        local profile = type(selection) == "string" and config.Profiles[selection]
        if not profile then return false, "megaphone_profile" end
        name, distance = selection, profile.distance + 0.0
    end
    if (current and current.name) == name and (current and current.distance) == distance
        and (current and current.slot) == slot then
        return true
    end

    if not player then
        local failure
        player, failure = VoiceServer.GetOrJoin(src)
        if not player then return false, failure end
    end

    local megaphone = distance and {
        name = name,
        distance = distance,
        owner = owner,
        station = station_name,
        slot = slot,
        bucket = bucket
    }
    local ok, failure = apply(player, megaphone, bucket)
    if ok and slot then watch_stations() end
    return ok, failure
end

exports("setPlayerMegaphone", function(value, selection)
    return set_megaphone(value, selection, nil, GetInvokingResource())
end)

exports("setPlayerMegaphoneState", function(value, enabled, selection)
    local owner = GetInvokingResource()
    if enabled == false then return set_megaphone(value, nil, nil, owner) end
    if enabled ~= true or (type(selection) ~= "number" and type(selection) ~= "string") then
        return false, "invalid_setting"
    end
    return set_megaphone(value, selection, nil, owner)
end)

exports("setPlayerMegaphoneStation", function(value, station)
    if type(station) ~= "string" then return false, "megaphone_station" end
    return set_megaphone(value, nil, station, GetInvokingResource())
end)

RegisterNetEvent("sky_voice:stationRequest", function(name, enabled, request_id)
    local src = tonumber(source)
    local player = VoiceServer.players[src]
    request_id = math.tointeger(request_id)
    if not player or type(name) ~= "string" or type(enabled) ~= "boolean" or not request_id then return end
    local now = GetGameTimer()
    if player.last_station_request and now - player.last_station_request < 350 then return end
    player.last_station_request = now

    local station = stations[name]
    if not station or not station.interact then
        TriggerClientEvent("sky_voice:stationResult", src, request_id, false, "megaphone_station")
        return
    end

    local ok, failure = true
    if enabled then
        ok, failure = set_megaphone(src, nil, name, resource)
    else
        local current = player.megaphone
        if current and current.owner == resource and current.station == name then
            ok, failure = set_megaphone(src, nil, nil, resource)
        end
    end
    TriggerClientEvent("sky_voice:stationResult", src, request_id, ok, failure, enabled)
end)

exports("getMegaphoneStations", function()
    local result = {}
    for name, station in pairs(stations) do
        result[name] = {
            position = station.position,
            radius = station.radius,
            bucket = station.bucket,
            profile = station.profile,
            interact = station.interact
        }
    end
    return result
end)

AddEventHandler("playerDropped", function()
    local src = tonumber(source)
    local player = active[src]
    if not player then return end
    release_station(player.megaphone)
    active[src] = nil
end)

AddEventHandler("onResourceStop", function(name)
    if name == resource then return end
    for _, player in pairs(active) do
        if player.megaphone.owner == name then apply(player, nil) end
    end
end)
