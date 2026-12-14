local request = VoiceClient.state.proximity_request or 0
local generation
local last_ped, last_net_id, last_interior, last_room
local origin
local send_at, retry_delay = 0, 1000
local can_read_rooms = GetInteriorFromEntity and GetRoomKeyFromEntity and GetOffsetFromInteriorInWorldCoords
if not can_read_rooms then
    print("[sky_voice] Room detection is unavailable on this Enhanced client. Using outdoor proximity.")
end

RegisterNetEvent("sky_voice:proximityRoomApplied", function(id, applied_generation)
    local state = VoiceClient.state
    if source ~= 65535 or id ~= VoiceClient.proximity_request or applied_generation ~= state.proximity_generation then return end
    state.proximity_request, state.proximity_ready = id, true
end)

CreateThread(function()
    while true do
        local state = VoiceClient.state
        local pending = not VoiceClient.IsProximityReady(state)
        local ped = PlayerPedId()
        local net_id = last_net_id
        if pending or ped ~= last_ped or generation ~= state.proximity_generation then
            net_id = ped ~= 0 and NetworkGetNetworkIdFromEntity(ped) or 0
        end
        if net_id and net_id ~= 0 then
            local interior = can_read_rooms and GetInteriorFromEntity(ped) or 0
            local room = interior ~= 0 and GetRoomKeyFromEntity(ped) or 0
            if generation ~= state.proximity_generation or ped ~= last_ped or net_id ~= last_net_id
                or interior ~= last_interior or room ~= last_room then
                generation = state.proximity_generation
                if interior ~= last_interior or ped ~= last_ped then
                    origin = interior ~= 0 and GetOffsetFromInteriorInWorldCoords(interior, 0.0, 0.0, 0.0) or nil
                end
                last_ped, last_net_id, last_interior, last_room = ped, net_id, interior, room
                request = request + 1
                VoiceClient.proximity_request = request
                pending, send_at, retry_delay = true, 0, 1000
            end
            if pending and GetGameTimer() >= send_at then
                local zone = origin and {
                    math.floor(origin.x * 4.0 + 0.5), math.floor(origin.y * 4.0 + 0.5),
                    math.floor(origin.z * 4.0 + 0.5), room
                } or false
                TriggerServerEvent("sky_voice:proximityRoom", request, net_id, zone, generation)
                send_at = GetGameTimer() + retry_delay
                retry_delay = math.min(retry_delay * 2, 8000)
            end
        else
            VoiceClient.proximity_request = nil
            last_ped, last_net_id = nil, nil
        end
        Wait(250)
    end
end)
