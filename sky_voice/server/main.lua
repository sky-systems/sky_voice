local resource = GetCurrentResourceName()
local enhanced_game = GetConvar("gamename", "gta5") == "gta5enhanced"
local provider = Config.Provider or "native"
local teamspeak = provider == "teamspeak"
local enhanced = enhanced_game and not teamspeak
local backend = teamspeak and "teamspeak" or (enhanced and "enhanced" or "legacy")
local players = {}
local startup_error, startup_error_detail

VoiceServer = { players = players, enhanced = enhanced, teamspeak = teamspeak, legacy = backend == "legacy" }

local original_pma_started = false
for index = 0, GetNumResources() - 1 do
    if GetResourceByFindIndex(index) == "pma-voice" and GetResourceState("pma-voice") == "started" then
        original_pma_started = true
        break
    end
end

if provider ~= "native" and not teamspeak then
    startup_error = "invalid_setting"
elseif original_pma_started then
    startup_error = "voice_conflict"
elseif teamspeak then
    local voice_enabled = GetConvar("sv_voiceChat", "false")
    local mumble_enabled = GetConvar("sv_mumble", "false")
    if GetResourceState("saltychat") == "started" then
        startup_error, startup_error_detail = "voice_conflict", "saltychat_active"
    elseif GetResourceState("yaca-voice") == "started" then
        startup_error, startup_error_detail = "voice_conflict", "yaca_active"
    elseif enhanced_game and (voice_enabled == "true" or voice_enabled == "1"
        or mumble_enabled == "true" or mumble_enabled == "1") then
        startup_error, startup_error_detail = "voice_conflict", "teamspeak_native_conflict"
    end
elseif enhanced then
    local voice_enabled = GetConvar("sv_voiceChat", "false")
    local mumble_enabled = GetConvar("sv_mumble", "false")
    if voice_enabled ~= "true" and voice_enabled ~= "1" then
        startup_error = "voice_disabled"
    elseif mumble_enabled == "true" or mumble_enabled == "1" then
        startup_error = "mumble_enabled"
    elseif not CreateVoiceChannel or not DeleteVoiceChannel or not AddPlayerToVoiceChannel
        or not RemovePlayerFromVoiceChannel or not SetPlayerMutedInVoiceChannel or not SetPlayerVoiceProximityRange then
        startup_error = "artifact_unsupported"
    end
end

if startup_error then
    print(("[sky_voice] Voice initialization blocked: %s. See the installation README."):format(startup_error_detail or startup_error))
else
    if not teamspeak then
        local bitrate = math.tointeger(Config.VoiceBitrate)
        if bitrate and bitrate >= 16000 and bitrate <= 128000 then
            SetConvarReplicated("voice_inBitrate", tostring(bitrate))
        elseif Config.VoiceBitrate ~= nil and Config.VoiceBitrate ~= false then
            print("[sky_voice] Config.VoiceBitrate must be an integer from 16000 to 128000, or false.")
        end
    end
    print(("[sky_voice] Using the %s voice backend."):format(backend))
end

function VoiceServer.ConnectedPlayer(value)
    local player_src = math.tointeger(value)
    if player_src and player_src > 0 and GetPlayerName(player_src) then
        return player_src
    end
end

function VoiceServer.ProximityDistance(player, mode)
    local megaphone = player.megaphone
    return player.proximity_override or (megaphone and megaphone.distance) or VoiceRanges.modes[mode or player.mode].distance
end

function VoiceServer.ApplyProximity(player, mode, bucket)
    if not enhanced then return true end
    return EnhancedVoice.SetProximity(
        player, bucket or GetPlayerRoutingBucket(player.source), VoiceServer.ProximityDistance(player, mode)
    )
end

function VoiceServer.StartupError()
    return startup_error
end

local function set_radio_receive(player, slot, enabled)
    if enhanced then return EnhancedVoice.SetRadioReceive(player, slot, enabled) end
    if not teamspeak then return "unsupported_backend" end
    if (slot ~= "radio" and slot ~= "secondary_radio") or type(enabled) ~= "boolean" then return "invalid_setting" end
    player[slot .. "_deaf"] = not enabled
end

local function snapshot(player)
    local mode = player and player.mode or VoiceRanges.default_mode
    local mute = player and player.mute_info
    local megaphone = player and player.megaphone
    local radio_receive
    if player and (teamspeak or (enhanced and EnhancedVoice.radio_receive_supported)) then
        radio_receive = { radio = not player.radio_deaf, secondary_radio = not player.secondary_radio_deaf }
    end
    return {
        backend = backend,
        teamspeak_connected = teamspeak and player and player.teamspeak_id ~= nil or nil,
        teamspeak_legacy = teamspeak and not enhanced_game or nil,
        call_speaker = player and player.call_speaker == true or nil,
        mode = mode,
        mode_name = VoiceRanges.modes[mode].name,
        radio = player and player.radio and player.radio.id or 0,
        secondary_radio = player and player.secondary_radio and player.secondary_radio.id or 0,
        radio_receive = radio_receive,
        call = player and player.call and player.call.id or 0,
        call_muted = player and player.call and player.call.members[player.source] == false or false,
        transmitting = player and player.transmitting or false,
        secondary_transmitting = teamspeak and player and player.secondary_transmitting == true or nil,
        muted = player and player.muted or false,
        mute_duration = mute and mute.duration,
        mute_reason = mute and mute.reason,
        megaphone = megaphone and (megaphone.name or "custom"),
        megaphone_station = megaphone and megaphone.station,
        interactive_station = megaphone and megaphone.owner == resource and megaphone.station or nil,
        bucket = player and player.bucket,
        proximity_ready = player and player.proximity_ready,
        proximity_overridden = player and player.proximity_override ~= nil or false,
        distance = player and VoiceServer.ProximityDistance(player) or VoiceRanges.modes[mode].distance,
        error = startup_error,
        error_detail = startup_error_detail
    }
end

function VoiceServer.Publish(player, request_id, failure)
    local state = snapshot(player)
    VoiceServer.PublishPma(player, state)
    state.pma_transmitting = player.pma_transmitting
    TriggerClientEvent("sky_voice:state", player.source, state, request_id, failure)
end

function VoiceServer.GetOrJoin(player_src, preferred_mode)
    if startup_error then return nil, startup_error end
    if players[player_src] then return players[player_src] end

    local mode = VoiceRanges.mode_indices[preferred_mode] or math.tointeger(preferred_mode)
    if not VoiceRanges.modes[mode] then
        mode = VoiceRanges.default_mode
    end

    local bucket = GetPlayerRoutingBucket(player_src)
    local player = { source = player_src, mode = mode, bucket = bucket, transmitting = false, muted = false }
    local ok, failure = VoiceServer.ApplyProximity(player, nil, bucket)
    if not ok then return nil, failure end

    players[player_src] = player
    return player
end

function VoiceServer.RequestChannel(player, kind, value, request_id)
    local failure
    if kind == "radio" then
        failure = VoiceServer.JoinRadio(player, tonumber(value), false)
    else
        failure = VoiceServer.RequestCall(player, value)
    end

    -- A radio access or naming callback can yield before the reply.
    if players[player.source] ~= player then return end
    if kind == "radio" and failure then
        TriggerClientEvent("pma-voice:radioChangeRejected", player.source)
    end
    if request_id or not failure then VoiceServer.Publish(player, request_id, failure) end
    if not failure then VoiceChannels.SendRoster(player, kind) end
end

local function set_mode(player, mode)
    local ok, failure = VoiceServer.ApplyProximity(player, mode)
    if not ok then return failure end
    player.mode = mode
end

RegisterNetEvent("sky_voice:ready", function(preferred_mode, radio_receive)
    local player_src = VoiceServer.ConnectedPlayer(source)
    if not player_src then return end
    local player, failure = VoiceServer.GetOrJoin(player_src, preferred_mode)
    if not player then
        local state = snapshot(nil)
        state.error = failure
        TriggerClientEvent("sky_voice:state", player_src, state)
        return
    end

    local now = GetGameTimer()
    if player.last_sync and now - player.last_sync < 500 then return end
    if not player.last_sync then
        local mode = VoiceRanges.mode_indices[preferred_mode] or math.tointeger(preferred_mode)
        if VoiceRanges.modes[mode] and mode ~= player.mode then set_mode(player, mode) end
        if (enhanced or teamspeak) and type(radio_receive) == "table" then
            set_radio_receive(player, "radio", radio_receive.radio)
            set_radio_receive(player, "secondary_radio", radio_receive.secondary_radio)
        end
    end
    player.last_sync = now
    TriggerClientEvent("sky_voice:profile", player_src, VoiceSettings)
    VoiceServer.Publish(player)
    VoiceChannels.SendRoster(player, "radio")
    VoiceChannels.SendRoster(player, "secondary_radio")
    VoiceChannels.SendRoster(player, "call")
end)

RegisterNetEvent("sky_voice:settings", function(request_id, kind, value)
    local player = players[tonumber(source)]
    if not player or type(request_id) ~= "number" then return end

    local now = GetGameTimer()
    if player.last_setting and now - player.last_setting < 200 then
        VoiceServer.Publish(player, request_id, "slow_down")
        return
    end
    player.last_setting = now

    if kind == "radio" or kind == "call" then
        VoiceServer.RequestChannel(player, kind, value, request_id)
        return
    end

    if kind == "mode" then
        local choice = math.tointeger(value)
        if VoiceRanges.modes[choice] then
            VoiceServer.Publish(player, request_id, set_mode(player, choice))
            return
        end
    end
    if kind == "radio_receive" and type(value) == "table" then
        VoiceServer.Publish(player, request_id, set_radio_receive(player, value.slot, value.enabled))
        return
    end
    VoiceServer.Publish(player, request_id, "invalid_setting")
end)

exports("getPlayerVoiceState", function(value)
    local player = players[math.tointeger(value)]
    if player then return snapshot(player) end
end)

if not startup_error then
    AddEventHandler("onPlayerBucketChange", function(value, bucket)
        local src = tonumber(value)
        local player = players[src]
        if not player then return end

        local changed = player.bucket ~= bucket
        local was_ready = player.proximity_ready
        player.bucket = bucket
        if VoiceServer.ReleaseMegaphoneOnBucketChange(player, bucket) then return end

        if enhanced then
            local ok, failure = VoiceServer.ApplyProximity(player, nil, bucket)
            if not ok then
                print(("[sky_voice] Could not update proximity for player %d in bucket %d (%s)."):format(src, bucket, failure))
            end
        end
        if changed or player.proximity_ready ~= was_ready then VoiceServer.Publish(player) end
    end)
end

AddEventHandler("playerDropped", function()
    local player_src = tonumber(source)
    local player = players[player_src]
    if not player then return end
    if teamspeak then VoiceTeamSpeak.Remove(player) end
    VoiceServer.LeaveSecondaryRadio(player)
    VoiceChannels.Move(player, "radio", nil, 0)
    VoiceChannels.Move(player, "call", nil, 0)
    if enhanced then EnhancedVoice.LeaveProximity(player_src) end
    players[player_src] = nil
end)

AddEventHandler("onResourceStop", function(name)
    if name == resource and enhanced and not startup_error then
        EnhancedVoice.Stop()
    end
end)
