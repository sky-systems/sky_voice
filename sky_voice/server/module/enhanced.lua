EnhancedVoice = { can_deafen = type(SetPlayerDeafInVoiceChannel) == "function" }

local resource = GetCurrentResourceName()
local channels = {}
local proximity_rooms = {}
local proximity_by_player = {}
local separate_rooms = Config.InteriorVoice and Config.InteriorVoice.Enhanced == true
local proximity_channel_distance = math.max(Config.max_proximity_distance, VoiceRanges.max_megaphone_distance)

function EnhancedVoice.Create(mode, distance)
    local channel = CreateVoiceChannel(mode, distance + 0.0)
    if type(channel) ~= "number" or channel < 0 or channel >= 65535 then
        return nil
    end
    channels[channel] = true
    return channel
end

function EnhancedVoice.Delete(channel)
    DeleteVoiceChannel(channel)
    channels[channel] = nil
end

function EnhancedVoice.LeaveProximity(player_src)
    local room = proximity_by_player[player_src]
    if not room then return end

    RemovePlayerFromVoiceChannel(room.channel, player_src)
    proximity_by_player[player_src] = nil
    room.count = room.count - 1
    if room.count == 0 then
        EnhancedVoice.Delete(room.channel)
        proximity_rooms[room.key] = nil
    end
end

local applied_ranges = {}

function EnhancedVoice.SetRange(player_src, distance)
    if applied_ranges[player_src] == distance then return true end
    local result = SetPlayerVoiceProximityRange(player_src, distance + 0.0)
    if result ~= 1 and result ~= true then return false end
    applied_ranges[player_src] = distance
    return true
end

local function apply_proximity(player, bucket, distance)
    local player_src, area = player.source, player.proximity_room
    local muted, deafened = player.muted, player.deafened
    if separate_rooms and not area then
        EnhancedVoice.LeaveProximity(player_src)
        return true
    end

    local key = separate_rooms and ("%d/%s"):format(bucket, area) or bucket
    local current = proximity_by_player[player_src]
    if current and current.key == key then
        if EnhancedVoice.SetRange(player_src, distance) then return true end
        return false, "not_ready"
    end

    -- A failed admission must not keep routing proximity through the previous room.
    EnhancedVoice.LeaveProximity(player_src)

    local room = proximity_rooms[key]
    if not room then
        local channel = EnhancedVoice.Create(1, proximity_channel_distance)
        if channel == nil then return false, "capacity" end
        room = { channel = channel, key = key, count = 0 }
        proximity_rooms[key] = room
    end

    local result = AddPlayerToVoiceChannel(room.channel, player_src)
    if result ~= false and result ~= 0 then
        if muted then SetPlayerMutedInVoiceChannel(room.channel, player_src, true) end
        if deafened then SetPlayerDeafInVoiceChannel(room.channel, player_src, true) end
        if not EnhancedVoice.SetRange(player_src, distance) then
            RemovePlayerFromVoiceChannel(room.channel, player_src)
            result = false
        end
    end
    if result == false or result == 0 then
        if room.count == 0 then
            EnhancedVoice.Delete(room.channel)
            proximity_rooms[key] = nil
        end
        return false, "not_ready"
    end

    room.count = room.count + 1
    proximity_by_player[player_src] = room
    return true
end

function EnhancedVoice.SetProximity(player, bucket, distance)
    local ok, failure = apply_proximity(player, bucket, distance)
    player.proximity_ready = proximity_by_player[player.source] ~= nil
    if player.proximity_ready then
        player.proximity_retry = nil
    elseif not separate_rooms and not player.proximity_retry and VoiceServer.players[player.source] == player then
        -- With room separation disabled there is no client room report to retry admission.
        local retry = {}
        player.proximity_retry = retry
        local delay = 500
        local function rejoin()
            local src = player.source
            if VoiceServer.players[src] ~= player or player.proximity_retry ~= retry then return end
            if GetPlayerRoutingBucket(src) == player.bucket and VoiceServer.ApplyProximity(player) then
                VoiceServer.Publish(player)
                return
            end
            delay = math.min(delay * 2, 8000)
            SetTimeout(delay, rejoin)
        end
        SetTimeout(delay, rejoin)
    end
    return ok, failure
end

if separate_rooms then
    RegisterNetEvent("sky_voice:proximityRoom", function(request, net_id, reported, generation)
        local src = tonumber(source)
        local player = VoiceServer.players[src]
        if not player or generation ~= player.proximity_generation
            or type(request) ~= "number" or not math.tointeger(request) or request < 1
            or request > 2147483647 or type(net_id) ~= "number" or not math.tointeger(net_id)
            or net_id < 1 or net_id > 65535 then return end

        local now = GetGameTimer()
        if player.last_proximity_room_report and now - player.last_proximity_room_report < 150 then return end
        player.last_proximity_room_report = now

        local ped = GetPlayerPed(src)
        if not ped or ped == 0 or NetworkGetNetworkIdFromEntity(ped) ~= net_id then return end
        if GetPlayerRoutingBucket(src) ~= player.bucket then return end

        -- GTA room metadata exists on the client. A report only changes its sender's proximity channel.
        local area = "outdoors"
        if reported ~= false then
            if type(reported) ~= "table" then return end
            for index = 1, 4 do
                local value = reported[index]
                if type(value) ~= "number" or not math.tointeger(value) then return end
                if index == 4 then
                    if value < -2147483648 or value > 4294967295 then return end
                elseif value < -400000 or value > 400000 then
                    return
                end
            end
            area = ("%d:%d:%d:%u"):format(reported[1], reported[2], reported[3], reported[4] & 0xFFFFFFFF)
        end

        local previous_net_id = player.proximity_net_id
        if previous_net_id ~= net_id then
            player.proximity_room_request = nil
            applied_ranges[src] = nil
            EnhancedVoice.LeaveProximity(src)
        end
        local previous_request = player.proximity_room_request
        if previous_request and request < previous_request then return end
        if previous_request == request and player.proximity_room ~= area then return end

        player.proximity_net_id, player.proximity_room = net_id, area
        player.proximity_room_request = request
        if VoiceServer.ApplyProximity(player, nil, player.bucket) then
            TriggerClientEvent("sky_voice:proximityRoomApplied", src, request, generation)
        end
    end)
end

function EnhancedVoice.JoinRoom(player, room, muted)
    local src = player.source
    local result = AddPlayerToVoiceChannel(room.channel, src)
    if result == false or result == 0 then return false end
    if muted then SetPlayerMutedInVoiceChannel(room.channel, src, true) end
    if player.deafened then SetPlayerDeafInVoiceChannel(room.channel, src, true) end
    return true
end

local function apply_restrictions(room, src, muted, deaf)
    if not room then return end
    SetPlayerMutedInVoiceChannel(room.channel, src, muted)
    if deaf ~= nil then SetPlayerDeafInVoiceChannel(room.channel, src, deaf) end
end

function EnhancedVoice.SetMuted(player, deaf_changed)
    local src, muted = player.source, player.muted
    local deaf
    if deaf_changed and EnhancedVoice.can_deafen then deaf = player.deafened end
    apply_restrictions(proximity_by_player[src], src, muted, deaf)
    apply_restrictions(player.radio, src, muted or not player.transmitting, deaf)
    apply_restrictions(player.secondary_radio, src, muted or not player.secondary_transmitting, deaf)
    if player.call then
        apply_restrictions(player.call, src, muted or player.call.members[src] == false, deaf)
    end
end

AddEventHandler("playerDropped", function()
    applied_ranges[tonumber(source)] = nil
end)

AddEventHandler("onResourceStop", function(name)
    if name ~= resource then return end
    for channel in pairs(channels) do DeleteVoiceChannel(channel) end
end)
