local resource = GetCurrentResourceName()
local enhanced_game = GetConvar("gamename", "gta5") == "gta5enhanced"
local provider = Config.Provider or "native"
local teamspeak = provider == "teamspeak"
local enhanced = enhanced_game and not teamspeak
local backend = teamspeak and "teamspeak" or (enhanced and "enhanced" or "legacy")
local players = {}
local startup_error, startup_error_detail

VoiceServer = { players = players, enhanced = enhanced, teamspeak = teamspeak, legacy = backend == "legacy" }

if provider ~= "native" and not teamspeak then
    startup_error = "invalid_setting"
elseif IsOriginalVoiceResourceStarted("pma-voice") then
    startup_error = "voice_conflict"
elseif IsOriginalVoiceResourceStarted("saltychat") then
    startup_error, startup_error_detail = "voice_conflict", "saltychat_active"
elseif IsOriginalVoiceResourceStarted("yaca-voice") then
    startup_error, startup_error_detail = "voice_conflict", "yaca_active"
elseif teamspeak then
    local voice_enabled = GetConvar("sv_voiceChat", "false")
    local mumble_enabled = GetConvar("sv_mumble", "false")
    if enhanced_game and (voice_enabled == "true" or voice_enabled == "1"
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
    if enhanced then LoadVoiceModule("server/module/enhanced.lua") end
    if teamspeak then
        VoiceServer.teamspeak_error = "not_ready"
    else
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
    local amplified_distance = megaphone and not megaphone.speaker_group and megaphone.distance
    return player.proximity_override or amplified_distance or VoiceRanges.modes[mode or player.mode].distance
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

local function snapshot(player)
    local mode = player and player.mode or VoiceRanges.default_mode
    local mute = player and player.mute_info
    local megaphone = player and player.megaphone
    return {
        backend = backend,
        teamspeak_connected = teamspeak and player and player.teamspeak_id ~= nil or nil,
        teamspeak_legacy = teamspeak and not enhanced_game or nil,
        teamspeak_error = VoiceServer.teamspeak_error,
        call_speaker = player and player.call_speaker == true or nil,
        radio_speaker = player and player.radio_speaker == true or nil,
        mode = mode,
        mode_name = VoiceRanges.modes[mode].name,
        radio = player and player.radio and player.radio.id or 0,
        secondary_radio = player and player.secondary_radio and player.secondary_radio.id or 0,
        radio_frequency = player and player.radio and player.radio.frequency,
        secondary_radio_frequency = player and player.secondary_radio and player.secondary_radio.frequency,
        call = player and player.call and player.call.id or 0,
        call_muted = player and player.call and player.call.members[player.source] == false or false,
        transmitting = player and player.transmitting or false,
        pma_transmitting = player and player.pma_transmitting,
        secondary_transmitting = player and player.secondary_transmitting == true or false,
        dead = player and player.dead or false,
        death_voice = player and player.death_voice,
        deafened = player and player.deafened or false,
        muted = player and player.muted or false,
        mute_duration = mute and mute.duration,
        mute_reason = mute and mute.reason,
        megaphone = megaphone and (megaphone.name or "custom"),
        megaphone_effect = megaphone and megaphone.effect,
        megaphone_station = megaphone and megaphone.station,
        interactive_station = megaphone and megaphone.owner == resource and megaphone.station or nil,
        bucket = player and player.bucket,
        proximity_generation = player and player.proximity_generation,
        proximity_request = player and player.proximity_room_request,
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
    TriggerClientEvent("sky_voice:state", player.source, state, request_id, failure)
    VoiceServer.PublishCompatibility(player, state)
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
    if enhanced and Config.InteriorVoice and Config.InteriorVoice.Enhanced == true then player.proximity_generation = 0 end
    local ok, failure = VoiceServer.ApplyProximity(player, nil, bucket)
    if not ok then return nil, failure end

    players[player_src] = player
    if VoiceServer.RefreshDeathState then VoiceServer.RefreshDeathState(player, true) end
    return player
end

function VoiceServer.RequestChannel(player, kind, value, request_id)
    local failure
    if kind == "radio" or kind == "secondary_radio" then
        failure = VoiceServer.JoinRadio(player, tonumber(value), kind == "secondary_radio")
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

RegisterNetEvent("sky_voice:ready", function(preferred_mode)
    local player_src = VoiceServer.ConnectedPlayer(source)
    if not player_src then return end
    local player, failure = VoiceServer.GetOrJoin(player_src, preferred_mode)
    if not player then
        local state = snapshot(nil)
        state.error = enhanced and failure == "capacity" and "not_ready" or failure
        TriggerClientEvent("sky_voice:state", player_src, state)
        return
    end

    local now = GetGameTimer()
    if player.last_sync and now - player.last_sync < 500 then return end
    if not player.last_sync then
        local mode = VoiceRanges.mode_indices[preferred_mode] or math.tointeger(preferred_mode)
        if VoiceRanges.modes[mode] and mode ~= player.mode then set_mode(player, mode) end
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

    if kind == "radio" or kind == "secondary_radio" or kind == "call" then
        VoiceServer.RequestChannel(player, kind, value, request_id)
        return
    end

    if kind == "radio_speaker" and type(value) == "boolean" then
        local handler = VoiceServer.SetPlayerRadioSpeaker
        local failure = "unsupported_backend"
        if handler then
            local ok, reason = handler(player.source, value)
            if ok then failure = nil else failure = reason end
        end
        VoiceServer.Publish(player, request_id, failure)
        return
    end

    if kind == "mode" then
        local choice = math.tointeger(value)
        if VoiceRanges.modes[choice] then
            VoiceServer.Publish(player, request_id, set_mode(player, choice))
            return
        end
    end
    VoiceServer.Publish(player, request_id, "invalid_setting")
end)

exports("getCapabilities", function()
    return VoiceCapabilities.Read(backend, startup_error or VoiceServer.teamspeak_error)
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
        player.bucket = bucket
        if changed and player.proximity_generation then
            -- The same ped may enter another bucket without moving or changing rooms.
            player.proximity_generation = player.proximity_generation + 1
            player.proximity_room, player.proximity_room_request = nil, nil
            player.last_proximity_room_report = nil
        end
        if VoiceServer.ReleaseMegaphoneOnBucketChange(player, bucket) then return end

        if enhanced then
            local ok, failure = VoiceServer.ApplyProximity(player, nil, bucket)
            if not ok then
                print(("[sky_voice] Could not update proximity for player %d in bucket %d (%s)."):format(src, bucket, failure))
            end
        end
        if changed then VoiceServer.Publish(player) end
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
    VoiceServer.PublishCompatibility(player, snapshot(player))
    if enhanced then EnhancedVoice.LeaveProximity(player_src) end
    players[player_src] = nil
end)
