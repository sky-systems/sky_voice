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
