local calls = {}
local client_calls = {}

function VoiceServer.SetPlayerCall(value, channel)
    local player_src = VoiceServer.ConnectedPlayer(value)
    local id = tonumber(channel)
    local owner = GetInvokingResource()
    if not owner or not player_src or not id or not (id >= 0 and id <= 2147483647) then return false, "invalid_setting" end
    local player, failure = VoiceServer.GetOrJoin(player_src)
    if not player then return false, failure end

    local rooms = calls[owner]
    if player.call and player.call.registry ~= rooms then return false, "call_busy" end
    if not rooms then
        rooms = {}
        calls[owner] = rooms
    end

    local moved
    moved, failure = VoiceChannels.Move(player, "call", rooms, id)
    if moved then
        VoiceServer.Publish(player)
        VoiceChannels.SendRoster(player, "call")
    end
    return moved, failure
end

function VoiceServer.RequestCall(player, value)
    local id = tonumber(value)
    if not id or not (id >= 0 and id <= 2147483647) then return "invalid_setting" end
    if player.call and player.call.id == id then return end
    if id ~= 0 and (not Config.allow_client_calls or (player.call and player.call.registry ~= client_calls)) then
        return "call_authorization_required"
    end
    local _, failure = VoiceChannels.Move(player, "call", client_calls, id)
    return failure
end

exports("setCallChannelMode", function(call_id, mode, distance)
    local owner = GetInvokingResource()
    local rooms = owner and calls[owner]
    return VoiceChannels.SetRoomMode(rooms and rooms[tonumber(call_id)], mode, distance)
end)

exports("setPlayerCallSpeaker", function(value, enabled)
    if type(enabled) ~= "boolean" then return false, "invalid_setting" end
    if not VoiceServer.teamspeak then return false, "unsupported_backend" end
    local src = VoiceServer.ConnectedPlayer(value)
    local player = src and VoiceServer.players[src]
    local room = player and player.call
    if not room then return false, "not_ready" end
    local owner = GetInvokingResource()
    if not owner or calls[owner] ~= room.registry then return false, "call_busy" end

    if (player.call_speaker == true) ~= enabled then
        player.call_speaker = enabled
        VoiceServer.Publish(player)
    end
    return true
end)

exports("setPlayerCallMuted", function(value, muted)
    if type(muted) ~= "boolean" then return false, "invalid_setting" end
    local player_src = VoiceServer.ConnectedPlayer(value)
    local player = player_src and VoiceServer.players[player_src]
    local room = player and player.call
    if not room then return false, "not_ready" end
    local owner = GetInvokingResource()
    if not owner or calls[owner] ~= room.registry then return false, "call_busy" end

    local active = not muted
    if room.members[player_src] ~= active then
        if VoiceServer.enhanced then
            SetPlayerMutedInVoiceChannel(room.channel, player_src, player.muted or muted)
        end
        room.members[player_src] = active
        VoiceServer.Publish(player)
        VoiceChannels.Notify(room, player_src, active)
    end
    return true
end)

AddEventHandler("onResourceStop", function(name)
    local rooms = calls[name]
    if not rooms then return end

    for _, room in pairs(rooms) do
        for player_src in pairs(room.members) do
            local player = VoiceServer.players[player_src]
            VoiceChannels.Move(player, "call", rooms, 0)
            VoiceServer.Publish(player)
            VoiceChannels.SendRoster(player, "call")
        end
    end
    calls[name] = nil
end)
