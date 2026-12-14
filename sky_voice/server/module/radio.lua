local radios = {}
local named_radios = {}
local next_named_radio = 0

function VoiceServer.InvalidateRadioCoverage()
    for _, room in pairs(radios) do room.coverage = nil end
end

local function remove_named_radio(room)
    named_radios[room.frequency] = nil
end

function VoiceServer.CompatibleFrequency(value)
    if value == nil or value == false or value == "" then return 0 end
    if type(value) == "number" or type(value) == "string" then
        local number = tonumber(value)
        if number then
            if number == 0 or VoiceServer.IsRadioFrequency(number) then return math.tointeger(number) or number end
            return nil
        end
    end
    if type(value) == "string" and #value <= 64 and not value:find("%c") then
        return value:match("^%s*(%S.-)%s*$")
    end
end

function VoiceServer.RadioFrequency(room)
    return room and (room.frequency or tostring(room.id)) or "0"
end

exports("setRadioChannelMode", function(channel, mode, distance)
    return VoiceChannels.SetRoomMode(radios[tonumber(channel)], mode, distance)
end)

function VoiceServer.LeaveSecondaryRadio(player)
    local room = player.secondary_radio
    if not room then return end

    local src = player.source
    if player.pending_ptt and player.pending_ptt.room == room then player.pending_ptt = nil end
    if player.secondary_transmitting then VoiceChannels.EndRadioTransmission(room, src) end
    player.secondary_radio = nil
    player.secondary_transmitting = nil
    if not player.radio then player.radio_speaker = nil end
    room.listeners[src] = nil
    -- Moving to the primary slot in the same room keeps the native membership.
    if room.members[src] == nil then
        if VoiceServer.enhanced then
            RemovePlayerFromVoiceChannel(room.channel, src)
        end
        VoiceChannels.Notify(room, src, nil, false, true)
    end
    VoiceChannels.DeleteIfEmpty(room)
end

local function join_secondary(player, channel)
    if channel == 0 then
        VoiceServer.LeaveSecondaryRadio(player)
        return
    end
    if player.radio and player.radio.id == channel then return "radio_same_channel" end
    if player.secondary_radio and player.secondary_radio.id == channel then return end

    local room = VoiceChannels.GetOrCreate("radio", radios, channel)
    if not room then return "capacity" end
    if VoiceServer.enhanced and not EnhancedVoice.JoinRoom(player, room, true) then
        VoiceChannels.DeleteIfEmpty(room)
        return "not_ready"
    end
    VoiceServer.LeaveSecondaryRadio(player)
    room.listeners = room.listeners or {}
    room.listeners[player.source] = false
    player.secondary_radio = room
    VoiceChannels.Notify(room, player.source, false, true, true)
end

function VoiceServer.IsRadioFrequency(channel)
    return type(channel) == "number" and channel > 0 and channel < math.huge
end

function VoiceServer.JoinRadio(player, channel, secondary, compatible)
    if compatible then
        channel = VoiceServer.CompatibleFrequency(channel)
    elseif channel == 0 or VoiceServer.IsRadioFrequency(channel) then
        channel = math.tointeger(channel) or channel
    else
        channel = nil
    end
    if channel == nil then return "invalid_setting" end
    local frequency = type(channel) == "string" and channel or nil
    local room_id = frequency and named_radios[frequency] or (not frequency and channel or nil)
    if VoiceServer.CompatibilityAllowsRadio and not VoiceServer.CompatibilityAllowsRadio(player.source, channel) then
        return "radio_denied"
    end

    local kind = secondary and "secondary_radio" or "radio"
    local old_room = player[kind]
    local check = VoiceServer.radio_checks[channel]
    if check then
        local ok, allowed = pcall(check.callback, player.source)
        if not ok or not allowed or VoiceServer.radio_checks[channel] ~= check then return "radio_denied" end
    end
    local name
    if not secondary and room_id ~= 0 and not (old_room and old_room.id == room_id) then
        name = VoiceServer.GetRadioName(player.source)
    end
    if VoiceServer.players[player.source] ~= player or player[kind] ~= old_room
        or VoiceServer.radio_checks[channel] ~= check then
        return "slow_down"
    end
    if VoiceServer.CompatibilityAllowsRadio and not VoiceServer.CompatibilityAllowsRadio(player.source, channel) then
        return "radio_denied"
    end
    if frequency then
        room_id = named_radios[frequency]
        if not room_id then
            next_named_radio = next_named_radio - 1
            room_id = next_named_radio
        end
    end

    local failure
    if secondary then
        failure = join_secondary(player, room_id)
    else
        local moved
        moved, failure = VoiceChannels.Move(player, "radio", radios, room_id, name)
        if moved and player.secondary_radio and player.radio == player.secondary_radio then
            VoiceServer.LeaveSecondaryRadio(player)
        end
    end
    local room = frequency and radios[room_id]
    if room and not room.frequency then
        named_radios[frequency] = room_id
        room.frequency = frequency
        room.on_empty = remove_named_radio
    end
    return failure
end

local function change_transmission(player, room, active, secondary, pma)
    if secondary then
        player.secondary_transmitting = active or nil
        room.listeners[player.source] = active
    else
        player.pma_transmitting = active and pma or nil
        player.transmitting = active
        room.members[player.source] = active
    end
    if VoiceServer.enhanced then
        SetPlayerMutedInVoiceChannel(room.channel, player.source, player.muted or not active)
    end
end

function VoiceServer.StopRadio(player)
    player.pending_ptt = nil
    if player.transmitting then
        change_transmission(player, player.radio, false)
        VoiceChannels.Notify(player.radio, player.source, false)
    end
    if player.secondary_transmitting then
        change_transmission(player, player.secondary_radio, false, true)
        VoiceChannels.Notify(player.secondary_radio, player.source, false, false, true)
    end
end

function VoiceServer.SetRadioTalking(player, active, secondary, pma)
    if not player or type(active) ~= "boolean" then return end
    local slot = secondary and "secondary_radio" or "radio"
    local room = player[slot]
    local current = secondary and "secondary_transmitting" or "transmitting"
    local pending = player.pending_ptt
    if not active and pending and pending.slot == slot then player.pending_ptt = nil end
    if not room or (player[current] == true) == active then return end

    if active then
        local other = secondary and "transmitting" or "secondary_transmitting"
        if player.muted or player[other] or (VoiceServer.teamspeak and not player.teamspeak_id) then return end
        local timer = secondary and "last_secondary_ptt" or "last_ptt"
        local now = GetGameTimer()
        if pending and pending.slot == slot then return end
        player.pending_ptt = nil
        local elapsed = player[timer] and now - player[timer]
        if elapsed and elapsed >= 0 and elapsed < 120 then
            -- Keep the start rate limit, but accept a held second press after a quick release.
            local press = { slot = slot, room = room }
            player.pending_ptt = press
            SetTimeout(120 - elapsed, function()
                if VoiceServer.players[player.source] ~= player or player.pending_ptt ~= press then return end
                player.pending_ptt = nil
                if player[slot] == room then VoiceServer.SetRadioTalking(player, true, secondary, pma) end
            end)
            return
        end
        player[timer] = now
    end

    change_transmission(player, room, active, secondary, pma)
    VoiceServer.Publish(player)
    VoiceChannels.Notify(room, player.source, active, false, secondary)
end
RegisterNetEvent("sky_voice:ptt", function(active, slot)
    if slot ~= nil and slot ~= "radio" and slot ~= "secondary_radio" then return end
    VoiceServer.SetRadioTalking(VoiceServer.players[tonumber(source)], active, slot == "secondary_radio")
end)
RegisterNetEvent("pma-voice:setTalkingOnRadio", function(active)
    VoiceServer.SetRadioTalking(VoiceServer.players[tonumber(source)], active, false, true)
end)

function VoiceServer.SetPlayerRadio(value, channel, secondary, compatible)
    local player_src = VoiceServer.ConnectedPlayer(value)
    if not player_src then return false, "invalid_setting" end
    local player, failure = VoiceServer.GetOrJoin(player_src)
    if not player then return false, failure end

    if not compatible then channel = tonumber(channel) end
    failure = VoiceServer.JoinRadio(player, channel, secondary, compatible)
    if failure then return false, failure end
    VoiceServer.Publish(player)
    VoiceChannels.SendRoster(player, secondary and "secondary_radio" or "radio")
    return true
end

exports("setPlayerSecondaryRadio", function(value, channel)
    return VoiceServer.SetPlayerRadio(value, channel, true)
end)

function VoiceServer.GetRadioMembers(channel, include_listeners, compatible)
    local id
    if compatible then id = VoiceServer.CompatibleFrequency(channel) else id = tonumber(channel) end
    local room = radios[type(id) == "string" and named_radios[id] or id]
    local members = {}
    if room then
        for src, active in pairs(room.members) do members[src] = active end
        if include_listeners and room.listeners then
            for src, active in pairs(room.listeners) do members[src] = active end
        end
    end
    return members
end
