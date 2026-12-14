local show_map = not Config.Admin or Config.Admin.Map ~= false
local request_at = {}
local connections = {}
local next_connection = 0

local function read_players()
    local players = {}
    local now = os.time()
    for _, value in ipairs(GetPlayers()) do
        local src = tonumber(value)
        local name = GetPlayerName(src)
        if name then
            if not connections[src] then
                next_connection = next_connection + 1
                connections[src] = next_connection
            end
            local player = VoiceServer.players[src]
            local mute = player and player.mute_info
            local ped = show_map and GetPlayerPed(src)
            local position = ped and ped ~= 0 and GetEntityCoords(ped)
            players[#players + 1] = {
                id = src, connection = connections[src], name = name, ready = player ~= nil,
                muted = player and player.muted or false,
                dead = player and player.dead or false, moderated = mute ~= nil,
                remaining = mute and mute.expires_at and math.max(0, mute.expires_at - now),
                reason = mute and mute.reason, distance = player and VoiceServer.ProximityDistance(player),
                bucket = show_map and GetPlayerRoutingBucket(src) or nil,
                x = position and math.floor(position.x + 0.5) or nil,
                y = position and math.floor(position.y + 0.5) or nil
            }
        end
    end
    table.sort(players, function(a, b) return a.id < b.id end)
    return players
end

local function read_towers()
    local towers = {}
    local profiles = VoiceTeamSpeakProfiles
    if show_map and profiles then
        local configured = profiles.AdminTowers()
        for name, tower in pairs(configured) do
            local position = tower.position
            towers[#towers + 1] = { name = tostring(name), x = position.x, y = position.y,
                distance = tower.distance, bucket = tower.bucket, enabled = tower.enabled }
        end
        table.sort(towers, function(a, b) return a.name < b.name end)
    end
    return towers
end

RegisterNetEvent("sky_voice:management", function(request, data)
    local src = VoiceServer.ConnectedPlayer(source)
    if not src or type(request) ~= "number" or not math.tointeger(request) then return end
    local function reply(result) TriggerClientEvent("sky_voice:managementResult", src, request, result) end
    if not IsPlayerAceAllowed(src, "sky_voice.admin") then return reply({ ok = false, error = "admin_denied" }) end
    if type(data) ~= "table" then return reply({ ok = false, error = "invalid_setting" }) end
    local now = GetGameTimer()
    if request_at[src] and now - request_at[src] < 330 then return reply({ ok = false, error = "slow_down" }) end
    request_at[src] = now

    if data.action == "list" then
        local can_mute = IsPlayerAceAllowed(src, "command." .. Config.Commands.Mute)
        return reply({ ok = true, players = read_players(), towers = read_towers(), can_mute = can_mute })
    end
    if data.action ~= "mute" or type(data.enabled) ~= "boolean" then
        return reply({ ok = false, error = "invalid_setting" })
    end
    if data.enabled and data.reason ~= nil and (type(data.reason) ~= "string" or #data.reason > 640) then
        return reply({ ok = false, error = "invalid_setting" })
    end
    if not IsPlayerAceAllowed(src, "command." .. Config.Commands.Mute) then
        return reply({ ok = false, error = "admin_denied" })
    end
    local target = VoiceServer.ConnectedPlayer(data.player)
    if not target or not connections[target] or connections[target] ~= data.connection then
        return reply({ ok = false, error = "not_ready" })
    end
    local seconds, reason
    if data.enabled then seconds, reason = data.seconds, data.reason end
    local ok, failure = VoiceServer.SetModerationMute(target, data.enabled, seconds, src, reason)
    reply({ ok = ok == true, error = failure, players = ok and read_players() or nil })
end)

AddEventHandler("playerDropped", function()
    local src = tonumber(source)
    request_at[src], connections[src] = nil, nil
end)
