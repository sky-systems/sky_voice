EnhancedVoice = { radio_receive_supported = type(SetPlayerDeafInVoiceChannel) == "function" }

local channels = {}
local proximity_by_bucket = {}
local proximity_by_player = {}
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
        proximity_by_bucket[room.bucket] = nil
    end
end

function EnhancedVoice.SetRange(player_src, distance)
    local result = SetPlayerVoiceProximityRange(player_src, distance + 0.0)
    return result == 1 or result == true
end

local function join_channel(channel, src)
    -- Some artifacts expose a void native. Only an explicit failure rejects the join.
    local result = AddPlayerToVoiceChannel(channel, src)
    return result ~= false and result ~= 0
end

local function apply_proximity(player, bucket, distance)
    local player_src = player.source
    local current = proximity_by_player[player_src]
    local joining = not current or current.bucket ~= bucket
    if joining then
        EnhancedVoice.LeaveProximity(player_src)

        local room = proximity_by_bucket[bucket]
        if not room then
            local channel = EnhancedVoice.Create(1, proximity_channel_distance)
            if channel == nil then return false, "capacity" end
            room = { channel = channel, bucket = bucket, count = 0 }
            proximity_by_bucket[bucket] = room
        end

        if not join_channel(room.channel, player_src) then
            if room.count == 0 then
                EnhancedVoice.Delete(room.channel)
                proximity_by_bucket[bucket] = nil
            end
            return false, "not_ready"
        end
        if player.muted then SetPlayerMutedInVoiceChannel(room.channel, player_src, true) end
        room.count = room.count + 1
        proximity_by_player[player_src] = room
    end

    if EnhancedVoice.SetRange(player_src, distance) then return true end
    if joining then EnhancedVoice.LeaveProximity(player_src) end
    return false, "not_ready"
end

function EnhancedVoice.SetProximity(player, bucket, distance)
    local ok, failure = apply_proximity(player, bucket, distance)
    local src = player.source
    player.proximity_ready = proximity_by_player[src] ~= nil
    if player.proximity_ready then
        player.proximity_retry = nil
    elseif not player.proximity_retry and VoiceServer.players[src] == player then
        -- Initial joins retry through the client. A later bucket change has no such handshake.
        local delay = 500
        local function rejoin()
            if VoiceServer.players[src] ~= player or player.proximity_retry ~= rejoin then return end
            if GetPlayerRoutingBucket(src) == player.bucket and VoiceServer.ApplyProximity(player, nil, player.bucket) then
                VoiceServer.Publish(player)
                return
            end
            delay = math.min(delay * 2, 8000)
            SetTimeout(delay, rejoin)
        end
        player.proximity_retry = rejoin
        SetTimeout(delay, rejoin)
    end
    return ok, failure
end

function EnhancedVoice.JoinRoom(player, room, slot, muted)
    local src = player.source
    local promoted = slot == "radio" and player.secondary_radio == room
    if not promoted and not join_channel(room.channel, src) then return false end
    if muted then SetPlayerMutedInVoiceChannel(room.channel, src, true) end

    local deaf = player[slot .. "_deaf"] == true
    if EnhancedVoice.radio_receive_supported and (deaf or promoted) then
        SetPlayerDeafInVoiceChannel(room.channel, src, deaf)
    end
    return true
end

function EnhancedVoice.SetRadioReceive(player, slot, enabled)
    if not EnhancedVoice.radio_receive_supported then return "unsupported_backend" end
    if (slot ~= "radio" and slot ~= "secondary_radio") or type(enabled) ~= "boolean" then
        return "invalid_setting"
    end

    local key = slot .. "_deaf"
    local deaf = not enabled
    if (player[key] == true) == deaf then return end

    local room = player[slot]
    if room then SetPlayerDeafInVoiceChannel(room.channel, player.source, deaf) end
    player[key] = deaf or nil
end

function EnhancedVoice.SetMuted(player)
    local room = proximity_by_player[player.source]
    if room then SetPlayerMutedInVoiceChannel(room.channel, player.source, player.muted) end
    if player.radio then
        SetPlayerMutedInVoiceChannel(player.radio.channel, player.source, player.muted or not player.transmitting)
    end
    if player.call then
        SetPlayerMutedInVoiceChannel(player.call.channel, player.source, player.muted or player.call.members[player.source] == false)
    end
end

function EnhancedVoice.Stop()
    for channel in pairs(channels) do
        DeleteVoiceChannel(channel)
    end
end
