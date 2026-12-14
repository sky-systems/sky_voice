if not Config.VoiceTest then return end

local request_id = 0
local pending
local resource = GetCurrentResourceName()

local function complete(payload)
    if not pending then return end
    local request = pending
    pending = nil
    request.respond(payload)
end

function VoiceClient.CloseTest()
    if not VoiceClient.test_open then return end
    VoiceClient.test_open = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = "sky_voice:voiceTest", open = false })
    complete({ ok = false, error = "not_ready" })
end

RegisterCommand(Config.Commands.Test or "voice_test", function()
    if VoiceClient.test_open then return VoiceClient.CloseTest() end
    VoiceClient.CloseSettings()
    VoiceClient.ReleaseRadio()
    VoiceClient.test_open = true
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = "sky_voice:voiceTest", open = true, language = VoiceText.language,
        labels = VoiceText.voice_test or VoiceLocales.en.voice_test,
        errors = VoiceText.errors, close = VoiceText.close,
        state = { enabled = VoiceText.enabled, disabled = VoiceText.disabled }
    })
end, false)

RegisterNUICallback("voiceTest", function(data, cb)
    if not VoiceClient.test_open or type(data) ~= "table" then return cb({ ok = false, error = "invalid_setting" }) end
    if pending then return cb({ ok = false, error = "slow_down" }) end
    request_id = request_id + 1
    local request = { id = request_id, respond = cb }
    pending = request
    TriggerServerEvent("sky_voice:test", request.id, data)
    SetTimeout(5000, function()
        if pending == request then complete({ ok = false, error = "timeout" }) end
    end)
end)

RegisterNetEvent("sky_voice:test:response", function(id, result)
    if source == 65535 and pending and pending.id == id then complete(result) end
end)

RegisterNUICallback("closeVoiceTest", function(_, cb)
    VoiceClient.CloseTest()
    cb({ ok = true })
end)

AddEventHandler("onClientResourceStop", function(name)
    if name == resource then VoiceClient.CloseTest() end
end)
