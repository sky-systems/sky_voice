VoiceText = VoiceLocales[GetConvar("sky_voice_locale", "en")] or VoiceLocales["en"]

local resource = GetCurrentResourceName()
local mode_key = "proximity_mode_name"
local previous_preference = Config.modes[GetResourceKvpInt("proximity_mode")]
local preferred_mode = GetResourceKvpString(mode_key) or (previous_preference and previous_preference.name)
local preferred_radio_receive = {
    radio = GetResourceKvpString("radio_receive") ~= "false",
    secondary_radio = GetResourceKvpString("secondary_radio_receive") ~= "false"
}
local next_request = GetGameTimer()
local pending
local syncing = false
local ready_requested = false
local sync_delays = { 0, 1000, 2000, 4000, 8000 }
local proximity_state

local pma_mode_names = { whisper = "Whisper", normal = "Normal", shout = "Shouting" }
local localized_mode_names = { whisper = VoiceText.whisper, normal = VoiceText.normal, shout = VoiceText.shout }

function VoiceClient.ModeLabel(mode)
    return mode.label or pma_mode_names[mode.name] or mode.name
end

function VoiceClient.RefreshProximity()
    local state = VoiceClient.state
    local index = VoiceClient.local_mode_index or (state and state.mode)
    local modes = VoiceClient.local_modes or VoiceRanges.modes
    local mode = modes[index]
    if not state or state.error or not mode then
        VoiceClient.UpdateRangeHud()
        return
    end

    local distance = state.distance or mode.distance
    if state.backend == "legacy" then
        if not state.megaphone and not state.proximity_overridden then
            distance = LegacyVoice.manual_range or (VoiceClient.local_modes and mode.distance) or distance
        end
        LegacyVoice.Apply(state, distance)
    end
    local overridden = state.proximity_overridden or LegacyVoice.manual_range
    local label = (overridden or state.megaphone) and "Custom" or VoiceClient.ModeLabel(mode)
    if not proximity_state or index ~= proximity_state.index or distance ~= proximity_state.distance
        or label ~= proximity_state.mode then
        local previous = proximity_state
        proximity_state = { index = index, distance = distance, mode = label }
        LocalPlayer.state:set("proximity", proximity_state, true)
        if not previous or index ~= previous.index then TriggerEvent("pma-voice:setTalkingMode", index) end
    end
    local hud_label = mode.label or localized_mode_names[mode.name] or mode.name
    if state.megaphone and not state.proximity_overridden then
        hud_label = state.megaphone == "microphone" and VoiceText.range_hud_microphone or VoiceText.range_hud_megaphone
    elseif overridden then
        hud_label = VoiceText.range_hud_custom
    end
    VoiceClient.UpdateRangeHud(hud_label, distance)
    VoiceClient.PublishSaltyRange(distance, index, modes)
end

function VoiceClient.SelectMode(index, respond)
    if VoiceClient.local_modes then
        if not VoiceClient.local_modes[index] then
            if respond then respond({ ok = false, error = "invalid_setting" }) end
            return
        end
        VoiceClient.local_mode_index = index
        VoiceClient.RefreshProximity()
        TriggerEvent("sky_voice:stateChanged", VoiceClient.state)
        if respond then respond({ ok = true }) end
    else
        VoiceClient.Request("mode", index, respond)
    end
end

function VoiceClient.Request(kind, value, respond)
    local state = VoiceClient.state
    if kind == "admin" and not VoiceClient.admin then
        respond({ ok = false, error = "admin_denied" })
        return
    end
    if kind ~= "admin" and (not state or state.error) then
        if respond then respond({ ok = false, error = state and state.error or "not_ready" }) end
        return
    end
    if pending then
        if respond then respond({ ok = false, error = "slow_down" }) end
        return
    end

    next_request = next_request + 1
    local request = { id = next_request, kind = kind, respond = respond }
    pending = request
    if kind == "admin" then
        TriggerServerEvent("sky_voice:admin:save", request.id, value)
    else
        TriggerServerEvent("sky_voice:settings", request.id, kind, value)
    end
    SetTimeout(3500, function()
        if pending ~= request then return end
        pending = nil
        if respond then respond({ ok = false, error = "timeout" }) end
    end)
end

local function resolve(request_id, failure)
    if not pending or pending.id ~= request_id then return end
    local respond = pending.respond
    pending = nil
    if respond then respond({ ok = failure == nil, error = failure }) end
end

function VoiceClient.IsConnecting(state)
    return not state or state.error == "not_ready" or state.error == "capacity"
end

local function needs_sync()
    local state = VoiceClient.state
    if VoiceClient.IsConnecting(state) then return true end
    -- A phone or radio can publish state before the saved preferences and profile arrive.
    return not state.error and (not ready_requested or VoiceClient.profile_revision == nil)
end

function VoiceClient.Sync()
    if syncing or not needs_sync() then return end
    syncing = true
    CreateThread(function()
        while not NetworkIsPlayerActive(PlayerId()) do Wait(250) end
        for _, delay in ipairs(sync_delays) do
            if delay > 0 then Wait(delay) end
            if not needs_sync() then break end
            ready_requested = true
            TriggerServerEvent("sky_voice:ready", preferred_mode, preferred_radio_receive)
        end
        syncing = false
    end)
end

RegisterNetEvent("sky_voice:state", function(state, request_id, failure)
    if source ~= 65535 then return end
    local previous = VoiceClient.state
    VoiceClient.state = state

    if not state.error then
        if pending and pending.id == request_id and not failure then
            if pending.kind == "mode" then
                preferred_mode = state.mode_name
                SetResourceKvp(mode_key, preferred_mode)
            elseif pending.kind == "radio_receive" and state.radio_receive then
                for slot, enabled in pairs(state.radio_receive) do
                    if preferred_radio_receive[slot] ~= enabled then
                        preferred_radio_receive[slot] = enabled
                        SetResourceKvp(slot .. "_receive", tostring(enabled))
                    end
                end
            end
        end
        if state.backend == "legacy" then
            if previous and previous.radio ~= state.radio then LegacyVoice.SetRoster("radio", {}) end
            if previous and previous.secondary_radio ~= state.secondary_radio then LegacyVoice.SetRoster("secondary_radio", {}) end
            if previous and previous.call ~= state.call then LegacyVoice.SetRoster("call", {}) end
        end
    end

    VoiceClient.RefreshProximity()
    TriggerEvent("sky_voice:stateChanged", state)
    resolve(request_id, failure)
end)

RegisterNetEvent("sky_voice:profile", function(profile)
    if source ~= 65535 then return end
    VoiceClient.profile_revision = profile.revision
    VoiceRanges.SetModes(profile.modes, profile.default_mode)
    local state = VoiceClient.state
    if state and not state.error then
        state.mode = VoiceRanges.mode_indices[state.mode_name] or profile.default_mode
        state.mode_name = VoiceRanges.modes[state.mode].name
        if not state.proximity_overridden and not state.megaphone then state.distance = VoiceRanges.modes[state.mode].distance end
    end
    TriggerEvent("sky_voice:profileChanged")
    VoiceClient.RefreshProximity()
end)

RegisterNetEvent("sky_voice:admin:state", function(state, request_id, failure, read_id)
    if source ~= 65535 then return end
    if read_id ~= nil and read_id ~= VoiceClient.admin_read then return end
    VoiceClient.admin = state
    TriggerEvent("sky_voice:adminChanged", read_id)
    resolve(request_id, failure)
end)

RegisterNetEvent("sky_voice:roster", function(kind, room, members)
    if source ~= 65535 then return end
    local state = VoiceClient.state
    if state and state.backend == "legacy" and state[kind] == room then
        LegacyVoice.SetRoster(kind, members)
    end
end)

RegisterNetEvent("sky_voice:member", function(kind, room, player_src, active)
    if source ~= 65535 then return end
    local state = VoiceClient.state
    if state and state.backend == "legacy" then
        if state[kind] == room then
            LegacyVoice.SetMember(kind, player_src, active)
        elseif kind == "radio" and state.secondary_radio == room then
            LegacyVoice.SetMember("secondary_radio", player_src, active)
        end
    end
end)

local function cycle_mode()
    local state = VoiceClient.state
    if state and not state.error and not VoiceClient.cycle_disabled and not LegacyVoice.override_cycle
        and GetConvarInt("voice_enableProximityCycle", 1) == 1 then
        local index = VoiceClient.local_mode_index or state.mode
        VoiceClient.SelectMode(index % #(VoiceClient.local_modes or VoiceRanges.modes) + 1)
    end
end
RegisterCommand(Config.Commands.Cycle, cycle_mode, false)
RegisterKeyMapping(Config.Commands.Cycle, VoiceText.cycle, "keyboard", GetConvar("voice_defaultCycle", Config.mode_key))

exports("getVoiceState", function()
    if VoiceClient.state then
        local state = {}
        for key, value in pairs(VoiceClient.state) do state[key] = value end
        return state
    end
end)

AddEventHandler("onClientResourceStart", function(name)
    if name ~= resource then return end
    VoiceClient.Sync()
end)

AddEventHandler("onClientResourceStop", function(name)
    if name ~= resource then return end
    LegacyVoice.Stop()
    if pending and pending.respond then pending.respond({ ok = false, error = "not_ready" }) end
    pending = nil
end)
