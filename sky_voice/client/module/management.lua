local pending
local sequence = 0

local function complete(result)
    if not pending then return end
    local current = pending
    pending = nil
    current.respond(result)
end

function VoiceClient.CancelManagementRequest()
    complete({ ok = false, error = "not_ready" })
end

RegisterNUICallback("voiceManagement", function(data, respond)
    if not VoiceClient.settings_open or not VoiceClient.admin then
        return respond({ ok = false, error = "admin_denied" })
    end
    if pending then return respond({ ok = false, error = "slow_down" }) end
    sequence = sequence + 1
    local request = { id = sequence, respond = respond }
    pending = request
    TriggerServerEvent("sky_voice:management", sequence, data)
    SetTimeout(5000, function()
        if pending == request then complete({ ok = false, error = "timeout" }) end
    end)
end)

RegisterNetEvent("sky_voice:managementResult", function(id, result)
    if source == 65535 and pending and pending.id == id then complete(result) end
end)
