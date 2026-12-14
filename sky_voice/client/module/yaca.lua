local enabled = not IsOriginalVoiceResourceStarted("yaca-voice")
local names = { "radio", "secondary_radio" }
local indices = { radio = 1, secondary_radio = 2 }
local active = 1
local secondary = 2
local reading = {}
local published = {}
local range_change_allowed = true
local max_range
local ready_state = "NOT_CONNECTED"
local teamspeak_uid
local compatibility_megaphone = true
local stereo_names = { left = "MONO_LEFT", right = "MONO_RIGHT", center = "STEREO" }
local stereo_outputs = { MONO_LEFT = "left", MONO_RIGHT = "right", STEREO = "center" }
local stereo_next = { STEREO = "MONO_LEFT", MONO_LEFT = "MONO_RIGHT", MONO_RIGHT = "STEREO" }

local function emit(event, ...)
    if enabled then TriggerEvent("yaca:external:" .. event, ...) end
end

local function publish(event, value)
    if published[event] == value then return end
    published[event] = value
    emit(event, value)
end

local function slot(channel)
    return names[channel == nil and active or math.tointeger(channel)]
end

local function local_range()
    local state = LocalPlayer.state.proximity
    return state and state.distance or 0
end

local function get_range(server_id)
    if server_id == nil or tonumber(server_id) == GetPlayerServerId(PlayerId()) then return local_range() end
    local id = math.tointeger(server_id)
    local state = id and Player(id).state.proximity
    return state and state.distance or 0
end

local function ranges()
    local list = {}
    for i, mode in ipairs(VoiceClient.local_modes or VoiceRanges.modes) do list[i] = mode.distance end
    return list
end

local function select_range(value, relative)
    if not range_change_allowed or type(value) ~= (relative and "boolean" or "number") then return end
    local state = VoiceClient.state
    if not state or state.error then return end
    local modes = VoiceClient.local_modes or VoiceRanges.modes
    if relative then
        local index = VoiceClient.local_mode_index or state.mode
        local next_index = math.max(1, math.min(#modes, index + (value and 1 or -1)))
        if not max_range or modes[next_index].distance <= max_range then VoiceClient.SelectMode(next_index) end
        return
    end
    for index, mode in ipairs(modes) do
        if mode.distance == value and (not max_range or value <= max_range) then
            VoiceClient.SelectMode(index)
            return
        end
    end
end

local function update_reading(snapshot)
    reading = snapshot
    ready_state = snapshot.ready and "IN_INGAME_CHANNEL" or "NOT_CONNECTED"
    publish("pluginStateChanged", ready_state)
    publish("isTalking", snapshot.talking == true)
    publish("muteStateChanged", snapshot.mic_muted == true)
    publish("microphoneMuteStateChanged", snapshot.mic_muted == true)
    publish("microphoneDisabledStateChanged", snapshot.mic_enabled == false)
    publish("soundMuteStateChanged", snapshot.voice_enabled == false or snapshot.volume == 0)
    publish("soundDisabledStateChanged", snapshot.voice_enabled == false)
end

local function update_channels()
    local state = VoiceClient.state
    if not state or state.error then
        VoiceClient.ObserveVoice("yaca")
        update_reading({})
        return
    end
    if enabled then VoiceClient.ObserveVoice("yaca", update_reading) end
    for index, kind in ipairs(names) do
        local frequency = VoiceClient.CompatibilityRadioFrequency(kind)
        if published[kind] ~= frequency then
            published[kind] = frequency
            emit("setRadioFrequency", index, frequency)
        end
        local transmitting = state[index == 1 and "transmitting" or "secondary_transmitting"] == true
        local ptt = kind .. "_transmitting"
        if published[ptt] ~= transmitting then
            published[ptt] = transmitting
            emit("isRadioTalking", transmitting, index)
        end
    end
    publish("megaphoneState", state.megaphone ~= nil)
    publish("microphoneState", state.megaphone_station ~= nil)
end

local function unsupported_radio_mute()
    return false, "unsupported_backend"
end

local function volume(kind)
    if not kind then return 0 end
    local state = VoiceClient.state
    if state and state.backend == "legacy" then kind = "radio" end
    return (VoiceClient.volumes[kind] or 0) / 100
end

local function set_volume(channel, value)
    local kind = slot(channel)
    if not kind or type(value) ~= "number" or value ~= value then return false end
    local state = VoiceClient.state
    local target = state and state.backend == "legacy" and "radio" or kind
    local ok = VoiceClient.SetVolume(target, math.max(0, math.min(1, value)) * 100)
    if ok then emit("setRadioVolume", indices[kind], volume(kind)) end
    return ok
end

local function set_stereo(channel, stereo)
    local kind = slot(channel)
    if not kind or not stereo_outputs[stereo] then return false end
    local ok = VoiceClient.SetPlaybackOutput(kind, stereo_outputs[stereo])
    if ok then emit("setRadioChannelStereo", indices[kind], stereo) end
    return ok
end

local function get_stereo(channel)
    return stereo_names[VoiceClient.GetPlaybackOutput(slot(channel))] or "STEREO"
end

local function request_megaphone(state)
    if type(state) ~= "boolean" or (state and not compatibility_megaphone) then return false end
    local net_id, class
    if state and VoiceClient.VehicleMegaphoneClass then net_id, class = VoiceClient.VehicleMegaphoneClass() end
    TriggerServerEvent("sky_voice:compatibility:megaphone", state, net_id, class)
    return true
end

local yaca = {
    isEnabled = function() return enabled and VoiceClient.state ~= nil and not VoiceClient.state.error end,
    getVoiceRange = get_range,
    getVoiceRanges = ranges,
    changeVoiceRange = function(increase) return select_range(increase, true) end,
    setVoiceRange = function(distance) return select_range(distance, false) end,
    getVoiceRangeChangeAllowedState = function() return range_change_allowed end,
    setVoiceRangeChangeAllowedState = function(state)
        if type(state) == "boolean" then
            range_change_allowed = state
            VoiceClient.cycle_disabled = not state
        end
    end,
    setMaxVoiceRange = function(distance)
        if distance == -1 then
            max_range = nil
        elseif type(distance) == "number" and distance >= 0.5 and distance <= Config.max_proximity_distance then
            max_range = distance
        end
    end,
    getMaxVoiceRange = function() return max_range or math.max(table.unpack(ranges())) end,
    getPluginState = function() return ready_state end,
    getTeamSpeakUniqueIdentifier = function() return teamspeak_uid end,
    getMicrophoneMuteState = function() return reading.mic_muted == true end,
    getMicrophoneDisabledState = function() return reading.mic_enabled == false end,
    getSoundMuteState = function() return reading.voice_enabled == false or reading.volume == 0 end,
    getSoundDisabledState = function() return reading.voice_enabled == false end,
    isPlayerTalking = function(server_id)
        if server_id == nil or tonumber(server_id) == GetPlayerServerId(PlayerId()) then return reading.talking == true end
        local id = math.tointeger(server_id)
        if not id then return false end
        if Config.Provider == "teamspeak" then return Player(id).state["sky_voice:talking"] == true end
        local player = GetPlayerFromServerId(id)
        return player ~= -1 and not not NetworkIsPlayerTalking(player)
    end,
    enableRadio = function(value)
        if type(value) ~= "boolean" then return false end
        VoiceClient.radio_enabled = value
        if not value then VoiceClient.ReleaseRadio() end
        publish("isRadioEnabled", value)
        return true
    end,
    isRadioEnabled = function() return VoiceClient.radio_enabled == true end,
    changeRadioFrequency = function(frequency) return VoiceClient.SetCompatibleRadio(slot(), frequency) end,
    changeRadioFrequencyRaw = function(channel, frequency) return VoiceClient.SetCompatibleRadio(slot(channel), frequency) end,
    getRadioFrequency = function(channel) return VoiceClient.CompatibilityRadioFrequency(slot(channel)) end,
    getActiveRadioChannel = function() return active end,
    setActiveRadioChannel = function(channel)
        local kind = slot(channel)
        if not kind then return false end
        if active ~= indices[kind] then
            VoiceClient.ReleaseRadio()
            local previous = active
            active = indices[kind]
            VoiceClient.compatible_radio_primary = kind
            if secondary == active then
                secondary = previous
                VoiceClient.compatible_radio_secondary = names[previous]
                emit("changedSecondaryRadioChannel", secondary)
            end
            emit("changedActiveRadioChannel", active)
        end
        return true
    end,
    getSecondaryRadioChannel = function() return secondary end,
    setSecondaryRadioChannel = function(channel)
        local new_slot = math.tointeger(channel)
        if new_slot ~= -1 and (not names[new_slot] or new_slot == active) then return false end
        if secondary ~= new_slot then
            VoiceClient.ReleaseRadio()
            secondary = new_slot
            VoiceClient.compatible_radio_secondary = names[new_slot] or false
            emit("changedSecondaryRadioChannel", secondary)
        end
        return true
    end,
    muteRadioChannel = unsupported_radio_mute,
    muteRadioChannelRaw = unsupported_radio_mute,
    isRadioChannelMuted = function() return false end,
    getRadioChannelVolume = function(channel) return volume(slot(channel)) end,
    changeRadioChannelVolume = function(higher)
        if type(higher) ~= "boolean" then return false end
        return set_volume(active, volume(slot()) + (higher and 0.1 or -0.1))
    end,
    changeRadioChannelVolumeRaw = set_volume,
    changeRadioChannelStereo = function() return set_stereo(active, stereo_next[get_stereo(active)]) end,
    changeRadioChannelStereoRaw = set_stereo,
    getRadioChannelStereo = get_stereo,
    getRadioSignalStrength = function()
        local state = VoiceClient.state
        if not state or state.error or VoiceClient.CompatibilityRadioFrequency(slot()) == "0" then return 0 end
        if state.backend == "teamspeak" then
            local signal = VoiceClient.ReadRadioSignal(slot())
            return signal and (signal.signal or signal.coverage or 0) / 100 or 0
        end
        return 1
    end,
    radioTalkingStart = function(state, channel)
        local kind = slot(channel)
        if kind then VoiceClient.CompatibleRadioTalking(kind, state) end
    end,
    isInCall = function()
        local state = VoiceClient.state
        return state ~= nil and state.call ~= 0
    end,
    getCurrentMegaphoneState = function()
        return VoiceClient.state ~= nil and VoiceClient.state.megaphone ~= nil
    end,
    getCanUseMegaphone = function()
        local config = Config.Megaphone
        if not compatibility_megaphone or not config.Enabled then return false end
        if config.Vehicle and config.Vehicle.Enabled then return true end
        if config.Items == nil then return config.Item ~= nil and config.Item.Enabled == true end
        for _, item in pairs(config.Items) do
            if item.Enabled ~= false then return true end
        end
        return false
    end,
    setCanUseMegaphone = function(state)
        if type(state) ~= "boolean" then return false end
        compatibility_megaphone = state
        if not state then request_megaphone(false) end
        return true
    end,
    useMegaphone = request_megaphone
}

RegisterVoiceAlias("yaca-voice", yaca)
RegisterNetEvent("sky_voice:compatibility:teamspeakIdentity", function(id, uid)
    if source ~= 65535 then return end
    teamspeak_uid = uid
    emit("pluginInitialized", id, uid)
end)
AddEventHandler("sky_voice:teamspeak:connectionChanged", function(connected)
    if not connected then teamspeak_uid = nil end
end)
AddEventHandler("sky_voice:stateChanged", update_channels)
AddEventHandler("sky_voice:compatibility:range", function(distance, index) emit("voiceRangeUpdate", distance, index) end)
AddEventHandler("sky_voice:compatibility:radioPeer", function(kind, player, state)
    emit("isRadioReceiving", state, indices[kind], player)
end)
AddEventHandler("onClientResourceStart", function(resource)
    if resource == "yaca-voice" then
        enabled = false
        VoiceClient.ObserveVoice("yaca")
    end
end)
AddEventHandler("onClientResourceStop", function(resource)
    if resource == "yaca-voice" then
        enabled = true
        published = {}
        update_channels()
    end
end)
