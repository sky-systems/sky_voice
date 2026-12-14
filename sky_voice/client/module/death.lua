local watching = false
local restore_mumble

local function restore_input()
    if restore_mumble ~= nil then
        if restore_mumble then MumbleSetActive(true) end
        restore_mumble = nil
    end
end

AddEventHandler("sky_voice:stateChanged", function(state)
    if state.error then return end
    if state.backend == "legacy" then
        if state.deafened and restore_mumble == nil then
            local active = MumbleIsActive()
            restore_mumble = not not (active and active ~= 0)
            if restore_mumble then MumbleSetActive(false) end
        elseif not state.deafened then
            restore_input()
        end
    end
    if watching or (Config.DeathVoice and Config.DeathVoice.Enabled == false) then return end
    watching = true
    CreateThread(function()
        local last_dead, last_ped
        while true do
            local ped = PlayerPedId()
            if ped ~= 0 then
                local injured = IsPedFatallyInjured(ped)
                local dead = not not (injured and injured ~= 0)
                if dead ~= last_dead or ped ~= last_ped then
                    last_dead, last_ped = dead, ped
                    TriggerServerEvent("sky_voice:refreshDeathState")
                    Wait(500) -- Give OneSync time to receive health for the new ped.
                    TriggerServerEvent("sky_voice:refreshDeathState")
                end
            end
            Wait(500)
        end
    end)
end)

AddEventHandler("onClientResourceStop", function(name)
    if name == GetCurrentResourceName() then restore_input() end
end)
