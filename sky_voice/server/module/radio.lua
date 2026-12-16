local radios = {}

exports("setRadioChannelMode", function(channel, mode, distance)
    return VoiceChannels.SetRoomMode(radios[tonumber(channel)], mode, distance)
end)

local function notify_listener(room, src, present)
    if VoiceServer.enhanced or not next(room.members) then return end
    local payload = msgpack.pack_args("radio", room.id, src, present)
    local size = #payload
    for member in pairs(room.members) do
        TriggerClientEventInternal("sky_voice:member", member, payload, size)
    end
end

function VoiceServer.LeaveSecondaryRadio(player)
    local room = player.secondary_radio
    if not room then return end

    local src = player.source
    player.secondary_radio = nil
    if player.pending_ptt == "secondary_radio" then player.pending_ptt = nil end
    player.secondary_transmitting = nil
    if not player.radio then player.radio_speaker = nil end
    room.listeners[src] = nil
    -- Moving to the primary slot in the same room keeps the native membership.
    if room.members[src] == nil then
        if VoiceServer.enhanced then
            RemovePlayerFromVoiceChannel(room.channel, src)
        else
            notify_listener(room, src)
        end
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
    if VoiceServer.enhanced and not EnhancedVoice.JoinRoom(player, room, "secondary_radio", true) then
        VoiceChannels.DeleteIfEmpty(room)
        return "not_ready"
    end
    VoiceServer.LeaveSecondaryRadio(player)
    room.listeners = room.listeners or {}
    room.listeners[player.source] = true
    player.secondary_radio = room
    notify_listener(room, player.source, false)
end

local function can_join(player_src, channel, check)
    if channel == 0 then return true end
    if check then
        local ok, allowed = pcall(check.callback, player_src)
        return ok and allowed and VoiceServer.radio_checks[channel] == check
    end
    return channel <= VoiceSettings.public_radio_limit
        or (Config.allow_radio_ace == true and IsPlayerAceAllowed(player_src, "sky_voice.radio." .. tostring(channel)))
end

function VoiceServer.JoinRadio(player, channel, trusted, secondary)
    local limit = trusted and 2147483647 or Config.max_radio_channel
    if not channel or not (channel == 0 or (channel >= 0.001 and channel <= limit)) then
        return "invalid_setting"
    end
    channel = math.tointeger(channel) or channel
    local kind = secondary and "secondary_radio" or "radio"
    local old_room = player[kind]
    local check = VoiceServer.radio_checks[channel]
    if (not trusted or check) and not can_join(player.source, channel, check) then
        return "radio_denied"
    end
    local name
    if not secondary and channel ~= 0 and not (old_room and old_room.id == channel) then
        name = VoiceServer.GetRadioName(player.source)
    end
    if VoiceServer.players[player.source] ~= player or player[kind] ~= old_room
        or VoiceServer.radio_checks[channel] ~= check then
        return "slow_down"
    end
    if not trusted and not check and not can_join(player.source, channel) then return "radio_denied" end
    if secondary then return join_secondary(player, channel) end

    local moved, failure = VoiceChannels.Move(player, "radio", radios, channel, name)
    if moved then
        player.radio_assigned = trusted and channel ~= 0
        if player.secondary_radio and player.radio == player.secondary_radio then
            VoiceServer.LeaveSecondaryRadio(player)
        end
    end
    return failure
end

function VoiceServer.RevalidateRadios()
    for src, player in pairs(VoiceServer.players) do
        if player.radio and not player.radio_assigned and not VoiceServer.radio_checks[player.radio.id]
            and not can_join(src, player.radio.id) then
            VoiceChannels.Move(player, "radio", radios, 0)
            VoiceServer.Publish(player)
            VoiceChannels.SendRoster(player, "radio")
        end
    end
end

function VoiceServer.SetRadioTalking(player, active, origin)
    if not player or type(active) ~= "boolean" then return end
    local secondary = origin == "secondary_radio"
    -- A TeamSpeak disconnect stops both slots. Key releases only cancel their own slot.
    if not active and (not origin or (player.pending_ptt == "secondary_radio") == secondary) then
        player.pending_ptt = nil
    end
    if secondary then
        if not VoiceServer.teamspeak or not player.secondary_radio
            or (player.secondary_transmitting == true) == active then return end
    elseif not player.radio or active == player.transmitting then
        return
    end

    if active then
        if player.muted or player.transmitting or player.secondary_transmitting then return end
        if VoiceServer.teamspeak and not player.teamspeak_id then return end
        local now = GetGameTimer()
        local elapsed = player.last_ptt and now - player.last_ptt
        if elapsed and elapsed >= 0 and elapsed < 120 then
            -- Keep one timer per player. Releasing the key cancels the queued press.
            player.pending_ptt = origin
            if not player.ptt_timer then
                player.ptt_timer = true
                SetTimeout(120 - elapsed, function()
                    player.ptt_timer = nil
                    local pending = player.pending_ptt
                    if pending and VoiceServer.players[player.source] == player then
                        player.pending_ptt = nil
                        VoiceServer.SetRadioTalking(player, true, pending)
                    end
                end)
            end
            return
        end
        player.pending_ptt = nil
        player.last_ptt = now
    end

    if secondary then
        player.secondary_transmitting = active or nil
        VoiceServer.Publish(player)
        return
    end

    player.pma_transmitting = active and origin == "pma" or nil
    player.transmitting = active
    local room = player.radio
    room.members[player.source] = active
    if VoiceServer.enhanced then
        SetPlayerMutedInVoiceChannel(room.channel, player.source, player.muted or not active)
    end
    VoiceServer.Publish(player)
    VoiceChannels.Notify(room, player.source, active)
end

RegisterNetEvent("sky_voice:ptt", function(active, slot)
    local origin = slot == "secondary_radio" and "secondary_radio" or "radio"
    VoiceServer.SetRadioTalking(VoiceServer.players[tonumber(source)], active, origin)
end)
RegisterNetEvent("pma-voice:setTalkingOnRadio", function(active)
    VoiceServer.SetRadioTalking(VoiceServer.players[tonumber(source)], active, "pma")
end)

local function set_player_radio(value, channel, secondary)
    local player_src = VoiceServer.ConnectedPlayer(value)
    if not player_src then return false, "invalid_setting" end
    local player, failure = VoiceServer.GetOrJoin(player_src)
    if not player then return false, failure end

    failure = VoiceServer.JoinRadio(player, tonumber(channel), true, secondary)
    if failure then return false, failure end
    VoiceServer.Publish(player)
    VoiceChannels.SendRoster(player, secondary and "secondary_radio" or "radio")
    return true
end

function VoiceServer.SetPlayerRadio(value, channel)
    return set_player_radio(value, channel, false)
end

exports("setPlayerSecondaryRadio", function(value, channel)
    return set_player_radio(value, channel, true)
end)

function VoiceServer.GetRadioMembers(channel, include_listeners)
    local room = radios[tonumber(channel)]
    local members = {}
    if room then
        for src, active in pairs(room.members) do members[src] = active end
        if include_listeners and room.listeners then
            for src in pairs(room.listeners) do members[src] = false end
        end
    end
    return members
end
