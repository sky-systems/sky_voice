local resource = GetCurrentResourceName()
local suggestions = {}
local published = {}

for key, label in pairs(VoiceText.chat_suggestions or VoiceLocales.en.chat_suggestions) do
    local command = Config.Commands[key] or (key == "Microphone" and "voice_microphone")
    if command then
        suggestions[key] = { name = "/" .. command, help = label.help, params = label.params }
    end
end

local function include(entries, key, enabled)
    local suggestion = suggestions[key]
    if enabled then
        entries[#entries + 1] = suggestion
        published[key] = true
    elseif published[key] then
        TriggerEvent("chat:removeSuggestion", suggestion.name)
        published[key] = nil
    end
end

RegisterNetEvent("sky_voice:chatSuggestions", function(playback, can_manage, can_mute, can_place_microphone, teamspeak)
    if source ~= 65535 then return end

    local entries = { suggestions.Settings, suggestions.Cycle }
    published.Settings = true
    published.Cycle = true

    include(entries, "Admin", can_manage)
    include(entries, "Volume", playback)
    include(entries, "Intent", playback and not teamspeak and GetConvarInt("voice_allowSetIntent", 1) == 1)
    include(entries, "Mute", can_mute)
    include(entries, "Microphone", can_place_microphone)
    TriggerEvent("chat:addSuggestions", entries)
end)

AddEventHandler("onResourceStop", function(name)
    if name ~= resource then return end

    for key in pairs(published) do
        TriggerEvent("chat:removeSuggestion", suggestions[key].name)
    end
end)
