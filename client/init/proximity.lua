LegacyVoice = { ready = false, muted = {}, effects = {}, custom_effects = {} }

local target = 1
local own_channel
local own_player
local previous_range
local send_range = VoiceRanges.modes[VoiceRanges.default_mode].distance
local receive_range = math.max(VoiceRanges.max_mode_distance, VoiceRanges.max_megaphone_distance)
local enabled = false
local transmitting = false
local nearby = {}
local direct = {}
local overrides = {}
local effects = {}
local listeners = {}
local rosters = { radio = {}, call = {} }
local radio_talkers = {}
local volume = { radio = 0.6, call = 0.8 }
local proximity_scan = 0

local function update_nearby()
    proximity_scan = proximity_scan + 1
    local scan = proximity_scan
    local next_nearby = { [own_channel] = true }
    local next_listeners = {}
    local filter = LegacyVoice.filter
    local listen_all = LegacyVoice.listen_all
    local ped = not LegacyVoice.channel and not LocalPlayer.state.disableProximity and PlayerPedId()
    if ped and DoesEntityExist(ped) then
        local position = not filter and GetEntityCoords(ped)
        for _, player in ipairs(GetActivePlayers()) do
            local other_ped = GetPlayerPed(player)
            if other_ped ~= ped and DoesEntityExist(other_ped) then
                local allowed
                if filter then
                    local ok, result = pcall(filter, player)
                    allowed = ok and result
                else
                    allowed = #(position - GetEntityCoords(other_ped)) <= send_range
                end
                if allowed or listen_all then
                    local player_src = GetPlayerServerId(player)
                    if player_src > 0 and MumbleGetVoiceChannelFromServerId(player_src) == player_src then
                        if allowed then next_nearby[player_src] = true end
                        if listen_all then next_listeners[player_src] = true end
                    end
                end
            end
        end
    end
    if scan ~= proximity_scan or not LegacyVoice.ready
        or filter ~= LegacyVoice.filter or listen_all ~= LegacyVoice.listen_all then return end

    for channel in pairs(next_nearby) do
        if not nearby[channel] then MumbleAddVoiceTargetChannel(target, channel) end
    end
    for channel in pairs(nearby) do
        if not next_nearby[channel] then MumbleRemoveVoiceTargetChannel(target, channel) end
    end
    nearby = next_nearby
    for channel in pairs(next_listeners) do
        if not listeners[channel] then MumbleAddVoiceChannelListen(channel) end
    end
    for channel in pairs(listeners) do
        if not next_listeners[channel] then MumbleRemoveVoiceChannelListen(channel) end
    end
    listeners = next_listeners
end

local function update_remote()
    if not LegacyVoice.ready then return end
    local next_direct = {}
    local next_overrides = {}
    local next_effects = {}

    -- Calls take precedence when a player is also transmitting on the radio.
    for player_src, active in pairs(rosters.call) do
        if player_src ~= own_player and MumbleGetVoiceChannelFromServerId(player_src) ~= -1 then
            next_direct[player_src] = true
            if active then
                next_overrides[player_src] = volume.call
                next_effects[player_src] = LegacyVoice.effects.call
            end
        end
    end
    for player_src, active in pairs(transmitting and rosters.radio or radio_talkers) do
        local receiving = active and next_overrides[player_src] == nil
        if player_src ~= own_player and (transmitting or receiving)
            and (next_direct[player_src] or MumbleGetVoiceChannelFromServerId(player_src) ~= -1) then
            if transmitting then next_direct[player_src] = true end
            if receiving then
                next_overrides[player_src] = volume.radio
                next_effects[player_src] = LegacyVoice.effects.radio
            end
        end
    end
    if not LegacyVoice.channel and next(LegacyVoice.custom_effects) then
        for src in pairs(nearby) do
            if src ~= own_player and next_effects[src] == nil then
                next_effects[src] = LegacyVoice.custom_effects[Player(src).state.submix]
            end
        end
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
        direct = next_direct
    end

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
    overrides = next_overrides
    for player_src, effect in pairs(next_effects) do
        if effects[player_src] ~= effect then MumbleSetSubmixForServerId(player_src, effect) end
    end
    for player_src in pairs(effects) do
        if next_effects[player_src] == nil then MumbleSetSubmixForServerId(player_src, -1) end
    end
    effects = next_effects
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
        nearby, direct = {}, {}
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
    if next(rosters.call) or next(radio_talkers) or (transmitting and next(rosters.radio))
        or next(LegacyVoice.muted) or next(LegacyVoice.custom_effects) then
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
    local max_distance = math.max(VoiceRanges.max_mode_distance, VoiceRanges.max_megaphone_distance, distance)
    local range_changed = send_range ~= distance
    local receive_changed = receive_range ~= max_distance
    local talk_changed = transmitting ~= state.transmitting
    send_range = distance
    receive_range = max_distance
    transmitting = state.transmitting

    if not enabled then
        enabled = true
        CreateThread(function()
            while enabled do
                tick()
                Wait(Config.legacy_interval_ms)
            end
        end)
    elseif LegacyVoice.ready then
        if range_changed then
            MumbleSetTalkerProximity(send_range)
            update_nearby()
        end
        if range_changed or receive_changed then MumbleSetAudioOutputDistance(receive_range) end
        if talk_changed then update_remote() end
    end
end

function LegacyVoice.UpdateAudio(refresh_nearby)
    if refresh_nearby and LegacyVoice.ready then update_nearby() end
    update_remote()
end

function LegacyVoice.SetRoster(kind, members)
    local roster = {}
    local talkers = kind == "radio" and {} or nil
    for player_src, active in pairs(members) do
        local id = tonumber(player_src)
        roster[id] = active
        if talkers and active then talkers[id] = true end
    end
    rosters[kind] = roster
    if talkers then radio_talkers = talkers end
    update_remote()
end

function LegacyVoice.SetMember(kind, player_src, active)
    local members = rosters[kind]
    if members[player_src] == active then return end
    members[player_src] = active
    if kind == "radio" then radio_talkers[player_src] = active and true or nil end
    update_remote()
end

function LegacyVoice.SetVolume(kind, percent)
    local gain = percent / 100
    if volume[kind] == gain then return end
    volume[kind] = gain
    update_remote()
end

function LegacyVoice.Stop()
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
end
