local function mute_reason(value)
    if not value then return nil end
    local reason = value:gsub("%c", " "):match("^%s*(.-)%s*$")
    if reason == "" then return nil end
    local limit = utf8.offset(reason, 161)
    return limit and reason:sub(1, limit - 1) or reason
end

local function mute_player(src, muted, duration, moderator, reason)
    duration = duration == nil and 0 or math.tointeger(duration)
    if type(muted) ~= "boolean" or not duration or duration < 0 or duration > 86400
        or (reason ~= nil and (type(reason) ~= "string" or not utf8.len(reason))) then
        return false, "invalid_setting"
    end
    local player = VoiceServer.GetOrJoin(src)
    if not player then return false, "invalid_setting" end

    local mute = muted and { duration = duration, reason = mute_reason(reason) } or nil
    player.muted = muted
    player.mute_info = mute
    if muted then
        player.pending_ptt = nil
        player.teamspeak_talk = false
        player.secondary_transmitting = nil
    end
    if muted and player.transmitting then
        player.transmitting = false
        player.pma_transmitting = nil
        player.radio.members[src] = false
        VoiceChannels.Notify(player.radio, src, false)
    end
    if VoiceServer.enhanced then
        EnhancedVoice.SetMuted(player)
    elseif VoiceServer.legacy then
        MumbleSetPlayerMuted(src, muted)
    end
    VoiceServer.Publish(player)
    TriggerEvent("pma-voice:playerMuted", src, moderator, muted, duration)

    if mute and duration > 0 then
        SetTimeout(duration * 1000, function()
            if VoiceServer.players[src] == player and player.mute_info == mute and VoiceServer.ConnectedPlayer(src) then
                mute_player(src, false, 0, moderator)
            end
        end)
    end
    return true
end

exports("setPlayerMuted", function(value, muted, duration, moderator, reason)
    local src = VoiceServer.ConnectedPlayer(value)
    if not src then return false, "invalid_setting" end
    return mute_player(src, muted, duration, moderator, reason)
end)

RegisterCommand(Config.Commands.Mute, function(moderator, args)
    local src = VoiceServer.ConnectedPlayer(args[1])
    if not src then return end
    local player = VoiceServer.players[src]
    local duration = tonumber(args[2])
    local reason = table.concat(args, " ", duration and 3 or 2)
    mute_player(src, not (player and player.muted), duration or 900, moderator, reason)
end, true)

exports("setPlayerProximityOverride", function(value, range)
    if range ~= nil and (type(range) ~= "number"
        or not (range >= 0.5 and range <= Config.max_proximity_distance)) then
        return false, "invalid_setting"
    end
    local src = VoiceServer.ConnectedPlayer(value)
    local player = src and VoiceServer.GetOrJoin(src)
    if not player then return false, "invalid_setting" end

    local previous = player.proximity_override
    player.proximity_override = range
    local ok, failure = VoiceServer.ApplyProximity(player)
    if not ok then
        player.proximity_override = previous
        return false, failure
    end
    VoiceServer.Publish(player)
    return true
end)
