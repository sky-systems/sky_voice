local calls = {}
local client_calls = {}
local compatible_call_id = 2147483647

function VoiceServer.NextCompatibleCallId(owner)
    local rooms = calls[owner]
    while rooms and rooms[compatible_call_id] do
        compatible_call_id = compatible_call_id - 1
    end
    local id = compatible_call_id
    compatible_call_id = compatible_call_id - 1
    return id
end

local function set_owned_call(value, channel, owner, defer_publish)
    local player_src = VoiceServer.ConnectedPlayer(value)
    local id = tonumber(channel)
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
    if moved and not defer_publish then
        VoiceServer.Publish(player)
        VoiceChannels.SendRoster(player, "call")
    end
    return moved, failure
end

VoiceServer.SetOwnedCall = set_owned_call

function VoiceServer.SetPlayerCall(value, channel)
    return VoiceServer.SetOwnedCall(value, channel, GetInvokingResource())
end

function VoiceServer.RequestCall(player, value)
    local id = tonumber(value)
    if not id or not (id >= 0 and id <= 2147483647) then return "invalid_setting" end
    if player.call and player.call.id == id then return end
    if id ~= 0 and VoiceServer.AuthorizeLBPhoneCall then
        local previous_room = player.call
        local authorized = VoiceServer.AuthorizeLBPhoneCall(player.source, id)
        if VoiceServer.players[player.source] ~= player or player.call ~= previous_room then return "not_ready" end
        if authorized then
            local _, failure = set_owned_call(player.source, id, "lb-phone", true)
            return failure
        end
    end
    if id ~= 0 and (not Config.allow_client_calls or (player.call and player.call.registry ~= client_calls)) then
        return "call_authorization_required"
    end
    local _, failure = VoiceChannels.Move(player, "call", client_calls, id)
    return failure
end

function VoiceServer.ReleaseOwnedCall(src, id, owner)
    local player = VoiceServer.players[math.tointeger(src)]
    local room = player and player.call
    if room and room.id == id and room.registry == calls[owner] then
        VoiceServer.SetOwnedCall(player.source, 0, owner)
    end
end

function VoiceServer.SetOwnedCallMode(call_id, mode, distance, owner)
    local rooms = owner and calls[owner]
    return VoiceChannels.SetRoomMode(rooms and rooms[tonumber(call_id)], mode, distance)
end

exports("setCallChannelMode", function(call_id, mode, distance)
    return VoiceServer.SetOwnedCallMode(call_id, mode, distance, GetInvokingResource())
end)

function VoiceServer.SetOwnedCallSpeaker(value, enabled, owner)
    if type(enabled) ~= "boolean" then return false, "invalid_setting" end
    if not VoiceServer.teamspeak then return false, "unsupported_backend" end
    local src = VoiceServer.ConnectedPlayer(value)
    local player = src and VoiceServer.players[src]
    local room = player and player.call
    if not room then return false, "not_ready" end
    if not owner or calls[owner] ~= room.registry then return false, "call_busy" end

    if (player.call_speaker == true) ~= enabled then
        player.call_speaker = enabled
        VoiceServer.Publish(player)
    end
    return true
end

exports("setPlayerCallSpeaker", function(value, enabled)
    return VoiceServer.SetOwnedCallSpeaker(value, enabled, GetInvokingResource())
end)

function VoiceServer.SetOwnedCallMuted(value, muted, owner)
    if type(muted) ~= "boolean" then return false, "invalid_setting" end
    local player_src = VoiceServer.ConnectedPlayer(value)
    local player = player_src and VoiceServer.players[player_src]
    local room = player and player.call
    if not room then return false, "not_ready" end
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
end

exports("setPlayerCallMuted", function(value, muted)
    return VoiceServer.SetOwnedCallMuted(value, muted, GetInvokingResource())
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
