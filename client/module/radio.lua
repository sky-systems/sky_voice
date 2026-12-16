local held = false
local held_by_pma = false
local active_channel
local worker
local radio_active = false
local active_animation
VoiceClient.radio_enabled = true
VoiceClient.radio_animation = { dict = "random@arrests", clip = "generic_radio_chatter" }
VoiceClient.mic_clicks = GetResourceKvpString("mic_clicks") ~= "false"

local function report_activity(active)
    if active == radio_active then return end
    radio_active = active
    TriggerEvent("pma-voice:radioActive", active)
    if VoiceClient.mic_clicks then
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

function VoiceClient.ReleaseRadio(server_stopped)
    if not held then return end
    held, held_by_pma = false, false
    active_channel = nil
    worker = nil
    stop_animation()
    if not server_stopped then TriggerServerEvent("sky_voice:ptt", false) end
    report_activity(false)
end

local function disabled()
    local state = LocalPlayer.state
    return not VoiceClient.radio_enabled or state.isDead or (state.disableRadio or 0) ~= 0 or IsPlayerDead(PlayerId())
end

local function start_radio(from_pma)
    local state = VoiceClient.state
    if held or VoiceClient.settings_open or not state or state.error or state.muted or state.radio == 0
        or disabled() then return end
    if state.backend == "legacy" and not LegacyVoice.ready then return end

    held, held_by_pma = true, from_pma
    active_channel = state.radio
    if not from_pma then TriggerServerEvent("sky_voice:ptt", true) end
end

local radio_command = "+" .. Config.Commands.Radio
RegisterCommand(radio_command, function() start_radio(false) end, false)
RegisterCommand("-" .. Config.Commands.Radio, function() VoiceClient.ReleaseRadio() end, false)
RegisterKeyMapping(radio_command, VoiceText.push_to_talk, "keyboard", GetConvar("voice_defaultRadio", Config.radio_key))

exports("getRadioCommand", function()
    return radio_command
end)

AddEventHandler("sky_voice:stateChanged", function()
    local state = VoiceClient.state
    if held and (state.error or state.muted or state.radio ~= active_channel or (held_by_pma and not state.pma_transmitting)) then
        VoiceClient.ReleaseRadio(true)
    end
    -- PMA integrations can start transmission without pressing the mapped key.
    if state.pma_transmitting and not held then
        start_radio(true)
        if not held then TriggerServerEvent("sky_voice:ptt", false) end
    end
    if worker or not held or not state.transmitting then return end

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
        while worker == current and VoiceClient.state.transmitting do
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

            -- The game keeps ownership of microphone capture and audio encoding.
            SetControlNormal(0, 249, 1.0)
            SetControlNormal(1, 249, 1.0)
            SetControlNormal(2, 249, 1.0)
            Wait(0)
        end
        if worker == current then
            worker = nil
            stop_animation()
            report_activity(false)
        end
    end)
end)

AddEventHandler("onClientResourceStop", function(name)
    if name == GetCurrentResourceName() then stop_animation() end
end)
