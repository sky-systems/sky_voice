local sky = exports.sky_voice
local resource = GetCurrentResourceName()
local active = false
local talking = false
local range = 0
local shownRange

local function updateRange()
    if shownRange == range then return end
    shownRange = range
    ChangeVoiceRange(range)
end

local function refresh()
    local state = sky:getHudVoiceState()
    talking = state.talking
    if not state.ready then
        range = 0
    elseif state.modes == 3 and Config.PMAVoiceRanges and Config.PMAVoiceRanges[state.mode] then
        range = Config.PMAVoiceRanges[state.mode]
    else
        range = math.ceil(state.mode * 100 / state.modes)
    end
    updateRange()
end

VmsSkyVoice = {
    IsActive = function() return active end,
    IsTalking = function(player)
        if active then return talking end
        return NetworkIsPlayerTalking(player)
    end,
    RefreshRange = function()
        if not active then return end
        shownRange = nil
        updateRange()
    end
}

AddEventHandler("sky_voice:hudChanged", function()
    if active then refresh() end
end)

AddEventHandler("onClientResourceStart", function(name)
    if (name == resource or name == "sky_voice") and GetResourceState("sky_voice") == "started" then
        active = true
        sky:setHudVoiceUpdates(true)
        refresh()
    end
end)

AddEventHandler("onClientResourceStop", function(name)
    if name ~= "sky_voice" then return end
    active = false
    talking = false
    range = 0
    updateRange()
end)
