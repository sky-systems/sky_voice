LegacyVoice = { ready = false, muted = {}, effects = {}, custom_effects = {} }

local target = 1
local muted_target = 2
local external_address, external_port
local internal_endpoint
local server_muted = false
local own_channel
local own_player
local previous_range
local send_range = VoiceRanges.modes[VoiceRanges.default_mode].distance
-- A server override can be larger than every preset, even with megaphones disabled.
local function maximum_receive_range(distance)
    return math.max(Config.max_proximity_distance, VoiceRanges.max_mode_distance, VoiceRanges.max_megaphone_distance, distance)
end
local receive_range = maximum_receive_range(send_range)
local enabled = false
local transmitting = false
local call_muted = false
local nearby = {}
local direct = {}
local overrides = {}
local effects = {}
local listeners = {}
local rosters = { radio = {}, call = {} }
local radio_kinds = { "radio", "secondary_radio" }
local radio_talkers = { radio = {}, secondary_radio = {} }
local radio_outputs = {}
local stereo_submixes = {}
local volume = { radio = 0.6, call = 0.8 }
local proximity_scan = 0
local spare_nearby, spare_listeners = {}, {}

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
    if not has_peers and next(nearby) == own_channel and not next(nearby, own_channel) and not next(listeners) then
        return
    end

    -- External filters may yield and overlap another scan.
    local next_nearby, next_listeners = spare_nearby, spare_listeners
    if filter then next_nearby, next_listeners = {}, {} end
    next_nearby[own_channel] = true
    if has_peers then
        local position = not filter and GetEntityCoords(ped)
        local max_squared = send_range * send_range
        for _, player in ipairs(players) do
            local other_ped = GetPlayerPed(player)
            if other_ped ~= ped and DoesEntityExist(other_ped) then
                local allowed
                if filter then
                    local ok, result = pcall(filter, player)
                    allowed = ok and result
                else
                    local other = GetEntityCoords(other_ped)
                    local x, y, z = position.x - other.x, position.y - other.y, position.z - other.z
                    allowed = x * x + y * y + z * z <= max_squared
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
    for channel in pairs(next_listeners) do
        if not listeners[channel] then MumbleAddVoiceChannelListen(channel) end
    end
    for channel in pairs(listeners) do
        if not next_listeners[channel] then MumbleRemoveVoiceChannelListen(channel) end
    end
    if not filter then
        spare_nearby, spare_listeners = nearby, listeners
        clear(spare_nearby)
        clear(spare_listeners)
    end
    nearby, listeners = next_nearby, next_listeners
end

local next_direct, next_overrides, next_effects = {}, {}, {}

local function update_remote()
    if not LegacyVoice.ready then return end
    clear(next_direct)
    clear(next_overrides)
    clear(next_effects)

    -- Calls take precedence when a player is also transmitting on the radio.
    for player_src, active in pairs(rosters.call) do
        if player_src ~= own_player and MumbleGetVoiceChannelFromServerId(player_src) ~= -1 then
            if not call_muted then next_direct[player_src] = true end
            if active then
                next_overrides[player_src] = volume.call
                next_effects[player_src] = LegacyVoice.effects.call
            end
        end
    end
    if transmitting then
        for player_src in pairs(rosters.radio) do
            if player_src ~= own_player and (next_direct[player_src] or MumbleGetVoiceChannelFromServerId(player_src) ~= -1) then
                next_direct[player_src] = true
            end
        end
    end
    for _, kind in ipairs(radio_kinds) do
        local effect = radio_outputs[kind] or LegacyVoice.effects.radio
        for player_src in pairs(radio_talkers[kind]) do
            if player_src ~= own_player and next_overrides[player_src] == nil
                and (next_direct[player_src] or MumbleGetVoiceChannelFromServerId(player_src) ~= -1) then
                next_overrides[player_src] = volume.radio
                next_effects[player_src] = effect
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
        direct, next_direct = next_direct, direct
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
    overrides, next_overrides = next_overrides, overrides
    for player_src, effect in pairs(next_effects) do
        if effects[player_src] ~= effect then MumbleSetSubmixForServerId(player_src, effect) end
    end
    for player_src in pairs(effects) do
        if next_effects[player_src] == nil then MumbleSetSubmixForServerId(player_src, -1) end
    end
    effects, next_effects = next_effects, effects
end

-- The game server's Mumble mute cannot control a separate voice host.
-- Keep reception and the normal routes intact while sending to an empty target.
local function select_target()
    if external_address and server_muted then
        MumbleClearVoiceTarget(muted_target)
        MumbleSetVoiceTarget(muted_target)
    else
        MumbleSetVoiceTarget(target)
    end
end

local function set_server(address, port)
    if address == external_address and port == external_port then return end
    local host, number = address, port
    if not host then
        -- Some Legacy builds fail to reconnect on the documented ("", -1) reset.
        -- Prefer the working Mumble peer, which can differ from the game endpoint.
        local endpoint = internal_endpoint or GetCurrentServerEndpoint()
        if endpoint then host, number = endpoint:match("^(.+):(%d+)$") end
    end
    -- This native can throw on DNS failure. Connection completion is asynchronous.
    if not pcall(MumbleSetServerAddress, host or "", tonumber(number) or -1) then
        print("[sky_voice] Could not change the Mumble server. Check the host and port.")
        return
    end
    external_address, external_port = address, port
    LegacyVoice.ready = false
    proximity_scan = proximity_scan + 1
end

local function read_server()
    local address = GetConvar("voice_externalAddress", ""):match("^%s*(.-)%s*$")
    local value = GetConvar("voice_externalPort", "0"):match("^%s*(.-)%s*$")
    if address == "" and (value == "" or value == "0" or value == "-1") then
        set_server(nil, nil)
        return
    end

    local port = value:match("^%d+$") and tonumber(value)
    if not port or port < 1 or port > 65535 or #address > 253
        or not (address:match("^[%w%.%-]+$") or address:match("^%[[%x%.:]+%]$")) then
        print("[sky_voice] Ignoring invalid voice_externalAddress or voice_externalPort. Use a host and a separate port from 1 to 65535.")
        return
    end
    set_server(address, port)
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
        clear(nearby)
        clear(direct)
        MumbleClearVoiceTarget(target)
        MumbleSetTalkerProximity(send_range)
        MumbleSetAudioOutputDistance(receive_range)
        select_target()
        LegacyVoice.ready = true
        update_nearby()
        update_remote()
        return
    end

    update_nearby()
    if next(rosters.call) or next(radio_talkers.radio) or next(radio_talkers.secondary_radio)
        or (transmitting and next(rosters.radio))
        or next(LegacyVoice.muted) or next(LegacyVoice.custom_effects) then
        update_remote()
    end
end

AddEventHandler("mumbleConnected", function(endpoint)
    if not external_address then internal_endpoint = endpoint end
    if not enabled then return end
    LegacyVoice.ready = false
    clear(overrides)
    clear(effects)
    clear(listeners)
    tick()
end)

function LegacyVoice.Apply(state, distance)
    local max_distance = maximum_receive_range(distance)
    local range_changed = send_range ~= distance
    local receive_changed = receive_range ~= max_distance
    local routes_changed = transmitting ~= state.transmitting or call_muted ~= state.call_muted
    local mute_changed = server_muted ~= state.muted
    server_muted = state.muted
    send_range = distance
    receive_range = max_distance
    transmitting = state.transmitting
    call_muted = state.call_muted

    if not enabled then
        enabled = true
        read_server()
        -- Replicated address and port changes can arrive together. Reconnect once.
        local pending = false
        local function queue_update()
            if pending then return end
            pending = true
            SetTimeout(250, function()
                pending = false
                if enabled then read_server() end
            end)
        end
        AddConvarChangeListener("voice_externalAddress", queue_update)
        AddConvarChangeListener("voice_externalPort", queue_update)
        CreateThread(function()
            while enabled do
                tick()
                Wait(Config.legacy_interval_ms)
            end
        end)
    elseif LegacyVoice.ready then
        if mute_changed and external_address then select_target() end
        if range_changed then
            MumbleSetTalkerProximity(send_range)
            update_nearby()
        end
        if range_changed or receive_changed then MumbleSetAudioOutputDistance(receive_range) end
        if routes_changed then update_remote() end
    end
end

function LegacyVoice.UpdateAudio(refresh_nearby)
    if refresh_nearby and LegacyVoice.ready then update_nearby() end
    update_remote()
end

function LegacyVoice.SetRoster(kind, members)
    local roster = rosters[kind] and {}
    local talkers = radio_talkers[kind] and {}
    for player_src, active in pairs(members) do
        local id = tonumber(player_src)
        if roster then roster[id] = active end
        if talkers and active then talkers[id] = true end
    end
    if roster then rosters[kind] = roster end
    if talkers then radio_talkers[kind] = talkers end
    update_remote()
end

function LegacyVoice.SetMember(kind, player_src, active)
    local members = rosters[kind]
    local talkers = radio_talkers[kind]
    local talking = active and true or nil
    if members then
        if members[player_src] == active then return end
        members[player_src] = active
    elseif not talkers or talkers[player_src] == talking then
        return
    end
    if talkers then talkers[player_src] = talking end
    update_remote()
end

function LegacyVoice.SetVolume(kind, percent)
    local gain = percent / 100
    if volume[kind] == gain then return end
    volume[kind] = gain
    update_remote()
end

function LegacyVoice.SetRadioOutput(kind, side)
    local submix
    if side ~= "center" then
        submix = stereo_submixes[side]
        if not submix then
            submix = CreateAudioSubmix("sky_voice_radio_" .. side)
            if submix < 0 then return false end
            local left = side == "left" and 1.0 or 0.0
            local right = side == "right" and 1.0 or 0.0
            AddAudioSubmixOutput(submix, 1)
            SetAudioSubmixOutputVolumes(submix, 0, left, right, left, right, 0.0, 0.0)
            stereo_submixes[side] = submix
        end
    end
    if radio_outputs[kind] ~= submix then
        radio_outputs[kind] = submix
        update_remote()
    end
    return true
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
    if external_address then set_server(nil, nil) end
end
