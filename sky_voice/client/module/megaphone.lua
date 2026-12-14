local config = Config.Megaphone
if not config.Enabled then return end

RegisterNetEvent("sky_voice:megaphoneDenied", function(reason)
    if source ~= 65535 then return end
    local message = VoiceText.errors[reason] or VoiceText.station.errors[reason] or VoiceText.errors.invalid_setting
    TriggerEvent("chat:addMessage", { args = { "Voice", message } })
end)

local vehicle = config.Vehicle
if not (vehicle and vehicle.Enabled) then return end

function VoiceClient.VehicleMegaphoneClass()
    local entity = GetVehiclePedIsIn(PlayerPedId(), false)
    if entity == 0 then return end
    local net_id = NetworkGetNetworkIdFromEntity(entity)
    if net_id ~= 0 then return net_id, GetVehicleClass(entity) end
end

local held = false
local command = Config.Commands.VehicleMegaphone or "voice_vehicle_megaphone"

local function release()
    if not held then return end
    held = false
    TriggerServerEvent("sky_voice:vehicleMegaphone", false)
end

RegisterCommand("+" .. command, function()
    local state = VoiceClient.state
    if held or not state or state.error or state.muted or IsNuiFocused() or IsPauseMenuActive() then return end

    local net_id, class = VoiceClient.VehicleMegaphoneClass()
    if not net_id then return end
    held = true
    TriggerServerEvent("sky_voice:vehicleMegaphone", true, net_id, class)
end, false)

RegisterCommand("-" .. command, release, false)
RegisterKeyMapping("+" .. command, ("Voice · %s"):format(VoiceText.vehicle_megaphone), "keyboard", vehicle.Key or "")

AddEventHandler("onClientResourceStop", function(name)
    if name == GetCurrentResourceName() then release() end
end)
