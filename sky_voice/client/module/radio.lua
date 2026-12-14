local held = false
local held_by_pma = false
local active_channel
local active_slot
local worker
local radio_active = false
VoiceClient.radio_enabled = true

local function report_activity(active, slot)
    if active == radio_active then return end
    radio_active = active
    TriggerEvent("sky_voice:radioActivity", active, slot)
    TriggerEvent("pma-voice:radioActive", active)
    VoiceClient.PlayMicClick(active)
end

local function set_teamspeak_radio_held(active)
    if Config.Provider == "teamspeak" then
        SendNUIMessage({ action = "sky_voice:teamspeak:radioHeld", active = active })
    end
end

function VoiceClient.ReleaseRadio(server_stopped)
    if not held then return end
    local slot = active_slot
    held, held_by_pma = false, false
    worker = nil
    active_channel = nil
    active_slot = nil
    set_teamspeak_radio_held(false)
    if not server_stopped then TriggerServerEvent("sky_voice:ptt", false, slot) end
    report_activity(false, slot)
end

local function disabled()
    local state = LocalPlayer.state
    return not VoiceClient.radio_enabled or state.isDead or (state.disableRadio or 0) ~= 0 or IsPlayerDead(PlayerId())
end

local function start_radio(slot, from_pma)
    local state = VoiceClient.state
    if held or VoiceClient.settings_open or VoiceClient.test_open or not state or state.error or state.muted or state[slot] == 0
        or disabled() then return end
    if (state.backend == "legacy" and not LegacyVoice.ready)
        or (state.backend == "teamspeak" and not state.teamspeak_connected) then return end

    held, held_by_pma = true, from_pma == true
    active_slot = slot
    active_channel = state[slot]
    set_teamspeak_radio_held(true)
    if not from_pma then TriggerServerEvent("sky_voice:ptt", true, slot) end
end

function VoiceClient.CompatibleRadioTalking(slot, active)
    if active == true then
        start_radio(slot)
    elseif active == false and active_slot == slot then
        VoiceClient.ReleaseRadio()
    end
end

local function configured_slot(slot)
    if slot == "radio" then return VoiceClient.compatible_radio_primary or slot end
    local configured = VoiceClient.compatible_radio_secondary
    if configured == nil then return slot end
    return configured
end

local function bind_radio(slot, command, key, label)
    local press = "+" .. command
    RegisterCommand(press, function()
        local target = configured_slot(slot)
        if target then start_radio(target) end
    end, false)
    RegisterCommand("-" .. command, function()
        if active_slot == configured_slot(slot) then VoiceClient.ReleaseRadio() end
    end, false)
    RegisterKeyMapping(press, ("Voice · %s (%s)"):format(label, VoiceText.voice_ptt), "keyboard", key)
    return press
end

local radio_commands = {
    radio = bind_radio("radio", Config.Commands.Radio, GetConvar("voice_defaultRadio", Config.radio_key), VoiceText.primary_radio),
    secondary_radio = bind_radio("secondary_radio", Config.Commands.SecondaryRadio or "voice_radio_secondary",
        Config.secondary_radio_key or "", VoiceText.secondary_radio)
}

local function transmitting(state)
    if active_slot == "secondary_radio" then return state.secondary_transmitting end
    return state.transmitting
end

exports("getRadioCommand", function(slot)
    return radio_commands[slot or "radio"]
end)

AddEventHandler("sky_voice:stateChanged", function()
    local state = VoiceClient.state
    -- External PMA scripts can send PTT directly to the server without using our local key.
    if held_by_pma and not state.pma_transmitting then VoiceClient.ReleaseRadio(true) end
    if state.pma_transmitting and not held then
        start_radio("radio", true)
        if not held then TriggerServerEvent("sky_voice:ptt", false, "radio") end
    end
    if held and (state.error or state.muted or state[active_slot] ~= active_channel
        or (state.backend == "teamspeak" and not state.teamspeak_connected)) then
        VoiceClient.ReleaseRadio()
    end
    if worker or not held or not transmitting(state) then return end

    local current = {}
    worker = current
    local slot = active_slot
    report_activity(true, slot)
    CreateThread(function()
        local next_check = 0
        while worker == current and transmitting(VoiceClient.state) do
            local now = GetGameTimer()
            if VoiceClient.settings_open or VoiceClient.test_open or IsPauseMenuActive()
                or (VoiceClient.state.backend == "legacy" and not LegacyVoice.ready)
                or (now >= next_check and disabled()) then
                VoiceClient.ReleaseRadio()
                break
            end
            if now >= next_check then next_check = now + 200 end

            if VoiceClient.state.backend == "teamspeak" then
                Wait(50)
            else
                SetControlNormal(0, 249, 1.0)
                SetControlNormal(1, 249, 1.0)
                SetControlNormal(2, 249, 1.0)
                Wait(0)
            end
        end
        if worker == current then
            worker = nil
            report_activity(false, slot)
        end
    end)
end)

AddEventHandler("onClientResourceStop", function(name)
    if name ~= GetCurrentResourceName() then return end
    VoiceClient.ReleaseRadio()
end)
