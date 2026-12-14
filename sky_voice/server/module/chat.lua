local function send_chat_permissions()
    local player_src = VoiceServer.ConnectedPlayer(source)
    if not player_src then return end

    local can_manage = IsPlayerAceAllowed(player_src, "sky_voice.admin")
    local target = Config.Megaphone.Target
    TriggerClientEvent("sky_voice:chatSuggestions", player_src, not VoiceServer.enhanced,
        can_manage,
        IsPlayerAceAllowed(player_src, "command." .. Config.Commands.Mute),
        can_manage and Config.Megaphone.Enabled and (target == "none" or target == "ox_target"),
        VoiceServer.teamspeak,
        can_manage and Config.VoiceTest == true)
end

-- The stock chat sends chat:init once its NUI can receive suggestions.
RegisterNetEvent("chat:init", send_chat_permissions)
AddEventHandler("sky_voice:ready", send_chat_permissions)
