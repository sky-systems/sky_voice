local config = Config.DeathVoice or {}
local modes = { full = true, listen = true, none = true }
local default = config.Mode or "listen"
assert(modes[default], "Invalid Config.DeathVoice.Mode.")
local can_deafen = not VoiceServer.enhanced or (EnhancedVoice and EnhancedVoice.can_deafen)
if default == "none" and not can_deafen then
    default = "listen"
    print('[sky_voice] SetPlayerDeafInVoiceChannel is unavailable. Using death mode "listen" until you update FXServer.')
end
local enabled = config.Enabled ~= false
local medical = "sky_ambulancejob"
local death_keys = { "isDead", "isdead", "dead", "isDowned", "inlaststand" }
local supplied = {}

local function dead_in_framework(src)
    local bag = Player(src).state
    if GetResourceState(medical) == "started" and type(bag.skyAmbulanceDead) == "boolean" then
        return bag.skyAmbulanceDead
    end
    for _, key in ipairs(death_keys) do
        if bag[key] == true then return true end
    end
    return false
end

function VoiceServer.RefreshDeathState(player, silent)
    local src = player.source
    local ped = GetPlayerPed(src)
    if ped and ped ~= 0 and GetPedMaxHealth(ped) > 0 then player.engine_dead = GetEntityHealth(ped) <= 0 end
    local override = player.death_override
    local dead = player.engine_dead == true or override ~= nil or dead_in_framework(src)
    local mode
    if override and (not player.engine_dead or override.mode ~= "full") then
        mode = override.mode
    elseif enabled and dead then
        mode = default
    end
    if (player.dead == true) == dead and player.death_voice == mode then return end
    player.dead, player.death_voice = dead, mode
    VoiceServer.ApplyVoiceRestrictions(player)
    if not silent then VoiceServer.Publish(player) end
    TriggerEvent("sky_voice:playerDeathChanged", src, dead, mode or false)
end

local function set_mode(value, mode, owner)
    local src = VoiceServer.ConnectedPlayer(value)
    if not src or not owner or (mode ~= false and not modes[mode]) then return false, "invalid_setting" end
    if mode == "none" and not can_deafen then return false, "unsupported_backend" end
    local player, failure = VoiceServer.GetOrJoin(src)
    if not player then return false, failure end
    local override = player.death_override
    if override and override.owner ~= owner then return false, "effect_busy" end
    local next_override = mode ~= false and { owner = owner, mode = mode } or nil
    player.death_override = next_override
    supplied[src] = next_override and player or nil
    VoiceServer.RefreshDeathState(player)
    return true
end

exports("setPlayerDeathVoiceMode", function(value, mode)
    return set_mode(value, mode, GetInvokingResource())
end)

exports("setPlayerDead", function(value, dead)
    if type(dead) ~= "boolean" then return false, "invalid_setting" end
    return set_mode(value, dead and default or false, GetInvokingResource())
end)

exports("isPlayerDead", function(value)
    local player = VoiceServer.players[math.tointeger(value)]
    return player ~= nil and player.dead == true
end)

local function schedule_refresh(player)
    if not player or player.death_refresh then return end
    player.death_refresh = true
    SetTimeout(0, function()
        if VoiceServer.players[player.source] ~= player then return end
        player.death_refresh = nil
        VoiceServer.RefreshDeathState(player)
    end)
end

local function watch_health(ped)
    local src = NetworkGetEntityOwner(ped)
    local player = VoiceServer.players[src]
    if player and GetPlayerPed(src) == ped then schedule_refresh(player) end
end

AddEventHandler("onPedHealthChanged", function(ped, previous, current)
    if (previous <= 0) ~= (current <= 0) then watch_health(ped) end
end)

local function refresh_from_player()
    local player = VoiceServer.players[tonumber(source)]
    if not player then return end
    local now = GetGameTimer()
    if player.death_hint_at and now - player.death_hint_at < 350 then return end
    player.death_hint_at = now
    schedule_refresh(player)
end

RegisterNetEvent("sky_voice:refreshDeathState", refresh_from_player)
AddEventHandler("baseevents:onPlayerDied", refresh_from_player)
AddEventHandler("baseevents:onPlayerKilled", refresh_from_player)
AddEventHandler("sky_ambulancejob:deathStateCleared", function(src)
    if GetInvokingResource() == medical then schedule_refresh(VoiceServer.players[math.tointeger(src)]) end
end)

local function read_bag(bag_name)
    schedule_refresh(VoiceServer.players[GetPlayerFromStateBagName(bag_name)])
end
AddStateBagChangeHandler("skyAmbulanceDead", nil, read_bag)
for _, key in ipairs(death_keys) do AddStateBagChangeHandler(key, nil, read_bag) end

AddEventHandler("playerDropped", function() supplied[tonumber(source)] = nil end)
AddEventHandler("onResourceStop", function(name)
    for src, player in pairs(supplied) do
        if player.death_override.owner == name then
            supplied[src], player.death_override = nil, nil
            schedule_refresh(player)
        end
    end
end)
