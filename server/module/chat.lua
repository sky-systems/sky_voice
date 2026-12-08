local function send_chat_permissions()
    local player_src = VoiceServer.ConnectedPlayer(source)
    if not player_src then return end

    TriggerClientEvent("sky_voice:chatSuggestions", player_src, not VoiceServer.enhanced,
        IsPlayerAceAllowed(player_src, "sky_voice.admin"),
        IsPlayerAceAllowed(player_src, "command." .. Config.Commands.Mute))
end

-- The stock chat sends chat:init once its NUI can receive suggestions.
RegisterNetEvent("chat:init", send_chat_permissions)
AddEventHandler("sky_voice:ready", send_chat_permissions)
