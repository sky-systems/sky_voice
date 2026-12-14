if not Config.VoiceTest then return end

local resource = GetCurrentResourceName()
local voice = exports[resource]
local requests = {}

local function lookup()
    local players = {}
    for _, value in ipairs(GetPlayers()) do
        local id = tonumber(value)
        local state = voice:getPlayerVoiceState(id)
        local player = VoiceServer.players[id]
        players[#players + 1] = {
            id = id, name = GetPlayerName(id), state = state,
            bucket = GetPlayerRoutingBucket(id),
            indoors = player and player.teamspeak_inside,
            room = player and player.teamspeak_room
        }
    end
    table.sort(players, function(a, b) return a.id < b.id end)
    return players
end

local function options()
    local profiles, stations = {}, {}
    for profile in pairs(Config.Megaphone.Profiles) do profiles[#profiles + 1] = profile end
    for station in pairs(voice:getMegaphoneStations()) do stations[#stations + 1] = station end
    table.sort(profiles)
    table.sort(stations)
    local effects, effect_routes = VoiceServer.VoiceTestFilters()
    return {
        modes = VoiceServer.enhanced or VoiceServer.teamspeak,
        speakers = VoiceServer.teamspeak,
        filters = effects, filter_routes = effect_routes,
        megaphone = Config.Megaphone.Enabled, profiles = profiles, stations = stations
    }
end

local function slot(value)
    return value == "radio" or value == "secondary_radio"
end

local function assign_radio(id, data)
    local channel = data.leave == true and 0 or tonumber(data.channel)
    if not slot(data.slot) or not channel then return false, "invalid_setting" end
    if data.slot == "secondary_radio" then return voice:setPlayerSecondaryRadio(id, channel) end
    return voice:setPlayerRadio(id, channel)
end

local function megaphone(id, data)
    if data.enabled == false then return voice:setPlayerMegaphoneState(id, false) end
    if data.selection == "station" and type(data.station) == "string" then
        return voice:setPlayerMegaphoneStation(id, data.station)
    end
    if data.selection == "distance" then
        return voice:setPlayerMegaphoneState(id, true, tonumber(data.distance))
    end
    if data.selection == "profile" and type(data.profile) == "string" then
        return voice:setPlayerMegaphoneState(id, true, data.profile)
    end
    return false, "invalid_setting"
end

local function test_filter(id, data)
    local preset = data.preset
    if preset == "default" then preset = false end
    return VoiceServer.SetVoiceTestFilter(id, data.route, preset)
end

local function set_bucket(id, data)
    local bucket = math.tointeger(data.bucket)
    if not bucket or bucket < 0 or bucket > 2147483647 then return false, "invalid_setting" end
    SetPlayerRoutingBucket(id, bucket)
    if GetPlayerRoutingBucket(id) ~= bucket then return false, "not_ready" end
    return true
end

local actions = {
    radio = assign_radio,
    radio_speaker = function(id, data) return voice:setPlayerRadioSpeaker(id, data.enabled) end,
    call = function(id, data) return VoiceServer.SetOwnedCall(id, data.leave == true and 0 or data.channel, resource) end,
    call_speaker = function(id, data) return VoiceServer.SetOwnedCallSpeaker(id, data.enabled, resource) end,
    call_mute = function(id, data) return VoiceServer.SetOwnedCallMuted(id, data.enabled, resource) end,
    proximity = function(id, data)
        if data.enabled == false then return voice:setPlayerProximityOverride(id) end
        local distance = tonumber(data.distance)
        if not distance then return false, "invalid_setting" end
        return voice:setPlayerProximityOverride(id, distance)
    end,
    megaphone = megaphone,
    filter = test_filter,
    bucket = set_bucket,
    mute = function(id, data, moderator)
        return voice:setPlayerMuted(id, data.enabled, data.enabled and data.seconds or 0, moderator,
            data.enabled and data.reason or nil)
    end
}

local channel_actions = {
    radio_mode = function(data) return voice:setRadioChannelMode(data.channel, data.mode, data.distance) end,
    call_mode = function(data) return VoiceServer.SetOwnedCallMode(data.channel, data.mode, data.distance, resource) end
}

local function run(moderator, data)
    if data.action == "list" then return {} end
    if channel_actions[data.action] then
        local ok, failure = channel_actions[data.action](data)
        return { { ok = ok == true, error = failure } }
    end
    local action = actions[data.action]
    if not action or type(data.targets) ~= "table" or #data.targets == 0 then return nil, "invalid_setting" end
    local targets, results = {}, {}
    for _, value in ipairs(data.targets) do
        local id = VoiceServer.ConnectedPlayer(value)
        if not id then
            results[#results + 1] = { id = tonumber(value), ok = false, error = "not_ready" }
        elseif not targets[id] then
            targets[id] = true
            local ok, failure = action(id, data, moderator)
            results[#results + 1] = { id = id, ok = ok == true, error = failure }
        end
    end
    return results
end

RegisterNetEvent("sky_voice:test", function(id, data)
    local src = VoiceServer.ConnectedPlayer(source)
    if not src or type(id) ~= "number" then return end
    local function reply(payload)
        TriggerClientEvent("sky_voice:test:response", src, id, payload)
    end
    if not IsPlayerAceAllowed(src, "sky_voice.admin") then return reply({ ok = false, error = "admin_denied" }) end
    if type(data) ~= "table" or type(data.action) ~= "string" then return reply({ ok = false, error = "invalid_setting" }) end
    local previous = requests[src]
    local now = GetGameTimer()
    if previous and (previous.running or now - previous.time < 250) then return reply({ ok = false, error = "slow_down" }) end
    local request = { running = true, time = now }
    requests[src] = request
    local completed, results, failure = pcall(run, src, data)
    request.running = false
    if requests[src] ~= request then return end
    if not completed then
        print(("[sky_voice] Voice test action failed for player %d: %s"):format(src, results))
        return reply({ ok = false, error = "invalid_setting" })
    end
    if not results then return reply({ ok = false, error = failure }) end
    reply({ ok = true, results = results, players = lookup(), options = options() })
end)

AddEventHandler("playerDropped", function() requests[tonumber(source)] = nil end)
