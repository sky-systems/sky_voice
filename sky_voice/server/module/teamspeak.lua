if not VoiceServer.teamspeak or VoiceServer.StartupError() then
    VoiceTeamSpeak = { Remove = function() end }
    return
end

local config = Config.TeamSpeak
local excluded_channels = {}
local configured_exclusions = config.ExcludedChannels or {}
if type(configured_exclusions) ~= "table" then
    print("[sky_voice] ExcludedChannels must be a list of TeamSpeak channel IDs.")
    configured_exclusions = {}
end
for _, id in ipairs(configured_exclusions) do
    if type(id) == "number" and math.tointeger(id) and id > 0 and id <= 9007199254740991 and id ~= config.ChannelId then
        excluded_channels[#excluded_channels + 1] = id
    else
        print("[sky_voice] ExcludedChannels entries must be valid TeamSpeak channel IDs other than ChannelId.")
    end
end
local bridge_ready = false
local serial = 0
-- Route by authenticated FiveM player ID. The receiving plugin verifies the TeamSpeak peer.
local clients = {}
local cell_size = 32
local interval = math.max(80, math.min(500, math.tointeger(config.UpdateMs) or 120))
local speaker_distance = math.max(0.5, math.min(32.0, tonumber(config.SpeakerDistance) or 8.0))
local speaker_profile = { mode = 1, distance = speaker_distance }

local function set_session(player, id)
    if player.teamspeak_id == id then return end
    player.teamspeak_id = id
    if id then
        clients[player.source] = player
    else
        clients[player.source] = nil
        player.teamspeak_status = nil
        player.secondary_transmitting = nil
        player.teamspeak_radio_activity = nil
        VoiceServer.SetRadioTalking(player, false)
    end
    VoiceServer.Publish(player)
    TriggerEvent("sky_voice:teamspeak:connectionChanged", player.source, id ~= nil)
end

VoiceTeamSpeak = {}

function VoiceTeamSpeak.Remove(player)
    set_session(player)
    local bridge = player.teamspeak_bridge
    if not bridge then return end
    player.teamspeak_bridge = nil
    TriggerEvent("sky_voice:ts3:close", player.source, bridge.lease)
end

RegisterNetEvent("sky_voice:teamspeak:connect", function(connection)
    if not bridge_ready or type(connection) ~= "number" or not math.tointeger(connection)
        or connection < 1 or connection > 9007199254740991 then return end
    local src = VoiceServer.ConnectedPlayer(source)
    local player = src and VoiceServer.players[src]
    if not player then return end
    local now = GetGameTimer()
    if player.teamspeak_link_at and now - player.teamspeak_link_at < 2500 then return end
    player.teamspeak_link_at = now
    VoiceTeamSpeak.Remove(player)
    serial = serial + 1
    player.teamspeak_bridge = { connection = connection, lease = serial, window = now, requests = 0 }
    TriggerEvent("sky_voice:ts3:open", src, serial)
end)

RegisterNetEvent("sky_voice:teamspeak:request", function(connection, request)
    local player = VoiceServer.players[tonumber(source)]
    local bridge = player and player.teamspeak_bridge
    if not bridge or bridge.connection ~= connection or bridge.pending
        or type(request) ~= "string" or #request > 2048 then return end
    local now = GetGameTimer()
    if now - bridge.window >= 1000 then
        bridge.window, bridge.requests = now, 0
    end
    if bridge.requests >= 32 then return end
    bridge.requests = bridge.requests + 1
    bridge.pending = true
    TriggerEvent("sky_voice:ts3:request", player.source, bridge.lease, request)
end)

RegisterNetEvent("sky_voice:teamspeak:disconnect", function(connection)
    local player = VoiceServer.players[tonumber(source)]
    local bridge = player and player.teamspeak_bridge
    if bridge and bridge.connection == connection then VoiceTeamSpeak.Remove(player) end
end)

local allowed_pans = { left = -1, center = 0, right = 1 }
local function volume(value, default)
    if type(value) ~= "number" or not (value >= 0 and value <= 100) then return default end
    return value / 100
end

RegisterNetEvent("sky_voice:teamspeak:playback", function(value)
    local player = VoiceServer.players[tonumber(source)]
    if not player or type(value) ~= "table" then return end
    local now = GetGameTimer()
    if player.teamspeak_audio_at and now - player.teamspeak_audio_at < 75 then return end
    player.teamspeak_audio_at = now
    player.teamspeak_audio = {
        radio = volume(value.radio, 0.6),
        secondary_radio = volume(value.secondary_radio, 0.6),
        call = volume(value.call, 0.8),
        radio_output = allowed_pans[value.radio_output] or 0,
        secondary_radio_output = allowed_pans[value.secondary_radio_output] or 0
    }
end)

AddEventHandler("sky_voice:ts3:available", function(ready)
    bridge_ready = ready == true
end)

local function teamspeak_nickname(value)
    value = value:gsub("%c", ""):match("^%s*(.-)%s*$")
    local length = utf8.len(value)
    if not length or length < 3 then return end
    if length <= 30 then return value end
    return value:sub(1, utf8.offset(value, 31) - 1)
end

AddEventHandler("sky_voice:ts3:opened", function(src, lease, password, marker, guid)
    local player = VoiceServer.players[src]
    local bridge = player and player.teamspeak_bridge
    if not bridge or bridge.lease ~= lease then return end

    local name = teamspeak_nickname(GetPlayerName(src) or "") or ("Player " .. src)
    local pattern = config.NamePattern
    local channel_nickname
    if type(pattern) == "string" and pattern ~= "" then
        local variables = {
            serverid = tostring(src), playername = name, channelid = tostring(config.ChannelId), guid = guid
        }
        local formatted = pattern:gsub("{([%w_]+)}", variables)
        channel_nickname = teamspeak_nickname(formatted) or ("Player " .. src)
    end
    TriggerClientEvent("sky_voice:teamspeak:bootstrap", src, bridge.connection, {
        version = 2, server = config.ServerAddress, serverUid = config.ServerUid,
        channel = config.ChannelId, channelPassword = password, marker = marker, nickname = name,
        channelNickname = channel_nickname,
        excludedChannels = #excluded_channels > 0 and excluded_channels or nil
    })
end)

AddEventHandler("sky_voice:ts3:reply", function(src, lease, payload)
    local player = VoiceServer.players[src]
    local bridge = player and player.teamspeak_bridge
    if not bridge or bridge.lease ~= lease or not bridge.pending then return end
    bridge.pending = nil
    TriggerClientEvent("sky_voice:teamspeak:reply", src, bridge.connection, payload)
end)

AddEventHandler("sky_voice:ts3:linked", function(src, lease, id)
    local player = VoiceServer.players[src]
    local bridge = player and player.teamspeak_bridge
    if not bridge or bridge.lease ~= lease then return end
    set_session(player, id)
end)

AddEventHandler("sky_voice:ts3:unlinked", function(src, lease, id)
    local player = VoiceServer.players[src]
    local bridge = player and player.teamspeak_bridge
    if not bridge or bridge.lease ~= lease or player.teamspeak_id ~= id then return end
    set_session(player)
end)

AddEventHandler("sky_voice:ts3:status", function(src, lease, id, talking, mic, sound)
    local player = VoiceServer.players[src]
    local bridge = player and player.teamspeak_bridge
    if not bridge or bridge.lease ~= lease or player.teamspeak_id ~= id then return end
    player.teamspeak_status = { talking = talking, microphone_enabled = mic, output_enabled = sound }
    TriggerClientEvent("sky_voice:teamspeak:status", src, talking, mic, sound)
    TriggerEvent("sky_voice:teamspeak:playerStatusChanged", src, player.teamspeak_status)
end)

exports("setPlayerRadioSpeaker", function(value, enabled)
    local src = VoiceServer.ConnectedPlayer(value)
    if not src or type(enabled) ~= "boolean" then return false, "invalid_setting" end
    local player = VoiceServer.players[src]
    if not player or (enabled and not player.radio and not player.secondary_radio) then return false, "not_ready" end
    player.radio_speaker = enabled or nil
    return true
end)

exports("getPlayerTeamSpeakState", function(value)
    local src = VoiceServer.ConnectedPlayer(value)
    local player = src and VoiceServer.players[src]
    local status = player and player.teamspeak_status
    return {
        connected = player ~= nil and player.teamspeak_id ~= nil,
        talking = status and status.talking == true or false,
        microphone_enabled = status and status.microphone_enabled,
        output_enabled = status and status.output_enabled
    }
end)

local function each_nearby(grids, origin, distance, visit)
    local grid = grids[origin.bucket]
    if not grid then return end
    local x, y = origin.position.x, origin.position.y
    local first_x, last_x = math.floor((x - distance) / cell_size), math.floor((x + distance) / cell_size)
    local first_y, last_y = math.floor((y - distance) / cell_size), math.floor((y + distance) / cell_size)
    if (last_x - first_x + 1) * (last_y - first_y + 1) > #grid.list then
        for _, other in ipairs(grid.list) do visit(other) end
        return
    end
    for column = first_x, last_x do
        local rows = grid.cells[column]
        if rows then
            for row = first_y, last_y do
                local cell = rows[row]
                if cell then
                    for _, other in ipairs(cell) do visit(other) end
                end
            end
        end
    end
end

local function add_emitter(grids, entry)
    local bucket = entry.bucket
    local grid = grids[bucket]
    if not grid then
        grid = { list = {}, cells = {} }
        grids[bucket] = grid
    end
    local x = math.floor(entry.position.x / cell_size)
    local y = math.floor(entry.position.y / cell_size)
    local column = grid.cells[x]
    if not column then
        column = {}
        grid.cells[x] = column
    end
    local cell = column[y]
    if not cell then
        cell = {}
        column[y] = cell
    end
    cell[#cell + 1] = entry
    grid.list[#grid.list + 1] = entry
end

local function rounded(value)
    return math.floor(value * 100 + 0.5) / 100
end

local default_audio = { radio = 0.6, secondary_radio = 0.6, call = 0.8, radio_output = 0, secondary_radio_output = 0 }
local function add_route(sender, listener, origin, profile, kind, slot)
    if not listener or sender == listener then return end
    if listener.incoming[sender.source] then return end
    local speaker = kind == "speaker" or kind == "radio_speaker"
    local gain, pan = 1.0, 0.0
    if profile.mode == 1 then
        if not origin.position or not listener.position or origin.bucket ~= listener.bucket then return end
        local offset = origin.position - listener.position
        local distance = #offset
        local reach = speaker and profile.distance or math.min(profile.distance, sender.range)
        if distance > reach then return end
        gain = 1.0 - 0.8 * (distance / reach)
        if distance > 0.01 then
            pan = (offset.x * listener.right_x + offset.y * listener.right_y) / distance
        end
    end

    local audio = listener.player.teamspeak_audio or default_audio
    local filter = kind == "radio_speaker" and 1 or 0
    if slot then
        gain = gain * audio[slot]
        if audio[slot .. "_output"] ~= 0 then pan = audio[slot .. "_output"] end
        filter = 1
    elseif kind == "call" or kind == "speaker" then
        gain = gain * audio.call
        filter = kind == "speaker" and 2 or 0
    end
    if gain <= 0 then return end
    if slot and sender.player.teamspeak_status and sender.player.teamspeak_status.talking then
        listener[slot .. "_receiving"] = true
    end
    listener.incoming[sender.source] = { sender.source, rounded(gain), rounded(pan), filter }
    sender.targets[#sender.targets + 1] = listener.source
end

local function route_radio(online, grids, sender, room)
    local speakers = {}
    for src in pairs(room.members) do
        local other = online[src]
        if other and not other.player.radio_deaf then
            add_route(sender, other, sender, room.profile, "radio", "radio")
            if other ~= sender and other.position and other.player.radio_speaker and other.incoming[sender.source] then
                speakers[#speakers + 1] = other
            end
        end
    end
    for src in pairs(room.listeners or {}) do
        local other = online[src]
        if other and not other.player.secondary_radio_deaf then
            add_route(sender, other, sender, room.profile, "radio", "secondary_radio")
            if other ~= sender and other.position and other.player.radio_speaker and other.incoming[sender.source] then
                speakers[#speakers + 1] = other
            end
        end
    end
    for _, holder in ipairs(speakers) do
        each_nearby(grids, holder, speaker_distance, function(other)
            if room.members[other.player.source] == nil and not (room.listeners and room.listeners[other.player.source]) then
                add_route(sender, other, holder, speaker_profile, "radio_speaker")
            end
        end)
    end
end

local function route_call(online, grids, sender, room)
    for src in pairs(room.members) do
        local holder = online[src]
        add_route(sender, holder, sender, room.profile, "call")
        if holder and holder ~= sender and holder.position and holder.player.call_speaker then
            each_nearby(grids, holder, speaker_distance, function(other)
                if room.members[other.player.source] == nil then
                    add_route(sender, other, holder, speaker_profile, "speaker")
                end
            end)
        end
    end
end

local function update()
    local online, grids = {}, {}
    for src, player in pairs(clients) do
        local ped = GetPlayerPed(player.source)
        local entry = {
            source = src, player = player, range = VoiceServer.ProximityDistance(player),
            targets = {}, incoming = {}
        }
        online[src] = entry
        if ped ~= 0 and DoesEntityExist(ped) then
            entry.position = GetEntityCoords(ped)
            entry.bucket = GetPlayerRoutingBucket(player.source)
            local heading = math.rad(GetEntityHeading(ped))
            entry.right_x, entry.right_y = math.cos(heading), math.sin(heading)
            add_emitter(grids, entry)
        end
    end

    for _, sender in pairs(online) do
        local player = sender.player
        if not player.muted and sender.position then
            if player.transmitting and player.radio then
                route_radio(online, grids, sender, player.radio)
            elseif player.secondary_transmitting and player.secondary_radio then
                route_radio(online, grids, sender, player.secondary_radio)
            else
                if player.call and player.call.members[player.source] then
                    route_call(online, grids, sender, player.call)
                end
                local profile = { mode = 1, distance = sender.range }
                each_nearby(grids, sender, sender.range, function(other)
                    add_route(sender, other, sender, profile, "proximity")
                end)
            end
        end
    end

    local frames = {}
    for src, entry in pairs(online) do
        local player = entry.player
        local incoming = {}
        for _, route in pairs(entry.incoming) do incoming[#incoming + 1] = route end
        table.sort(incoming, function(a, b) return a[1] < b[1] end)
        table.sort(entry.targets)
        local activity = (entry.radio_receiving and 1 or 0) + (entry.secondary_radio_receiving and 2 or 0)
        if activity ~= player.teamspeak_radio_activity then
            player.teamspeak_radio_activity = activity
            TriggerClientEvent("sky_voice:teamspeak:radioActivity", src,
                entry.radio_receiving == true, entry.secondary_radio_receiving == true)
        end
        frames[#frames + 1] = {
            src, player.teamspeak_bridge.lease, entry.targets, incoming,
            not player.muted and (player.transmitting or player.secondary_transmitting == true)
        }
    end
    TriggerEvent("sky_voice:ts3:frames", frames)
end

CreateThread(function()
    Wait(0)
    TriggerEvent("sky_voice:ts3:boot", config.ServerUid, config.ChannelId, config.ServerAddress)
    while true do
        if next(clients) then
            update()
            Wait(interval)
        else
            Wait(400)
        end
    end
end)
