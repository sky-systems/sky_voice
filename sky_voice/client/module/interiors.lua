local request = 0
local confirmed = 0
local last_ped, last_net_id, last_interior, last_room
local origin
local send_at = 0
local can_read_rooms = GetInteriorFromEntity and GetRoomKeyFromEntity and GetOffsetFromInteriorInWorldCoords
if not can_read_rooms then
    print("[sky_voice] Room detection is unavailable on this Enhanced client. Using outdoor proximity.")
end

RegisterNetEvent("sky_voice:proximityRoomApplied", function(id)
    if source == 65535 and id == request then confirmed = id end
end)

CreateThread(function()
    while true do
        local ped = PlayerPedId()
        local net_id = last_net_id
        if ped ~= last_ped or confirmed ~= request then
            net_id = ped ~= 0 and NetworkGetNetworkIdFromEntity(ped) or 0
        end
        if net_id and net_id ~= 0 then
            local interior = can_read_rooms and GetInteriorFromEntity(ped) or 0
            local room = interior ~= 0 and GetRoomKeyFromEntity(ped) or 0
            if ped ~= last_ped or net_id ~= last_net_id or interior ~= last_interior or room ~= last_room then
                if interior ~= last_interior or ped ~= last_ped then
                    origin = interior ~= 0 and GetOffsetFromInteriorInWorldCoords(interior, 0.0, 0.0, 0.0) or nil
                end
                last_ped, last_net_id, last_interior, last_room = ped, net_id, interior, room
                request = request + 1
                send_at = 0
            end
            local now = GetGameTimer()
            if confirmed ~= request and now >= send_at then
                local zone = origin and {
                    math.floor(origin.x * 4.0 + 0.5), math.floor(origin.y * 4.0 + 0.5),
                    math.floor(origin.z * 4.0 + 0.5), room
                } or false
                TriggerServerEvent("sky_voice:proximityRoom", request, net_id, zone)
                send_at = now + 1000
            end
        else
            last_ped, last_net_id = nil, nil
        end
        Wait(250)
    end
end)
