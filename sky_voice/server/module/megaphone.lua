local config = Config.Megaphone
local custom_limit = VoiceRanges.max_custom_distance
local stations = VoiceStations
local resource = GetCurrentResourceName()
local active = {}
local watched = {}
local occupied = {}
local occupied_groups = {}
local temporary_stations = {}
local next_station_id = 0
local checking = false

local function release_station(megaphone)
    if not megaphone then return end
    if megaphone.slot then occupied[megaphone.slot] = nil end
    if megaphone.speaker_slot then occupied_groups[megaphone.speaker_slot] = nil end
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
    if megaphone and megaphone.speaker_slot then occupied_groups[megaphone.speaker_slot] = player end
    active[src] = megaphone and player or nil
    watched[src] = megaphone and (megaphone.slot or megaphone.use) and player or nil
    VoiceServer.Publish(player)
    return ok, failure
end

local function player_position(src)
    local ped = GetPlayerPed(src)
    if ped and ped ~= 0 then return GetEntityCoords(ped) end
end

local function at_station(src, station)
    local position = player_position(src)
    return position and #(position - station.position) <= station.radius
end

local function can_continue(player, megaphone)
    local use = megaphone.use
    if use then
        return not player.muted and (not VoiceServer.teamspeak or player.teamspeak_id) and use.check(player, use.reference)
    end
    local station = stations[megaphone.station]
    return station and (not megaphone.speaker_group or not player.muted) and at_station(player.source, station)
end

local function watch_megaphones()
    if checking then return end
    checking = true
    CreateThread(function()
        local batch = {}
        while next(watched) do
            Wait(500)
            -- Inventory providers can yield during access checks.
            for _, player in pairs(watched) do batch[#batch + 1] = player end
            for index = 1, #batch do
                local player = batch[index]
                batch[index] = nil
                local src = player.source
                if watched[src] == player then
                    local megaphone = player.megaphone
                    if VoiceServer.players[src] ~= player then
                        release_station(megaphone)
                        active[src], watched[src] = nil, nil
                    elseif GetPlayerRoutingBucket(src) ~= megaphone.bucket or not can_continue(player, megaphone) then
                        if VoiceServer.players[src] == player and player.megaphone == megaphone then
                            apply(player, nil, GetPlayerRoutingBucket(src))
                        end
                    end
                end
            end
        end
        checking = false
    end)
end

function VoiceServer.ReleaseStationOnDisconnect(player)
    if not player.megaphone or not player.megaphone.station then return false end
    apply(player, nil)
    return true
end

function VoiceServer.ReleaseMegaphoneOnBucketChange(player, bucket)
    local megaphone = player.megaphone
    if megaphone and (megaphone.station or megaphone.use) and megaphone.bucket ~= bucket then
        apply(player, nil, bucket)
        return true
    end
    return false
end

local function set_megaphone(value, selection, station_name, owner, use)
    local src = VoiceServer.ConnectedPlayer(value)
    if not src or not owner then return false, "invalid_setting" end
    if selection == false then selection = nil end
    if not config.Enabled and (selection ~= nil or station_name) then return false, "megaphone_disabled" end

    local player = VoiceServer.players[src]
    local current = player and player.megaphone
    if current and (current.owner ~= owner or (current.use and (not use or current.use.kind ~= use.kind))) then
        return false, "megaphone_busy"
    end

    local bucket, slot, speaker_group, speaker_slot
    if station_name or use then bucket = GetPlayerRoutingBucket(src) end
    if station_name then
        local station = stations[station_name]
        if not station then return false, "megaphone_station" end
        if VoiceServer.teamspeak and (not player or not player.teamspeak_id) then return false, "not_ready" end

        if (station.bucket ~= nil and station.bucket ~= bucket) or not at_station(src, station) then
            return false, "megaphone_station_range"
        end
        slot = ("%s:%d"):format(station_name, bucket)
        if occupied[slot] and occupied[slot] ~= player then return false, "megaphone_station_busy" end
        if VoiceServer.teamspeak and station.speaker_group then
            if player and player.muted then return false, "muted" end
            speaker_group = station.speaker_group
            speaker_slot = ("%s:%d"):format(speaker_group, bucket)
            if occupied_groups[speaker_slot] and occupied_groups[speaker_slot] ~= player then
                return false, "megaphone_station_busy"
            end
        end
        selection = station.profile
    end

    local name, distance, effect
    if type(selection) == "number" then
        if not (selection >= 0.5 and selection <= custom_limit) then return false, "megaphone_range" end
        distance = selection + 0.0
    elseif selection ~= nil or station_name then
        local profile = type(selection) == "string" and config.Profiles[selection]
        if not profile then return false, "megaphone_profile" end
        name, distance, effect = selection, profile.distance + 0.0, profile.effect
    end
    if (current and current.name) == name and (current and current.distance) == distance
        and (current and current.slot) == slot
        and (current and current.use and current.use.reference) == (use and use.reference) then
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
        effect = effect,
        owner = owner,
        station = station_name,
        slot = slot,
        speaker_group = speaker_group,
        speaker_slot = speaker_slot,
        bucket = bucket,
        use = use
    }
    local ok, failure = apply(player, megaphone, bucket)
    if ok and (slot or use) then watch_megaphones() end
    return ok, failure
end

function VoiceServer.SetPortableMegaphone(player, kind, profile, check, reference)
    if VoiceServer.players[player.source] ~= player then return false, "not_ready" end
    local current = player.megaphone
    if not profile then
        if current and current.use and current.use.kind == kind then return apply(player, nil) end
        return true
    end
    if current and (kind ~= "item" or not current.use or current.use.kind ~= kind) then
        return false, "megaphone_busy"
    end
    if player.muted then return false, "muted" end
    if VoiceServer.teamspeak and not player.teamspeak_id then return false, "not_ready" end
    return set_megaphone(player.source, profile, nil, resource, { kind = kind, check = check, reference = reference })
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
            speaker_group = station.speaker_group,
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
    active[src], watched[src] = nil, nil
end)

AddEventHandler("onResourceStop", function(name)
    if name == resource then return end
    for _, player in pairs(active) do
        if player.megaphone.owner == name then apply(player, nil) end
    end
end)

if config.Enabled and (config.Target == "none" or config.Target == "ox_target") then
    local command = Config.Commands.Microphone or "voice_microphone"
    local radius = config.TemporaryStationRadius or 2.0
    assert(type(radius) == "number" and radius > 0 and radius < math.huge,
        "Invalid Config.Megaphone.TemporaryStationRadius.")

    local function change_temporary_station(src, action, profile)
        if action ~= "place" and action ~= "remove" then return "usage" end
        if action == "place" and not config.Profiles[profile] then return "megaphone_profile" end
        local position = player_position(src)
        if not position then return "position_unavailable" end

        local bucket = GetPlayerRoutingBucket(src)
        local nearest, best_distance
        for id, station in pairs(temporary_stations) do
            if station.bucket == bucket then
                local distance = #(position - station.position)
                if distance <= station.radius and (not best_distance or distance < best_distance) then
                    nearest, best_distance = id, distance
                end
            end
        end

        if action == "remove" then
            if not nearest then return "none_nearby" end
            local player = occupied[("%s:%d"):format(nearest, bucket)]
            if player then apply(player, nil, GetPlayerRoutingBucket(player.source)) end
            temporary_stations[nearest], stations[nearest] = nil, nil
            return "removed"
        end

        if nearest then return "already_here" end
        local id
        repeat
            next_station_id = next_station_id + 1
            id = ("temporary_%d"):format(next_station_id)
        until not stations[id]
        local station = { position = position, radius = radius, bucket = bucket, profile = profile, interact = true }
        temporary_stations[id], stations[id] = station, station
        return "placed"
    end

    RegisterCommand(command, function(src, args)
        if src == 0 then
            print("[sky_voice] Use the microphone command in game to select a location.")
            return
        end
        if not IsPlayerAceAllowed(src, "sky_voice.admin") then
            TriggerClientEvent("sky_voice:stationAdminResult", src, "admin_denied")
            return
        end
        local result = change_temporary_station(src, args[1], args[2] or "microphone")
        if result == "placed" or result == "removed" then
            TriggerClientEvent("sky_voice:temporaryStations", -1, temporary_stations)
        end
        TriggerClientEvent("sky_voice:stationAdminResult", src, result, command)
    end, false)

    AddEventHandler("sky_voice:ready", function()
        if not next(temporary_stations) then return end
        local src = VoiceServer.ConnectedPlayer(source)
        if src then TriggerClientEvent("sky_voice:temporaryStations", src, temporary_stations) end
    end)
end
