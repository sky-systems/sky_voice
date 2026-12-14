local function mute_reason(value)
    if not value then return nil end
    local reason = value:gsub("%c", " "):match("^%s*(.-)%s*$")
    if reason == "" then return nil end
    local limit = utf8.offset(reason, 161)
    return limit and reason:sub(1, limit - 1) or reason
end

local restricted_players = {}

function VoiceServer.ApplyVoiceRestrictions(player)
    local death = player.death_voice
    local muted = player.mute_info ~= nil or player.voice_restrictions ~= nil or death == "listen" or death == "none"
    local deafened = death == "none"
    local mute_changed = player.muted ~= muted
    local deaf_changed = (player.deafened == true) ~= deafened
    if not mute_changed and not deaf_changed then return end
    player.muted, player.deafened = muted, deafened
    if mute_changed and muted then
        player.teamspeak_talk = false
        VoiceServer.StopRadio(player)
    end
    if VoiceServer.enhanced then
        EnhancedVoice.SetMuted(player, deaf_changed)
    elseif mute_changed and VoiceServer.legacy then
        MumbleSetPlayerMuted(player.source, muted)
    elseif mute_changed and VoiceServer.teamspeak then
        VoiceTeamSpeak.UpdateLips(player)
    end
end

local function set_restriction(value, enabled, owner, kind)
    local src = VoiceServer.ConnectedPlayer(value)
    if not src or type(enabled) ~= "boolean" or not owner then return false, "invalid_setting" end
    local player, failure = VoiceServer.GetOrJoin(src)
    if not player then return false, failure or "not_ready" end
    local key = owner .. ":" .. kind
    local restrictions = player.voice_restrictions or {}
    if (restrictions[key] ~= nil) == enabled then return true end

    restrictions[key] = enabled and kind or nil
    player.voice_restrictions = next(restrictions) and restrictions or nil
    restricted_players[src] = player.voice_restrictions and player or nil
    VoiceServer.ApplyVoiceRestrictions(player)
    VoiceServer.Publish(player)
    return true
end

function VoiceServer.SetCompatibleAlive(value, alive, owner)
    if type(alive) ~= "boolean" then return false, "invalid_setting" end
    return set_restriction(value, not alive, owner, "alive")
end

function VoiceServer.ReadCompatibleAlive(player)
    if player.dead then return false end
    for _, kind in pairs(player.voice_restrictions or {}) do
        if kind == "alive" then return false end
    end
    return true
end

exports("setPlayerMuteOverride", function(value, enabled)
    return set_restriction(value, enabled, GetInvokingResource(), "mute")
end)

AddEventHandler("playerDropped", function()
    restricted_players[tonumber(source)] = nil
end)

AddEventHandler("onResourceStop", function(name)
    for src, player in pairs(restricted_players) do
        local restrictions = player.voice_restrictions
        local alive, mute = name .. ":alive", name .. ":mute"
        if restrictions[alive] or restrictions[mute] then
            restrictions[alive], restrictions[mute] = nil, nil
            if not next(restrictions) then
                restricted_players[src], player.voice_restrictions = nil, nil
            end
            VoiceServer.ApplyVoiceRestrictions(player)
            VoiceServer.Publish(player)
        end
    end
end)

function VoiceServer.SetModerationMute(src, muted, duration, moderator, reason)
    duration = duration == nil and 0 or math.tointeger(duration)
    if type(muted) ~= "boolean" or not duration or duration < 0 or duration > 86400
        or (reason ~= nil and (type(reason) ~= "string" or not utf8.len(reason))) then
        return false, "invalid_setting"
    end
    local player = VoiceServer.GetOrJoin(src)
    if not player then return false, "invalid_setting" end

    local mute = muted and {
        duration = duration, reason = mute_reason(reason),
        expires_at = duration > 0 and os.time() + duration or nil
    } or nil
    player.mute_info = mute
    VoiceServer.ApplyVoiceRestrictions(player)
    VoiceServer.Publish(player)
    TriggerEvent("pma-voice:playerMuted", src, moderator, muted, duration)

    if mute and duration > 0 then
        SetTimeout(duration * 1000, function()
            if VoiceServer.players[src] == player and player.mute_info == mute and VoiceServer.ConnectedPlayer(src) then
                VoiceServer.SetModerationMute(src, false, 0, moderator)
            end
        end)
    end
    return true
end

exports("setPlayerMuted", function(value, muted, duration, moderator, reason)
    local src = VoiceServer.ConnectedPlayer(value)
    if not src then return false, "invalid_setting" end
    return VoiceServer.SetModerationMute(src, muted, duration, moderator, reason)
end)

RegisterCommand(Config.Commands.Mute, function(moderator, args)
    local src = VoiceServer.ConnectedPlayer(args[1])
    if not src then return end
    local player = VoiceServer.players[src]
    local duration = tonumber(args[2])
    local reason = table.concat(args, " ", duration and 3 or 2)
    VoiceServer.SetModerationMute(src, not (player and player.mute_info), duration or 900, moderator, reason)
end, true)

function VoiceServer.SetProximityOverride(value, range)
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
end

exports("setPlayerProximityOverride", VoiceServer.SetProximityOverride)
