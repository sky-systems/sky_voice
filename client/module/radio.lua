local held = false
local active_channel
local active_slot
local worker = false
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

function VoiceClient.ReleaseRadio()
    if not held then return end
    local slot = active_slot
    held = false
    active_channel = nil
    active_slot = nil
    TriggerServerEvent("sky_voice:ptt", false, slot)
    report_activity(false)
end

local function disabled()
    local state = LocalPlayer.state
    return not VoiceClient.radio_enabled or state.isDead or (state.disableRadio or 0) ~= 0 or IsPlayerDead(PlayerId())
end

local function start_radio(slot)
    local state = VoiceClient.state
    if held or VoiceClient.settings_open or not state or state.error or state.muted or state[slot] == 0
        or disabled() then return end
    if (state.backend == "legacy" and not LegacyVoice.ready)
        or (state.backend == "teamspeak" and not state.teamspeak_connected) then return end

    held = true
    active_slot = slot
    active_channel = state[slot]
    TriggerServerEvent("sky_voice:ptt", true, slot)
end

local radio_command = "+" .. Config.Commands.Radio
RegisterCommand(radio_command, function() start_radio("radio") end, false)
RegisterCommand("-" .. Config.Commands.Radio, function()
    if active_slot == "radio" then VoiceClient.ReleaseRadio() end
end, false)
RegisterKeyMapping(radio_command, VoiceText.push_to_talk, "keyboard", GetConvar("voice_defaultRadio", Config.radio_key))

if Config.Provider == "teamspeak" then
    local name = Config.Commands.TeamSpeakSecondaryRadio
    RegisterCommand("+" .. name, function() start_radio("secondary_radio") end, false)
    RegisterCommand("-" .. name, function()
        if active_slot == "secondary_radio" then VoiceClient.ReleaseRadio() end
    end, false)
    RegisterKeyMapping("+" .. name, "Voice · " .. VoiceText.secondary_radio .. " (" .. VoiceText.voice_ptt .. ")",
        "keyboard", Config.TeamSpeak.SecondaryRadioKey)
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
        or (state.backend == "teamspeak" and not state.teamspeak_connected)) then
        VoiceClient.ReleaseRadio()
    end
    if worker or not held or not transmitting(state) then return end

    worker = true
    report_activity(true)
    CreateThread(function()
        local animation = VoiceClient.radio_animation
        local animate = not VoiceClient.radio_anim_disabled and GetConvarInt("voice_enableRadioAnim", 1) == 1
        local next_check = 0
        if animate then
            active_animation = { dict = animation.dict, clip = animation.clip }
            RequestAnimDict(animation.dict)
        end
        while held and transmitting(VoiceClient.state) do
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
        stop_animation()
        report_activity(false)
        worker = false
    end)
end)

AddEventHandler("onClientResourceStop", function(name)
    if name == GetCurrentResourceName() then stop_animation() end
end)
