VoiceChannels = {}

local leave_events = {
    radio = "pma-voice:removePlayerFromRadio",
    call = "pma-voice:removePlayerFromCall"
}
local empty_members = {}

function VoiceChannels.Notify(room, player_src, active, added)
    local radio = room.kind == "radio"
    local talking_changed = radio and active ~= nil and not added
    local first = next(room.members)
    if not first then return end
    local has_peers = first ~= player_src or next(room.members, first) ~= nil
    if not has_peers and not talking_changed then return end

    -- Pack once per event, using the same transport as TriggerClientEvent.
    local legacy_payload = not VoiceServer.enhanced and has_peers
        and msgpack.pack_args(room.kind, room.id, player_src, active)
    local event, payload
    if active == nil then
        event = leave_events[room.kind]
        payload = msgpack.pack_args(player_src)
    elseif added then
        event = radio and "pma-voice:addPlayerToRadio" or "pma-voice:addPlayerToCall"
        payload = radio and msgpack.pack_args(player_src, room.names[player_src]) or msgpack.pack_args(player_src)
    elseif talking_changed then
        event = "pma-voice:setTalkingOnRadio"
        payload = msgpack.pack_args(player_src, active)
    end
    local legacy_size = legacy_payload and #legacy_payload
    local payload_size = payload and #payload

    for target in pairs(room.members) do
        if legacy_payload and target ~= player_src then
            TriggerClientEventInternal("sky_voice:member", target, legacy_payload, legacy_size)
        end
        if payload and (talking_changed or target ~= player_src) then
            TriggerClientEventInternal(event, target, payload, payload_size)
        end
    end
end

function VoiceChannels.SendRoster(player, kind)
    local room = player[kind]
    local members = room and room.members or empty_members
    if not VoiceServer.enhanced then
        TriggerClientEvent("sky_voice:roster", player.source, kind, room and room.id or 0, members)
    end
    if kind == "radio" then
        TriggerClientEvent("pma-voice:syncRadioData", player.source, members, room and room.names[player.source] or false)
    else
        TriggerClientEvent("pma-voice:syncCallData", player.source, members)
    end
end

function VoiceChannels.Move(player, kind, rooms, id, radio_name)
    local old_room = player[kind]
    if (old_room and old_room.id or 0) == id then return true end

    local enhanced = VoiceServer.enhanced
    local room
    if id ~= 0 then
        room = rooms[id]
        if not room then
            local channel = enhanced and EnhancedVoice.Create(0, 0.0) or nil
            if enhanced and channel == nil then return false, "capacity" end
            room = { id = id, kind = kind, channel = channel, members = {}, names = {}, registry = rooms }
            rooms[id] = room
        end
    end

    local player_src = player.source
    if old_room then
        if enhanced then RemovePlayerFromVoiceChannel(old_room.channel, player_src) end
        old_room.members[player_src] = nil
        old_room.names[player_src] = nil
        VoiceChannels.Notify(old_room, player_src, nil)
        TriggerClientEvent(leave_events[kind], player_src, player_src)
        if not next(old_room.members) then
            if enhanced then EnhancedVoice.Delete(old_room.channel) end
            old_room.registry[old_room.id] = nil
        end
    end

    player[kind] = room
    player["last_" .. kind] = old_room and old_room.id or 0
    if kind == "radio" then player.transmitting = false end
    if room then
        local active = kind == "call"
        room.members[player_src] = active
        room.names[player_src] = radio_name
        if enhanced then
            AddPlayerToVoiceChannel(room.channel, player_src)
            if not active or player.muted then
                SetPlayerMutedInVoiceChannel(room.channel, player_src, true)
            end
        end
        VoiceChannels.Notify(room, player_src, active, true)
    end
    return true
end
