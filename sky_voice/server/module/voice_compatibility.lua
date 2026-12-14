local function get_player(src)
    return VoiceServer.players[math.tointeger(src)]
end

local function get_range(src)
    local player = get_player(src)
    return player and VoiceServer.ProximityDistance(player) or 0.0
end

local function set_radio(src, frequency, secondary)
    return VoiceServer.SetPlayerRadio(src, frequency, secondary, true)
end

local function radio_members(frequency)
    local result = {}
    for src in pairs(VoiceServer.GetRadioMembers(frequency, true, true)) do
        result[#result + 1] = src
    end
    table.sort(result)
    return result
end

local radio_request_interval = 160

RegisterNetEvent("sky_voice:compatibility:radio", function(slot, frequency)
    local player = get_player(source)
    if not player or (slot ~= "radio" and slot ~= "secondary_radio") then return end
    local channel = VoiceServer.CompatibleFrequency(frequency)
    if channel == nil then return end

    -- Radios often leave and rejoin in one action. Keep one latest request per slot,
    -- including while the previous channel's access check yields.
    local key = slot .. "_compatibility_request"
    local request = player[key]
    if not request then
        request = {}
        player[key] = request
    end
    request.pending = channel
    if request.worker then return end
    request.worker = coroutine.running()
    while request.pending ~= nil do
        local delay = request.last and radio_request_interval - (GetGameTimer() - request.last) or 0
        if delay > 0 then Wait(delay) end
        if get_player(player.source) ~= player or request.pending == nil then break end
        local next_channel = request.pending
        request.pending = nil
        request.last = GetGameTimer()
        set_radio(player.source, next_channel, slot == "secondary_radio")
    end
    request.worker = nil
end)

local function set_radio_speaker(src, enabled)
    local handler = VoiceServer.SetPlayerRadioSpeaker
    if not handler then return false, "unsupported_backend" end
    return handler(src, enabled)
end

local function is_alive(src)
    local player = get_player(src)
    return player ~= nil and VoiceServer.ReadCompatibleAlive(player)
end

local function set_alive(src, alive)
    return VoiceServer.SetCompatibleAlive(src, alive, GetInvokingResource())
end

local function set_phone_speaker(src, enabled)
    return VoiceServer.SetOwnedCallSpeaker(src, enabled, GetInvokingResource())
end

local function set_towers(towers, required_distance)
    local handler = VoiceServer.SetCompatibleRadioTowers
    if not handler then return false, "unsupported_backend" end
    return handler(towers, required_distance)
end

local slots = { "radio", "secondary_radio" }

function VoiceServer.PublishCompatibility(player, state)
    local changed = {}
    local previous = player.compatibility_state
    if not previous then
        previous = {}
        player.compatibility_state = previous
    end
    for channel, slot in ipairs(slots) do
        local frequency = state[slot .. "_frequency"] or tostring(state[slot])
        local old_frequency = previous[slot] or "0"
        previous[slot] = frequency
        if old_frequency ~= frequency then
            -- An external reassignment supersedes older client requests, even if
            -- the player returns to the original room before the delay expires.
            local request = player[slot .. "_compatibility_request"]
            if request and request.worker ~= coroutine.running() then request.pending = nil end
            changed[#changed + 1] = { "changedRadioFrequency", channel, frequency }
        end
    end
    local megaphone = state.megaphone ~= nil
    local speaker = state.call_speaker == true
    local was_megaphone, was_speaker = previous.megaphone == true, previous.speaker == true
    previous.megaphone, previous.speaker = megaphone, speaker
    for _, event in ipairs(changed) do
        TriggerEvent("yaca:external:" .. event[1], player.source, event[2], event[3])
    end
    if megaphone ~= was_megaphone then TriggerEvent("yaca:external:changeMegaphoneState", player.source, megaphone) end
    if speaker ~= was_speaker then TriggerEvent("yaca:external:phoneSpeaker", player.source, speaker) end
end

local function salty_group(joining, key, first, ...)
    local players = type(first) == "table" and first or { first, ... }
    return VoiceServer.SetCompatibleCall(GetInvokingResource(), VoiceServer.CompatibleCallKey("salty-group", key), joining, players)
end

local salty = {
    GetPlayerAlive = is_alive,
    SetPlayerAlive = set_alive,
    GetPlayerVoiceRange = get_range,
    SetPlayerVoiceRange = VoiceServer.SetProximityOverride,
    GetPlayersInRadioChannel = radio_members,
    SetPlayerRadioChannel = function(src, frequency, primary) return set_radio(src, frequency, primary == false) end,
    RemovePlayerRadioChannel = function(src, frequency)
        local player = get_player(src)
        local channel = VoiceServer.CompatibleFrequency(frequency)
        if not player or channel == nil then return false end
        if player.radio and tostring(channel) == VoiceServer.RadioFrequency(player.radio) then
            return set_radio(src, 0, false)
        elseif player.secondary_radio and tostring(channel) == VoiceServer.RadioFrequency(player.secondary_radio) then
            return set_radio(src, 0, true)
        end
        return true
    end,
    SetPlayerRadioSpeaker = set_radio_speaker,
    EstablishCall = function(left, right) return VoiceServer.CompatibleCallPair("salty-pair", left, right, true) end,
    EndCall = function(left, right) return VoiceServer.CompatibleCallPair("salty-pair", left, right, false) end,
    AddPlayerToCall = function(key, src) return salty_group(true, key, src) end,
    AddPlayersToCall = function(...) return salty_group(true, ...) end,
    RemovePlayerFromCall = function(key, src) return salty_group(false, key, src) end,
    RemovePlayersFromCall = function(...) return salty_group(false, ...) end,
    SetPhoneSpeaker = set_phone_speaker,
    SetRadioTowers = function(towers)
        if type(towers) ~= "table" then return false, "invalid_setting" end
        return set_towers(towers, true)
    end
}

local function yaca_call(left, right, enabled, filter)
    local ok, failure, changed = VoiceServer.CompatibleCallPair("yaca", left, right, enabled)
    if changed then TriggerEvent("yaca:external:phoneCall", math.tointeger(left), math.tointeger(right), enabled, filter) end
    return ok, failure
end

local yaca = {
    isEnabled = function() return VoiceServer.StartupError() == nil end,
    connectToVoice = function(src)
        src = VoiceServer.ConnectedPlayer(src)
        local player, reason
        if src then player, reason = VoiceServer.GetOrJoin(src) end
        if not player then return false, reason or "not_ready" end
        VoiceServer.Publish(player)
        return true
    end,
    getPlayerAliveStatus = is_alive,
    setPlayerAliveStatus = set_alive,
    getPlayerIngameName = function(src)
        src = VoiceServer.ConnectedPlayer(src)
        return src and GetPlayerName(src) or ""
    end,
    getPlayerTeamSpeakUniqueIdentifier = function(src)
        local player = get_player(src)
        return player and player.teamspeak_uid or ""
    end,
    getSecuredRadioFrequencies = VoiceServer.GetCompatibleSecuredFrequencies,
    setSecuredRadioFrequency = VoiceServer.SetCompatibleSecuredFrequency,
    getPermittedRadioFrequencies = VoiceServer.GetCompatiblePermittedFrequencies,
    setPermitRadioFrequency = VoiceServer.SetCompatiblePermit,
    setRadioTowers = function(towers)
        if type(towers) ~= "table" then return false, "invalid_setting" end
        return set_towers(towers)
    end,
    resetRadioTowers = function() return set_towers(nil) end,
    getRadioTowers = function()
        local handler = VoiceServer.GetCompatibleRadioTowers
        if handler then return handler() end
        return {}
    end,
    getPlayerVoiceRange = get_range,
    setPlayerVoiceRange = VoiceServer.SetProximityOverride,
    getPlayersInRadioFrequency = radio_members,
    setPlayerRadioChannel = function(src, slot, frequency)
        slot = math.tointeger(slot)
        if slot ~= 1 and slot ~= 2 then return false, "unsupported_channel" end
        return set_radio(src, frequency, slot == 2)
    end,
    callPlayer = function(left, right, enabled) return yaca_call(left, right, enabled, "PHONE") end,
    callPlayerOldEffect = function(left, right, enabled) return yaca_call(left, right, enabled, "PHONE_HISTORICAL") end,
    muteOnPhone = function(src, muted) return VoiceServer.SetOwnedCallMuted(src, muted, GetInvokingResource()) end,
    enablePhoneSpeaker = set_phone_speaker,
    isPlayerInCall = function(src)
        local peers, active = VoiceServer.CompatibleCallPeers(src)
        return { active, peers }
    end
}

RegisterVoiceAlias("saltychat", salty)
RegisterVoiceAlias("yaca-voice", yaca)
