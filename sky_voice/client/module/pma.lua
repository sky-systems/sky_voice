local resource = GetCurrentResourceName()
local caps = {}
local mode_edits = {}
local queued_rooms = {}
local pma_ready = false
local last_call_warning

local function legacy_only(handler)
    return function(...)
        local state = VoiceClient.state
        if not state or state.error then return false, state and state.error or "not_ready" end
        if state.backend ~= "legacy" then return false, "unsupported_backend" end
        return handler(...)
    end
end

local function refresh()
    VoiceClient.RefreshProximity()
    TriggerEvent("sky_voice:localModesChanged")
end

local function valid_range(distance)
    return type(distance) == "number" and distance >= 0.5 and distance <= Config.max_proximity_distance
end

local function rebuild_modes()
    local old_list = VoiceClient.local_modes
    local current = old_list and old_list[VoiceClient.local_mode_index]
    VoiceClient.local_modes = nil
    VoiceClient.local_mode_index = nil
    if #mode_edits > 0 then
        local lookup = {}
        for _, change in ipairs(mode_edits) do lookup[change.label] = change end
        local modes = {}
        for _, mode in ipairs(VoiceRanges.modes) do
            local label = VoiceClient.ModeLabel(mode)
            local change = lookup[label]
            if not change or change.distance then
                modes[#modes + 1] = change and {
                    name = mode.name, label = label, distance = change.distance
                } or mode
            end
            lookup[label] = nil
        end
        for _, change in ipairs(mode_edits) do
            if lookup[change.label] and change.distance then
                modes[#modes + 1] = { name = "pma:" .. change.label, label = change.label, distance = change.distance }
            end
        end
        if #modes > 0 then
            local name = current and current.name or (VoiceClient.state and VoiceClient.state.mode_name)
            local index = 1
            for candidate, mode in ipairs(modes) do
                if mode.name == name then index = candidate break end
            end
            VoiceClient.local_modes = modes
            VoiceClient.local_mode_index = index
        end
    end
    VoiceClient.mode_version = (VoiceClient.mode_version or 0) + 1
    VoiceClient.RefreshProximity()
    TriggerEvent("sky_voice:localModesChanged")
end

local function edit_mode(label, distance)
    if type(label) ~= "string" or #label == 0 or #label > 96 then return false, "invalid_setting" end
    for _, edit in ipairs(mode_edits) do
        if edit.label == label then
            edit.distance = distance
            edit.owner = GetInvokingResource()
            rebuild_modes()
            return true
        end
    end
    if #mode_edits >= Config.max_modes then return false, "capacity" end
    mode_edits[#mode_edits + 1] = { label = label, distance = distance, owner = GetInvokingResource() }
    rebuild_modes()
    return true
end

local function room_request(kind, channel)
    local id = tonumber(channel)
    if not id or not (id >= 0 and id <= 2147483647) then return false, "invalid_setting" end
    local state = VoiceClient.state
    local connecting = VoiceClient.IsConnecting(state)
    if not connecting and state.error then return false, state.error end
    if kind == "call" and id > 0 and not Config.allow_client_calls and (not state or state.call ~= id) then
        local now = GetGameTimer()
        if not last_call_warning or now - last_call_warning >= 10000 or now < last_call_warning then
            last_call_warning = now
            print(("[sky_voice] %s: call_authorization_required (Config.allow_client_calls = false). %s")
                :format(GetInvokingResource() or "phone", VoiceText.errors.call_authorization_required))
        end
        return false, "call_authorization_required"
    end
    if connecting then
        queued_rooms[kind] = id > 0 and { id = id, owner = GetInvokingResource() } or nil
        VoiceClient.Sync()
        return
    end
    TriggerServerEvent(kind == "radio" and "pma-voice:setPlayerRadio" or "pma-voice:setPlayerCall", id)
end

local function set_radio(channel) return room_request("radio", channel) end
local function set_call(channel) return room_request("call", channel) end

local function set_voice_property(key, value)
    local enabled = value == true or value == "true"
    if key == "radioEnabled" then
        VoiceClient.radio_enabled = enabled
        if not enabled then VoiceClient.ReleaseRadio() end
    elseif key == "micClicks" then
        VoiceClient.mic_clicks = enabled
        SetResourceKvp("mic_clicks", tostring(enabled))
    else
        return false, "invalid_setting"
    end
end

local function set_anim_disabled(value)
    VoiceClient.radio_anim_disabled = value == true
    TriggerEvent("pma-voice:toggleRadioAnim", VoiceClient.radio_anim_disabled)
end

local function edit_radio_bit(value, adding)
    local bit = math.tointeger(value)
    if not bit or bit <= 0 or bit > 65535 then return false, "invalid_setting" end
    local state = LocalPlayer.state
    local current = math.tointeger(state.disableRadio) or 0
    local flags = adding and (current | bit) or (current & ~bit)
    state:set("disableRadio", flags, true)
    if flags ~= 0 then VoiceClient.ReleaseRadio() end
end

local handlers = {
    setRadioChannel = set_radio,
    SetRadioChannel = set_radio,
    addPlayerToRadio = set_radio,
    removePlayerFromRadio = function() set_radio(0) end,
    setCallChannel = set_call,
    SetCallChannel = set_call,
    addPlayerToCall = set_call,
    removePlayerFromCall = function() set_call(0) end,
    setVoiceProperty = set_voice_property,
    SetMumbleProperty = set_voice_property,
    SetTokoProperty = set_voice_property,
    toggleRadioAnim = function() set_anim_disabled(not VoiceClient.radio_anim_disabled) end,
    setDisableRadioAnim = set_anim_disabled,
    getRadioAnimState = function() return VoiceClient.radio_anim_disabled == true end,
    setRadioTalkAnim = function(dict, clip)
        if type(dict) ~= "string" or type(clip) ~= "string" or not DoesAnimDictExist(dict) then
            return false, "invalid_setting"
        end
        VoiceClient.radio_animation = { dict = dict, clip = clip }
    end,
    addRadioDisableBit = function(bit) return edit_radio_bit(bit, true) end,
    removeRadioDisableBit = function(bit) return edit_radio_bit(bit, false) end,
    setAllowProximityCycleState = function(value)
        if type(value) ~= "boolean" then return false, "invalid_setting" end
        VoiceClient.cycle_disabled = value
    end,
    toggleMutePlayer = legacy_only(function(src)
        src = math.tointeger(src)
        if not src or src < 1 or src == GetPlayerServerId(PlayerId()) then return false, "invalid_setting" end
        LegacyVoice.muted[src] = not LegacyVoice.muted[src] or nil
        LegacyVoice.UpdateAudio()
    end),
    isPlayerMuted = function(src) return LegacyVoice.muted[math.tointeger(src)] end,
    getMutedPlayers = function()
        local muted = {}
        for src in pairs(LegacyVoice.muted) do muted[src] = true end
        return muted
    end,
    registerCustomSubmix = legacy_only(function(callback)
        local ok, effect = pcall(callback)
        if not ok or type(effect) ~= "table" or type(effect[1]) ~= "string" or not math.tointeger(effect[2]) then
            return false, "invalid_setting"
        end
        LegacyVoice.custom_effects[effect[1]] = math.tointeger(effect[2])
        caps["submix:" .. effect[1]] = GetInvokingResource()
        LegacyVoice.UpdateAudio()
    end),
    setEffectSubmix = legacy_only(function(kind, effect)
        if kind ~= "radio" and kind ~= "call" and LegacyVoice.custom_effects[kind] == nil then
            return false, "invalid_setting"
        end
        local id = math.tointeger(effect)
        if not id or id < -1 then return false, "invalid_setting" end
        if kind == "radio" or kind == "call" then
            LegacyVoice.effects[kind] = id
            caps["effect:" .. kind] = GetInvokingResource()
        else
            LegacyVoice.custom_effects[kind] = id
            caps["submix:" .. kind] = GetInvokingResource()
        end
        LegacyVoice.UpdateAudio()
    end),
    overrideProximityRange = legacy_only(function(range, disable_cycle)
        if type(range) ~= "number" or not (range >= 0.0 and range <= 10000.0) then
            return false, "invalid_setting"
        end
        LegacyVoice.manual_range = range
        LegacyVoice.override_cycle = disable_cycle or nil
        caps.manual_range = GetInvokingResource()
        refresh()
    end),
    clearProximityOverride = legacy_only(function()
        LegacyVoice.manual_range = nil
        LegacyVoice.override_cycle = nil
        caps.manual_range = nil
        refresh()
    end),
    overrideProximityCheck = legacy_only(function(callback)
        if type(callback) ~= "function" and not (type(callback) == "table" and callback.__cfx_functionReference) then
            return false, "invalid_setting"
        end
        LegacyVoice.filter = callback
        caps.filter = GetInvokingResource()
        LegacyVoice.UpdateAudio(true)
    end),
    resetProximityCheck = legacy_only(function()
        LegacyVoice.filter = nil
        caps.filter = nil
        LegacyVoice.UpdateAudio(true)
    end),
    setListenerOverride = legacy_only(function(enabled)
        if type(enabled) ~= "boolean" then return false, "invalid_setting" end
        LegacyVoice.listen_all = enabled or nil
        caps.listen_all = enabled and GetInvokingResource() or nil
        LegacyVoice.UpdateAudio(true)
    end),
    setVoiceState = legacy_only(function(mode, channel)
        local id = math.tointeger(channel)
        if mode == "proximity" then
            LegacyVoice.channel = nil
            caps.channel = nil
        elseif mode == "channel" and id and id >= 0 and id <= 65535 then
            LegacyVoice.channel = id + 65535
            caps.channel = GetInvokingResource()
        else
            return false, "invalid_setting"
        end
    end),
    addVoiceMode = legacy_only(function(distance, label)
        if not valid_range(distance) then return false, "invalid_setting" end
        local ok, failure = edit_mode(label, distance)
        if not ok then return false, failure end
    end),
    removeVoiceMode = legacy_only(function(label)
        local modes = VoiceClient.local_modes or VoiceRanges.modes
        if #modes <= 1 then return false end
        for _, mode in ipairs(modes) do
            if VoiceClient.ModeLabel(mode) == label then return edit_mode(label, nil) end
        end
        return false
    end)
}

for kind, suffix in pairs({ radio = "Radio", call = "Call", click_on = "MicClickOn", click_off = "MicClickOff" }) do
    handlers["set" .. suffix .. "Volume"] = function(value)
        local ok, failure = VoiceClient.SetVolume(kind, value)
        if not ok then return false, failure end
    end
    handlers["get" .. suffix .. "Volume"] = function()
        local state = VoiceClient.state
        local unsupported = state and state.backend == "enhanced" and (kind == "radio" or kind == "call")
        return VoiceClient.volumes[kind], unsupported and "unsupported_backend" or nil
    end
end
RegisterVoiceExports(handlers)

AddEventHandler("pma-voice:settingsCallback", function(callback)
    if type(callback) ~= "function" and not (type(callback) == "table" and callback.__cfx_functionReference) then return end
    local modes = {}
    for index, mode in ipairs(VoiceClient.local_modes or VoiceRanges.modes) do
        modes[index] = { mode.distance, VoiceClient.ModeLabel(mode) }
    end
    callback({ voiceModes = modes })
end)

RegisterCommand(Config.Commands.Volume, function(_, args)
    VoiceClient.SetVolume("radio", args[1])
    VoiceClient.SetVolume("call", args[1])
    if VoiceClient.state and VoiceClient.state.backend == "teamspeak" then
        VoiceClient.SetVolume("secondary_radio", args[1])
    end
end, false)

RegisterCommand(Config.Commands.Intent, legacy_only(function(_, args)
    local intent = args[1]
    if (intent == "speech" or intent == "music") and GetConvarInt("voice_allowSetIntent", 1) == 1 then
        MumbleSetAudioInputIntent(joaat(intent))
        LocalPlayer.state:set("voiceIntent", intent, true)
    end
end), false)

AddEventHandler("sky_voice:profileChanged", function()
    if #mode_edits > 0 then rebuild_modes() end
end)

AddEventHandler("sky_voice:stateChanged", function(state)
    if state.error then return end
    if not pma_ready then
        pma_ready = true
        for kind, volume in pairs(VoiceClient.volumes) do LocalPlayer.state:set(kind, volume, true) end
        TriggerEvent("pma-voice:registerCustomSubmixes")
    end
    for kind, request in pairs(queued_rooms) do
        queued_rooms[kind] = nil
        -- An assignment already confirmed by the server takes priority over an early request.
        if state[kind] == 0 then room_request(kind, request.id) end
    end
end)

AddEventHandler("onClientResourceStop", function(name)
    if name == resource then return end
    for kind, request in pairs(queued_rooms) do
        if request.owner == name then queued_rooms[kind] = nil end
    end
    local changed
    for key, owner in pairs(caps) do
        if owner == name then
            local prefix, slot = key:match("^(%w+):(.+)$")
            if prefix == "effect" then
                LegacyVoice.effects[slot] = nil
            elseif prefix == "submix" then
                LegacyVoice.custom_effects[slot] = nil
            else
                LegacyVoice[key] = nil
                if key == "manual_range" then LegacyVoice.override_cycle = nil end
            end
            caps[key] = nil
            changed = true
        end
    end
    local modes_changed
    for index = #mode_edits, 1, -1 do
        if mode_edits[index].owner == name then
            table.remove(mode_edits, index)
            modes_changed = true
        end
    end
    if changed then
        VoiceClient.RefreshProximity()
        LegacyVoice.UpdateAudio(true)
    end
    if modes_changed then rebuild_modes() end
end)
