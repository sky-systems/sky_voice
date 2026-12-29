local held = false
local held_by_pma = false
local active_channel
local active_slot
local worker
local radio_active = false
local click_suppressors = {}
local active_animation
VoiceClient.radio_enabled = true
VoiceClient.radio_animation = { dict = "random@arrests", clip = "generic_radio_chatter" }
VoiceClient.mic_clicks = GetResourceKvpString("mic_clicks") ~= "false"

-- Radios with their own tones can temporarily replace the voice clicks.
-- Keep the player's saved mic_clicks preference unchanged.
exports("setRadioMicClicksSuppressed", function(suppress)
    local owner = GetInvokingResource()
    if not owner or type(suppress) ~= "boolean" then return false end
    click_suppressors[owner] = suppress or nil
    return true
end)

local function report_activity(active)
    if active == radio_active then return end
    radio_active = active
    TriggerEvent("pma-voice:radioActive", active)
    if VoiceClient.mic_clicks and not next(click_suppressors) then
        local volume = VoiceClient.volumes[active and "click_on" or "click_off"]
        SendNUIMessage({ action = "sky_voice:radioClick", active = active, volume = volume / 100 })
    end
end

local function stop_animation()
    if not active_animation then return end
    local animation = active_animation
    active_animation = nil
    if animation.ped then StopAnimTask(animation.ped, animation.dict, animation.clip, -4.0) end
    RemoveAnimDict(animation.dict)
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
    active_channel = nil
    active_slot = nil
    worker = nil
    stop_animation()
    set_teamspeak_radio_held(false)
    if not server_stopped then TriggerServerEvent("sky_voice:ptt", false, slot) end
    report_activity(false)
end

local function disabled()
    local state = LocalPlayer.state
    return not VoiceClient.radio_enabled or state.isDead or (state.disableRadio or 0) ~= 0 or IsPlayerDead(PlayerId())
end

local function start_radio(slot, from_pma)
    local state = VoiceClient.state
    if held or VoiceClient.settings_open or not state or state.error or state.muted or state[slot] == 0
        or disabled() then return end
    if (state.backend == "legacy" and not LegacyVoice.ready)
        or (state.backend == "teamspeak" and not state.teamspeak_connected) then return end

    held, held_by_pma = true, from_pma
    active_slot = slot
    active_channel = state[slot]
    set_teamspeak_radio_held(true)
    if not from_pma then TriggerServerEvent("sky_voice:ptt", true, slot) end
end

local function bind_radio(slot, command, key, label)
    local press = "+" .. command
    RegisterCommand(press, function() start_radio(slot, false) end, false)
    RegisterCommand("-" .. command, function()
        if active_slot == slot then VoiceClient.ReleaseRadio() end
    end, false)
    RegisterKeyMapping(press, ("Voice · %s (%s)"):format(label, VoiceText.voice_ptt), "keyboard", key)
    return press
end

local controls = Config.Provider == "teamspeak" and Config.TeamSpeak.Controls
local primary = controls and controls.PrimaryRadio
local primary_command = primary and primary.Command or Config.Commands.Radio
local primary_key = primary and primary.Key or Config.radio_key
local radio_command = bind_radio("radio", primary_command, GetConvar("voice_defaultRadio", primary_key), VoiceText.primary_radio)

if controls then
    local secondary = controls.SecondaryRadio
    bind_radio("secondary_radio", secondary.Command, secondary.Key, VoiceText.secondary_radio)
end

local function transmitting(state)
    if active_slot == "secondary_radio" then return state.secondary_transmitting end
    return state.transmitting
end

exports("getRadioCommand", function()
    return radio_command
end)

AddEventHandler("sky_voice:stateChanged", function()
    local state = VoiceClient.state
    if held and (state.error or state.muted or state[active_slot] ~= active_channel
        or (held_by_pma and not state.pma_transmitting)
        or (state.backend == "teamspeak" and not state.teamspeak_connected)) then
        VoiceClient.ReleaseRadio(true)
    end
    -- PMA integrations can start transmission without pressing the mapped key.
    if state.pma_transmitting and not held then
        start_radio("radio", true)
        if not held then TriggerServerEvent("sky_voice:ptt", false, "radio") end
    end
    if worker or not held or not transmitting(state) then return end

    local current = {}
    worker = current
    report_activity(true)
    CreateThread(function()
        if worker ~= current then return end
        local animation = VoiceClient.radio_animation
        local animate = not VoiceClient.radio_anim_disabled and GetConvarInt("voice_enableRadioAnim", 1) == 1
        local next_check = 0
        if animate then
            active_animation = { dict = animation.dict, clip = animation.clip }
            RequestAnimDict(animation.dict)
        end
        while worker == current and transmitting(VoiceClient.state) do
            local now = GetGameTimer()
            if VoiceClient.settings_open or IsPauseMenuActive()
                or (VoiceClient.state.backend == "legacy" and not LegacyVoice.ready)
                or (now >= next_check and disabled()) then
                VoiceClient.ReleaseRadio()
                break
            end
            if now >= next_check then next_check = now + 200 end
            if active_animation and not active_animation.ped and HasAnimDictLoaded(animation.dict) then
                local ped = PlayerPedId()
                active_animation.ped = ped
                TaskPlayAnim(ped, animation.dict, animation.clip, 4.0, -4.0, -1, 49, 0.0, false, false, false)
            end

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
            stop_animation()
            report_activity(false)
        end
    end)
end)

AddEventHandler("onClientResourceStop", function(name)
    click_suppressors[name] = nil
    if name == GetCurrentResourceName() then stop_animation() end
end)
