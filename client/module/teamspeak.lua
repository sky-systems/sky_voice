if Config.Provider ~= "teamspeak" then return end

local resource = GetCurrentResourceName()
local talk_held = false
local restore_mumble
local was_connected = false
local discovering = false

local function release_talk()
    if not talk_held then return end
    talk_held = false
    TriggerServerEvent("sky_voice:teamspeak:talk", false)
end

local talk_command = "+" .. Config.Commands.TeamSpeakTalk
RegisterCommand(talk_command, function()
    local state = VoiceClient.state
    if talk_held or not state or not state.teamspeak_connected or state.muted
        or VoiceClient.settings_open or IsPauseMenuActive() then return end
    talk_held = true
    TriggerServerEvent("sky_voice:teamspeak:talk", true)
    CreateThread(function()
        while talk_held do
            if VoiceClient.settings_open or IsPauseMenuActive() then
                release_talk()
                return
            end
            Wait(80)
        end
    end)
end, false)
RegisterCommand("-" .. Config.Commands.TeamSpeakTalk, release_talk, false)
RegisterKeyMapping(talk_command, "Voice · TeamSpeak " .. VoiceText.voice_ptt, "keyboard", Config.TeamSpeak.TalkKey)

RegisterNetEvent("sky_voice:teamspeak:status", function(talking, mic, sound)
    if source ~= 65535 then return end
    VoiceClient.teamspeak_status = { talking = talking, mic = mic, sound = sound }
    TriggerEvent("sky_voice:teamspeak:statusChanged", {
        talking = talking, microphone_enabled = mic, output_enabled = sound
    })
end)

exports("getTeamSpeakState", function()
    local state = VoiceClient.state
    local status = VoiceClient.teamspeak_status
    return {
        connected = state ~= nil and state.teamspeak_connected == true,
        talking = status ~= nil and status.talking == true,
        microphone_enabled = status and status.mic,
        output_enabled = status and status.sound
    }
end)

local function send_discovery()
    SendNUIMessage({ action = "sky_voice:teamspeak:discover", active = discovering })
end

RegisterNUICallback("teamspeakProbe", function(_, cb)
    if discovering then TriggerServerEvent("sky_voice:teamspeak:connect") end
    cb({ ok = discovering })
end)

RegisterNetEvent("sky_voice:teamspeak:bootstrap", function(details)
    if source ~= 65535 or not discovering then return end
    SendNUIMessage({ action = "sky_voice:teamspeak:bootstrap", details = details })
end)

AddEventHandler("sky_voice:nuiReady", send_discovery)

AddEventHandler("sky_voice:stateChanged", function()
    local state = VoiceClient.state
    local waiting = state.backend == "teamspeak" and not state.error and state.teamspeak_connected ~= true
    if waiting ~= discovering then
        discovering = waiting
        send_discovery()
    end
    if state.backend ~= "teamspeak" or state.error then return end
    if state.teamspeak_legacy and restore_mumble == nil then
        local active = MumbleIsActive()
        restore_mumble = active and active ~= 0 or false
        if restore_mumble then MumbleSetActive(false) end
    end

    local connected = state.teamspeak_connected == true
    if state.muted or not connected then release_talk() end
    if connected and not was_connected then
        VoiceClient.SendTeamSpeakPlayback()
    elseif not connected then
        VoiceClient.teamspeak_status = nil
    end
    if connected ~= was_connected then
        was_connected = connected
        TriggerEvent("sky_voice:teamspeak:connectionChanged", connected)
    end
end)

AddEventHandler("onClientResourceStop", function(name)
    if name == resource and restore_mumble then MumbleSetActive(true) end
end)
