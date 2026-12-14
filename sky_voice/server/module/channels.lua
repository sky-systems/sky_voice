VoiceChannels = {}

local leave_events = {
    radio = "pma-voice:removePlayerFromRadio",
    call = "pma-voice:removePlayerFromCall"
}
local empty_members = {}
local non_spatial = { mode = 0, distance = 0.0 }
local enhanced_channels

local function channel_profile(mode, distance)
    if mode == "non-spatial" then return non_spatial end
    if mode == "spatial" and type(distance) == "number" and distance > 0 and distance <= 512 then
        return { mode = 1, distance = distance }
    end
end

local function configured_profile(config, name)
    if config == nil then return non_spatial end

    local key = "Config.EnhancedChannels." .. name
    assert(type(config) == "table", key .. " must be a table.")
    local profile = channel_profile(config.Mode or "non-spatial", config.MaxDistance)
    assert(profile, key .. ' must use "non-spatial" or "spatial" with a distance greater than 0 and at most 512 metres.')
    return profile
end

local function channel_defaults()
    if not enhanced_channels then
        local config = Config.EnhancedChannels or {}
        assert(type(config) == "table", "Config.EnhancedChannels must be a table.")
        enhanced_channels = {
            radio = configured_profile(config.Radio, "Radio"),
            call = configured_profile(config.Call, "Call")
        }
    end
    return enhanced_channels
end

function VoiceChannels.Notify(room, player_src, active, added, secondary)
    local radio = room.kind == "radio"
    local talking_changed = radio and active ~= nil and not added
    local first = next(room.members)
    local has_peers = first and (first ~= player_src or next(room.members, first) ~= nil)
    local first_listener = room.listeners and next(room.listeners)
    local has_listeners = first_listener and (first_listener ~= player_src or next(room.listeners, first_listener) ~= nil)
    if not has_peers and not talking_changed and not has_listeners then return end

    -- PMA tracks the receiver's primary frequency. Either slot can transmit on it.
    local member_payload = (has_listeners or (has_peers and (radio or not VoiceServer.enhanced)))
        and msgpack.pack_args(room.kind, room.id, player_src, active)
    local event, payload
    if talking_changed then
        event = "pma-voice:setTalkingOnRadio"
        payload = msgpack.pack_args(player_src, active)
    elseif has_peers and not secondary then
        if active == nil then
            event = leave_events[room.kind]
            payload = msgpack.pack_args(player_src)
        elseif added then
            event = radio and "pma-voice:addPlayerToRadio" or "pma-voice:addPlayerToCall"
            payload = radio and msgpack.pack_args(player_src, room.names[player_src]) or msgpack.pack_args(player_src)
        end
    end
    local member_size = member_payload and #member_payload
    local payload_size = payload and #payload

    for target in pairs(room.members) do
        if member_payload and target ~= player_src then
            TriggerClientEventInternal("sky_voice:member", target, member_payload, member_size)
        end
        if payload and (talking_changed or target ~= player_src) then
            TriggerClientEventInternal(event, target, payload, payload_size)
        end
    end
    if has_listeners then
        for target in pairs(room.listeners) do
            if target ~= player_src then TriggerClientEventInternal("sky_voice:member", target, member_payload, member_size) end
        end
    end
end

-- Leaving mid-PTT has no key-up. Sky listeners already receive the member removal.
function VoiceChannels.EndRadioTransmission(room, src)
    local payload = msgpack.pack_args(src, false)
    for target in pairs(room.members) do
        if target ~= src then
            TriggerClientEventInternal("pma-voice:setTalkingOnRadio", target, payload, #payload)
        end
    end
end

function VoiceChannels.SendRoster(player, kind)
    local room = player[kind]
    local members = room and room.members or empty_members
    local id = room and room.id or 0
    if kind ~= "call" or not VoiceServer.enhanced then
        local roster = members
        if room and room.listeners and next(room.listeners) then
            roster = {}
            for src, active in pairs(members) do roster[src] = active end
            for src, active in pairs(room.listeners) do roster[src] = active end
        end
        TriggerClientEvent("sky_voice:roster", player.source, kind, id, roster)
    end
    if kind == "radio" then
        TriggerClientEvent("pma-voice:syncRadioData", player.source, members, room and room.names[player.source] or false)
    elseif kind == "call" then
        TriggerClientEvent("pma-voice:syncCallData", player.source, members)
    end
end

function VoiceChannels.GetOrCreate(kind, rooms, id)
    local room = rooms[id]
    if room then return room end

    local channel
    local profile = (VoiceServer.enhanced or VoiceServer.teamspeak) and channel_defaults()[kind]
    if VoiceServer.enhanced then
        channel = EnhancedVoice.Create(profile.mode, profile.distance)
        if channel == nil then return end
    end
    room = { id = id, kind = kind, channel = channel, profile = profile, members = {}, names = {}, registry = rooms }
    rooms[id] = room
    return room
end

local function join_replacement(room, replacement)
    for src, active in pairs(room.members) do
        local player = VoiceServer.players[src]
        if player and not EnhancedVoice.JoinRoom(player, replacement, player.muted or not active) then return false end
    end
    for src, active in pairs(room.listeners or empty_members) do
        local player = VoiceServer.players[src]
        if player and room.members[src] == nil and not EnhancedVoice.JoinRoom(player, replacement, player.muted or not active) then
            return false
        end
    end
    return true
end

function VoiceChannels.SetRoomMode(room, mode, distance)
    if VoiceServer.legacy then return false, "unsupported_backend" end
    if not room then return false, "not_ready" end

    local profile = mode == "default" and channel_defaults()[room.kind] or channel_profile(mode, distance)
    if not profile then return false, "invalid_setting" end
    if room.profile.mode == profile.mode and room.profile.distance == profile.distance then return true end
    if VoiceServer.teamspeak then
        room.profile = profile
        return true
    end

    local channel = EnhancedVoice.Create(profile.mode, profile.distance)
    if channel == nil then return false, "capacity" end

    local ok, joined = pcall(join_replacement, room, { channel = channel })
    if not ok or not joined then
        EnhancedVoice.Delete(channel)
        if not ok then print(("[sky_voice] Could not change %s channel mode: %s"):format(room.kind, joined)) end
        return false, "not_ready"
    end

    local previous_channel = room.channel
    room.channel, room.profile = channel, profile
    EnhancedVoice.Delete(previous_channel)
    return true
end

exports("setDefaultChannelMode", function(kind, mode, distance)
    if VoiceServer.legacy then return false, "unsupported_backend" end
    if kind ~= "radio" and kind ~= "call" then return false, "invalid_setting" end
    local profile = channel_profile(mode, distance)
    if not profile then return false, "invalid_setting" end
    channel_defaults()[kind] = profile
    return true
end)

function VoiceChannels.DeleteIfEmpty(room)
    if next(room.members) or (room.listeners and next(room.listeners)) then return end
    if VoiceServer.enhanced then EnhancedVoice.Delete(room.channel) end
    room.registry[room.id] = nil
    if room.on_empty then room.on_empty(room) end
end

function VoiceChannels.Move(player, kind, rooms, id, radio_name)
    local old_room = player[kind]
    if (old_room and old_room.id or 0) == id then return true end

    local enhanced = VoiceServer.enhanced
    local room
    if id ~= 0 then
        room = VoiceChannels.GetOrCreate(kind, rooms, id)
        if not room then return false, "capacity" end
    end

    local player_src = player.source
    if enhanced and room and not EnhancedVoice.JoinRoom(player, room, kind ~= "call" or player.muted) then
        VoiceChannels.DeleteIfEmpty(room)
        return false, "not_ready"
    end
    if old_room then
        if enhanced then RemovePlayerFromVoiceChannel(old_room.channel, player_src) end
        if kind == "radio" and player.transmitting then VoiceChannels.EndRadioTransmission(old_room, player_src) end
        old_room.members[player_src] = nil
        old_room.names[player_src] = nil
        VoiceChannels.Notify(old_room, player_src, nil)
        TriggerClientEvent(leave_events[kind], player_src, player_src)
        VoiceChannels.DeleteIfEmpty(old_room)
    end

    player[kind] = room
    player["last_" .. kind] = old_room and old_room.id or 0
    if kind == "radio" then
        if player.pending_ptt and player.pending_ptt.room == old_room then player.pending_ptt = nil end
        player.pma_transmitting = nil
        player.transmitting = false
        if id == 0 and not player.secondary_radio then player.radio_speaker = nil end
    end
    if kind == "call" then player.call_speaker = nil end
    if room then
        local active = kind == "call"
        room.members[player_src] = active
        room.names[player_src] = radio_name
        VoiceChannels.Notify(room, player_src, active, true)
    end
    return true
end
