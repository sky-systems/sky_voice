local sky = exports.sky_voice
local proximity = 2
local talking = false

local function refresh()
    local state = sky:getHudVoiceState()
    talking = state.talking
    proximity = 2
    if state.ready and state.modes > 1 then
        proximity = math.floor(1.5 + 2 * (state.mode - 1) / (state.modes - 1))
    end
end

local function subscribe()
    sky:setHudVoiceUpdates(true)
    refresh()
end

if GetResourceState("sky_voice") == "started" then subscribe() end

AddEventHandler("sky_voice:hudChanged", refresh)
AddEventHandler("onClientResourceStart", function(name)
    if name == "sky_voice" then subscribe() end
end)
AddEventHandler("onClientResourceStop", function(name)
    if name == "sky_voice" then
        proximity = 2
        talking = false
    end
end)

return {
    GetProximityRange = function() return proximity end,
    IsTalking = function() return talking end
}
