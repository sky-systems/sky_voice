local resource = GetCurrentResourceName()
local legacy_routes = { "Proximity", "Megaphone", "Radio", "Call" }
local teamspeak_routes = { "Proximity", "Megaphone", "Radio", "RadioSpeaker", "Call", "CallSpeaker", "Announcement" }
local active = {}

local function effect_options()
    if VoiceTeamSpeakProfiles then return teamspeak_routes, VoiceEffects.teamspeak_ids end
    if VoiceServer.legacy and not VoiceServer.StartupError() and VoiceCapabilities.LegacyNativeAudio() then
        return legacy_routes, VoiceEffects.legacy
    end
end

local function resolve_effect(route, preset)
    if type(route) ~= "string" or (preset ~= false and type(preset) ~= "string") then
        return nil, "invalid_setting"
    end
    local routes, profiles = effect_options()
    if not routes then return nil, "unsupported_backend" end
    local supported = false
    for _, value in ipairs(routes) do
        if route == value then
            supported = true
            break
        end
    end
    if not supported then return nil, "unsupported_backend" end
    if preset == false then return false end
    if VoiceServer.legacy then
        if preset == "clean" or profiles[preset] then return preset end
    elseif profiles[preset] ~= nil then
        return profiles[preset]
    end
    return nil, "invalid_setting"
end

local function publish_legacy(player)
    if not VoiceServer.legacy then return end
    local effects = player.voice_effects
    local preview = player.test_voice_effects
    if preview and effects then
        local merged = {}
        for route, value in pairs(effects) do merged[route] = value end
        for route, value in pairs(preview) do merged[route] = value end
        effects = merged
    elseif preview then
        effects = preview
    end
    Player(player.source).state:set("sky_voice:effects", effects, true)
end

function VoiceServer.VoiceTestFilters()
    local routes, profiles = effect_options()
    if not routes then return end
    local presets = VoiceServer.legacy and { "clean" } or {}
    for name in pairs(profiles) do presets[#presets + 1] = name end
    table.sort(presets)
    return presets, routes
end

function VoiceServer.SetVoiceTestFilter(src, route, preset)
    local selected, failure = resolve_effect(route, preset)
    if failure then return false, failure end
    local player, failure = VoiceServer.GetOrJoin(src)
    if not player then return false, failure end

    local preview = player.test_voice_effects or {}
    preview[route] = selected or nil
    player.test_voice_effects = next(preview) and preview or nil
    publish_legacy(player)
    return true
end

exports("setPlayerVoiceEffect", function(value, route, preset)
    local owner = GetInvokingResource()
    if not owner then return false, "invalid_setting" end
    local selected, failure = resolve_effect(route, preset)
    if failure then return false, failure end

    local src = VoiceServer.ConnectedPlayer(value)
    local player = src and VoiceServer.players[src]
    if not player then return false, "not_ready" end

    local owners = player.voice_effect_owners
    local current = owners and owners[route]
    if current and current ~= owner then return false, "effect_busy" end
    if selected ~= false then
        owners = owners or {}
        local effects = player.voice_effects or {}
        if current == owner and effects[route] == selected then return true end
        effects[route], owners[route] = selected, owner
        player.voice_effects, player.voice_effect_owners = effects, owners
        active[src] = player
    elseif current then
        owners[route], player.voice_effects[route] = nil, nil
        if not next(owners) then
            player.voice_effect_owners, player.voice_effects, active[src] = nil, nil, nil
        end
    else
        return true
    end
    publish_legacy(player)
    return true
end)

AddEventHandler("playerDropped", function()
    active[tonumber(source)] = nil
end)

AddEventHandler("onResourceStop", function(name)
    if name == resource then
        if VoiceServer.legacy then
            for src, player in pairs(VoiceServer.players) do
                if player.voice_effects or player.test_voice_effects then
                    Player(src).state:set("sky_voice:effects", nil, true)
                end
            end
        end
        return
    end
    for src, player in pairs(active) do
        local owners = player.voice_effect_owners
        local changed
        for route, owner in pairs(owners) do
            if owner == name then
                owners[route], player.voice_effects[route] = nil, nil
                changed = true
            end
        end
        if changed then
            if not next(owners) then
                player.voice_effect_owners, player.voice_effects, active[src] = nil, nil, nil
            end
            publish_legacy(player)
        end
    end
end)
