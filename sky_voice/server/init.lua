if VoiceServer.teamspeak and not VoiceServer.StartupError() then
    LoadVoiceModule("server/module/teamspeak.lua")
    LoadVoiceModule("server/teamspeak/profiles.lua")
    LoadVoiceModule("server/teamspeak/routing.lua")
end
