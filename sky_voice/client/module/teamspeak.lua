if Config.Provider ~= "teamspeak" then return end

local resource = GetCurrentResourceName()
local restore_mumble
local was_connected = false
local bridge_enabled = false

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

local function send_bridge_state()
    SendNUIMessage({ action = "sky_voice:teamspeak:discover", active = bridge_enabled })
end

RegisterNUICallback("teamspeakProbe", function(data, cb)
    local ok = bridge_enabled and type(data) == "table"
    if ok then TriggerServerEvent("sky_voice:teamspeak:connect", data.connection) end
    cb({ ok = ok })
end)

RegisterNUICallback("teamspeakRequest", function(data, cb)
    local ok = bridge_enabled and type(data) == "table" and type(data.request) == "string" and #data.request <= 2048
    if ok then TriggerServerEvent("sky_voice:teamspeak:request", data.connection, data.request) end
    cb({ ok = ok })
end)

RegisterNUICallback("teamspeakDisconnect", function(data, cb)
    local ok = type(data) == "table"
    if ok then TriggerServerEvent("sky_voice:teamspeak:disconnect", data.connection) end
    cb({ ok = ok })
end)

RegisterNetEvent("sky_voice:teamspeak:bootstrap", function(connection, details)
    if source ~= 65535 or not bridge_enabled then return end
    SendNUIMessage({ action = "sky_voice:teamspeak:bootstrap", connection = connection, details = details })
end)

RegisterNetEvent("sky_voice:teamspeak:reply", function(connection, payload)
    if source ~= 65535 or not bridge_enabled then return end
    SendNUIMessage({ action = "sky_voice:teamspeak:reply", connection = connection, payload = payload })
end)

AddEventHandler("sky_voice:nuiReady", send_bridge_state)

AddEventHandler("sky_voice:stateChanged", function()
    local state = VoiceClient.state
    local enabled = state.backend == "teamspeak" and not state.error
    if enabled ~= bridge_enabled then
        bridge_enabled = enabled
        send_bridge_state()
    end
    if not enabled then return end
    if state.teamspeak_legacy and restore_mumble == nil then
        local active = MumbleIsActive()
        restore_mumble = active and active ~= 0 or false
        if restore_mumble then MumbleSetActive(false) end
    end

    local connected = state.teamspeak_connected == true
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
