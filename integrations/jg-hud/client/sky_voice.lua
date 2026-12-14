if Config.Voice ~= "sky_voice" then return end

local sky = exports.sky_voice
local resource = GetCurrentResourceName()
local data = Framework.CachedPlayerData

local function refresh()
    local state = sky:getHudVoiceState()
    data.micRange = state.mode
    data.voiceModes = state.modes
    data.isTalking = state.talking
    data.radioActive = state.ready and state.radio_active
end

AddEventHandler("sky_voice:hudChanged", refresh)

AddEventHandler("onClientResourceStart", function(name)
    if (name == resource or name == "sky_voice") and GetResourceState("sky_voice") == "started" then
        sky:setHudVoiceUpdates(true)
        refresh()
    end
end)

AddEventHandler("onClientResourceStop", function(name)
    if name ~= "sky_voice" then return end
    data.micRange = 2
    data.voiceModes = 3
    data.isTalking = false
    data.radioActive = false
end)
