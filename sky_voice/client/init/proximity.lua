LegacyVoice = { ready = false, muted = {}, effects = {}, custom_effects = {} }

local resource = GetCurrentResourceName()
local native_audio = VoiceCapabilities.LegacyNativeAudio()
if native_audio then LoadVoiceModule("client/module/legacy_effects.lua") end
local legacy_effects = LegacyVoice.AudioEffects

local target = 1
local own_channel
local own_player
local previous_range
local send_range = VoiceRanges.modes[VoiceRanges.default_mode].distance
local receive_range = math.max(Config.max_proximity_distance, VoiceRanges.max_megaphone_distance, send_range)
local enabled = false
local transmit_slot
local call_muted = false
local nearby = {}
local incoming_nearby = {}
local listening_ped
local direct = {}
local overrides = {}
local effects = {}
local listeners = {}
local rosters = { radio = {}, secondary_radio = {}, call = {} }
local radio_kinds = { "radio", "secondary_radio" }
local radio_talkers = { radio = {}, secondary_radio = {} }
local radio_outputs = {}
local volume = { radio = VoiceClient.volumes.radio / 100, call = VoiceClient.volumes.call / 100 }
local proximity_scan = 0
local next_nearby, next_listeners, next_incoming = {}, {}, {}

local function clear(entries)
    for key in pairs(entries) do entries[key] = nil end
end

local function update_nearby()
    proximity_scan = proximity_scan + 1
    local scan = proximity_scan
    local filter = LegacyVoice.filter
    local listen_all = LegacyVoice.listen_all
    local ped = not LegacyVoice.channel and not LocalPlayer.state.disableProximity and PlayerPedId()
    local players = ped and DoesEntityExist(ped) and GetActivePlayers()
    local has_peers = players and (#players > 1 or (players[1] and GetPlayerPed(players[1]) ~= ped))
    if not has_peers and not next(incoming_nearby) and next(nearby) == own_channel
        and not next(nearby, own_channel) and not next(listeners) then
        return
    end

    -- Compatibility filters may yield. Give those scans their own workspace.
    local scanned, listened, heard = next_nearby, next_listeners, next_incoming
    if filter then scanned, listened, heard = {}, {}, {} end
    scanned[own_channel] = true
    if has_peers then
        local position = (not filter or legacy_effects) and GetEntityCoords(ped)
        local send_squared, receive_squared = send_range * send_range, receive_range * receive_range
        for _, player in ipairs(players) do
            local other_ped = GetPlayerPed(player)
            if other_ped ~= ped and DoesEntityExist(other_ped) then
                local squared
                if position then
                    local other = GetEntityCoords(other_ped)
                    local x, y, z = position.x - other.x, position.y - other.y, position.z - other.z
                    squared = x * x + y * y + z * z
                end
                local in_receive_range = legacy_effects and squared <= receive_squared
                local allowed
                if filter then
                    local ok, result = pcall(filter, player)
                    allowed = ok and result
                else
                    allowed = squared <= send_squared
                end
                if allowed or listen_all or in_receive_range then
                    local player_src = GetPlayerServerId(player)
                    if player_src > 0 and MumbleGetVoiceChannelFromServerId(player_src) == player_src then
                        if allowed then scanned[player_src] = true end
                        if listen_all then listened[player_src] = true end
                        if in_receive_range then heard[player_src] = other_ped end
                    end
                end
            end
        end
    end
    if scan ~= proximity_scan or not LegacyVoice.ready
        or filter ~= LegacyVoice.filter or listen_all ~= LegacyVoice.listen_all then
        if not filter then
            clear(scanned)
            clear(listened)
            clear(heard)
        end
        return
    end

    for channel in pairs(scanned) do
        if not nearby[channel] then MumbleAddVoiceTargetChannel(target, channel) end
    end
    for channel in pairs(nearby) do
        if not scanned[channel] then MumbleRemoveVoiceTargetChannel(target, channel) end
    end
    for channel in pairs(listened) do
        if not listeners[channel] then MumbleAddVoiceChannelListen(channel) end
    end
    for channel in pairs(listeners) do
        if not listened[channel] then MumbleRemoveVoiceChannelListen(channel) end
    end

    if not filter then
        next_nearby, next_listeners, next_incoming = nearby, listeners, incoming_nearby
        clear(next_nearby)
        clear(next_listeners)
        clear(next_incoming)
    end
    nearby, listeners, incoming_nearby, listening_ped = scanned, listened, heard, ped
end

local next_direct, next_overrides, next_effects = {}, {}, {}

local function update_remote()
    if not LegacyVoice.ready then return end

    -- Calls take precedence when a player is also transmitting on the radio.
    for player_src, active in pairs(rosters.call) do
        if player_src ~= own_player and MumbleGetVoiceChannelFromServerId(player_src) ~= -1 then
            if not call_muted then next_direct[player_src] = true end
            if active then
                next_overrides[player_src] = volume.call
                next_effects[player_src] = legacy_effects
                    and legacy_effects.Channel(player_src, "Call", "center", LegacyVoice.effects.call)
                    or LegacyVoice.effects.call
            end
        end
    end
    if transmit_slot then
        for player_src in pairs(rosters[transmit_slot]) do
            if player_src ~= own_player and (next_direct[player_src] or MumbleGetVoiceChannelFromServerId(player_src) ~= -1) then
                next_direct[player_src] = true
            end
        end
    end
    for _, kind in ipairs(radio_kinds) do
        local side = radio_outputs[kind] or "center"
        for player_src in pairs(radio_talkers[kind]) do
            if player_src ~= own_player and next_overrides[player_src] == nil
                and (next_direct[player_src] or MumbleGetVoiceChannelFromServerId(player_src) ~= -1) then
                next_overrides[player_src] = volume.radio
                next_effects[player_src] = legacy_effects
                    and legacy_effects.Channel(player_src, "Radio", side, LegacyVoice.effects.radio)
                    or LegacyVoice.effects.radio
            end
        end
    end
    if legacy_effects and next(incoming_nearby) then
        legacy_effects.Nearby(listening_ped, incoming_nearby, next_overrides, next_effects)
    end
    for src in pairs(LegacyVoice.muted) do
        if next_direct[src] or next_overrides[src] ~= nil or MumbleGetVoiceChannelFromServerId(src) ~= -1 then
            next_overrides[src] = 0.0
        end
    end

    local changed = false
    for player_src in pairs(direct) do
        if not next_direct[player_src] then
            changed = true
            break
        end
    end
    if not changed then
        for player_src in pairs(next_direct) do
            if not direct[player_src] then
                changed = true
                break
            end
        end
    end
    if changed then
        MumbleClearVoiceTargetPlayers(target)
        for player_src in pairs(next_direct) do
            MumbleAddVoiceTargetPlayerByServerId(target, player_src)
        end
        direct, next_direct = next_direct, direct
    end
    clear(next_direct)

    for player_src, gain in pairs(next_overrides) do
        if overrides[player_src] ~= gain then
            MumbleSetVolumeOverrideByServerId(player_src, gain)
        end
    end
    for player_src in pairs(overrides) do
        if next_overrides[player_src] == nil then
            MumbleSetVolumeOverrideByServerId(player_src, -1.0)
        end
    end
    overrides, next_overrides = next_overrides, overrides
    clear(next_overrides)
    for player_src, effect in pairs(next_effects) do
        if effects[player_src] ~= effect then MumbleSetSubmixForServerId(player_src, effect) end
    end
    for player_src in pairs(effects) do
        if next_effects[player_src] == nil then MumbleSetSubmixForServerId(player_src, -1) end
    end
    effects, next_effects = next_effects, effects
    clear(next_effects)
end

local function tick()
    if not MumbleIsConnected() then
        LegacyVoice.ready = false
        return
    end

    local player_src = GetPlayerServerId(PlayerId())
    if player_src < 1 then return end
    local channel = LegacyVoice.channel or player_src
    if MumbleGetVoiceChannelFromServerId(player_src) ~= channel then
        LegacyVoice.ready = false
        MumbleSetVoiceChannel(channel)
        return
    end

    if not LegacyVoice.ready or own_channel ~= channel then
        previous_range = previous_range or MumbleGetTalkerProximity()
        own_channel = channel
        own_player = player_src
        nearby, incoming_nearby, direct = {}, {}, {}
        MumbleClearVoiceTarget(target)
        MumbleSetTalkerProximity(send_range)
        MumbleSetAudioOutputDistance(receive_range)
        LegacyVoice.ready = true
        update_nearby()
        update_remote()
        MumbleSetVoiceTarget(target)
        return
    end

    update_nearby()
    if next(rosters.call) or next(radio_talkers.radio) or next(radio_talkers.secondary_radio)
        or (transmit_slot and next(rosters[transmit_slot]))
        or next(LegacyVoice.muted) or next(effects) or next(incoming_nearby) then
        update_remote()
    end
end

AddEventHandler("mumbleConnected", function()
    if not enabled then return end
    LegacyVoice.ready = false
    overrides, effects, listeners = {}, {}, {}
    tick()
end)

function LegacyVoice.Apply(state, distance)
    local max_distance = math.max(Config.max_proximity_distance, VoiceRanges.max_megaphone_distance, distance)
    local range_changed = send_range ~= distance
    local receive_changed = receive_range ~= max_distance
    local next_slot = state.transmitting and "radio" or (state.secondary_transmitting and "secondary_radio" or nil)
    local routes_changed = transmit_slot ~= next_slot or call_muted ~= state.call_muted
    send_range = distance
    receive_range = max_distance
    transmit_slot = next_slot
    call_muted = state.call_muted

    if not enabled then
        enabled = true
        CreateThread(function()
            while enabled do
                tick()
                Wait(Config.legacy_interval_ms)
            end
        end)
    elseif LegacyVoice.ready then
        if range_changed then MumbleSetTalkerProximity(send_range) end
        if range_changed or receive_changed then
            MumbleSetAudioOutputDistance(receive_range)
            update_nearby()
        end
        if routes_changed or (legacy_effects and (range_changed or receive_changed)) then update_remote() end
    end
end

function LegacyVoice.UpdateAudio(refresh_nearby)
    if refresh_nearby and LegacyVoice.ready then update_nearby() end
    update_remote()
end

function LegacyVoice.SetRoster(kind, members)
    if not rosters[kind] then return end
    local roster = {}
    local talkers = radio_talkers[kind] and {}
    for player_src, active in pairs(members) do
        local id = tonumber(player_src)
        roster[id] = active
        if talkers and active then talkers[id] = true end
    end
    rosters[kind] = roster
    if talkers then radio_talkers[kind] = talkers end
    update_remote()
end

function LegacyVoice.SetMember(kind, player_src, active)
    local members = rosters[kind]
    if not members or members[player_src] == active then return end
    members[player_src] = active
    local talkers = radio_talkers[kind]
    if talkers then talkers[player_src] = active and true or nil end
    update_remote()
end

function LegacyVoice.SetVolume(kind, percent)
    local gain = percent / 100
    if volume[kind] == gain then return end
    volume[kind] = gain
    update_remote()
end

function LegacyVoice.SetRadioOutput(kind, side)
    if side ~= "center" and not (legacy_effects and legacy_effects.GetSubmix("clean", side)) then return false end
    if radio_outputs[kind] ~= side then
        radio_outputs[kind] = side
        update_remote()
    end
    return true
end

RegisterNetEvent("sky_voice:roster", function(kind, room, members)
    if source ~= 65535 then return end
    local state = VoiceClient.state
    if state and not state.error and state[kind] == room then
        LegacyVoice.SetRoster(kind, members)
    end
end)

RegisterNetEvent("sky_voice:member", function(kind, room, player_src, active)
    if source ~= 65535 then return end
    local state = VoiceClient.state
    if not state or state.error then return end
    if state[kind] == room then
        LegacyVoice.SetMember(kind, player_src, active)
    elseif kind == "radio" and state.secondary_radio == room then
        LegacyVoice.SetMember("secondary_radio", player_src, active)
    end
end)

AddEventHandler("onClientResourceStop", function(name)
    if name ~= resource then return end
    enabled = false
    if own_channel and MumbleIsConnected() then
        for player_src in pairs(overrides) do
            MumbleSetVolumeOverrideByServerId(player_src, -1.0)
        end
        for player_src in pairs(effects) do MumbleSetSubmixForServerId(player_src, -1) end
        for channel in pairs(listeners) do MumbleRemoveVoiceChannelListen(channel) end
        MumbleClearVoiceTarget(target)
        MumbleSetVoiceTarget(0)
        MumbleClearVoiceChannel()
        MumbleSetTalkerProximity(previous_range)
    end
    LegacyVoice.ready = false
end)
