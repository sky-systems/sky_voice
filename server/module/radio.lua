local radios = {}

local function can_join(player_src, channel, check)
    if channel == 0 then return true end
    if check then
        local ok, allowed = pcall(check.callback, player_src)
        return ok and allowed and VoiceServer.radio_checks[channel] == check
    end
    return channel <= VoiceSettings.public_radio_limit
        or IsPlayerAceAllowed(player_src, "sky_voice.radio." .. tostring(channel))
end

function VoiceServer.JoinRadio(player, channel, trusted)
    if not channel or not (channel == 0 or (channel >= 0.001 and channel <= Config.max_radio_channel)) then
        return "invalid_setting"
    end
    channel = math.tointeger(channel) or channel
    local old_room = player.radio
    local check = VoiceServer.radio_checks[channel]
    if (not trusted or check) and not can_join(player.source, channel, check) then
        return "radio_denied"
    end
    local name
    if channel ~= 0 and not (old_room and old_room.id == channel) then
        name = VoiceServer.GetRadioName(player.source)
    end
    if VoiceServer.players[player.source] ~= player or player.radio ~= old_room
        or VoiceServer.radio_checks[channel] ~= check then
        return "slow_down"
    end
    if not trusted and not check and not can_join(player.source, channel) then return "radio_denied" end
    local moved, failure = VoiceChannels.Move(player, "radio", radios, channel, name)
    if moved then player.radio_assigned = trusted and channel ~= 0 end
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

local function set_talking(active)
    local player = VoiceServer.players[tonumber(source)]
    if not player or not player.radio or type(active) ~= "boolean" or active == player.transmitting then return end

    if active then
        if player.muted then return end
        local now = GetGameTimer()
        if player.last_ptt and now - player.last_ptt < 120 then return end
        player.last_ptt = now
    end

    player.transmitting = active
    local room = player.radio
    room.members[player.source] = active
    if VoiceServer.enhanced then
        SetPlayerMutedInVoiceChannel(room.channel, player.source, player.muted or not active)
    end
    VoiceServer.Publish(player)
    VoiceChannels.Notify(room, player.source, active)
end
RegisterNetEvent("sky_voice:ptt", set_talking)
RegisterNetEvent("pma-voice:setTalkingOnRadio", set_talking)

function VoiceServer.SetPlayerRadio(value, channel)
    local player_src = VoiceServer.ConnectedPlayer(value)
    if not player_src then return false, "invalid_setting" end
    local player, failure = VoiceServer.GetOrJoin(player_src)
    if not player then return false, failure end

    failure = VoiceServer.JoinRadio(player, tonumber(channel), true)
    if failure then return false, failure end
    VoiceServer.Publish(player)
    VoiceChannels.SendRoster(player, "radio")
    return true
end

function VoiceServer.GetRadioMembers(channel)
    local room = radios[tonumber(channel)]
    local members = {}
    if room then
        for src, active in pairs(room.members) do members[src] = active end
    end
    return members
end
