if Config.Provider == "teamspeak" then
    LoadVoiceModule("client/module/lipsync.lua")
    LoadVoiceModule("client/module/teamspeak.lua")
else
    LoadVoiceModule("client/module/game_settings.lua")
    if Config.InteriorVoice and Config.InteriorVoice.Enhanced == true then
        local handler
        handler = AddEventHandler("sky_voice:stateChanged", function(state)
            if state.backend ~= "enhanced" or state.error then return end
            RemoveEventHandler(handler)
            LoadVoiceModule("client/module/interiors.lua")
        end)
    end
end
