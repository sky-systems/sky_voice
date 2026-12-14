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
local serial = 0
-- Route by authenticated FiveM player ID. The receiving plugin verifies the TeamSpeak peer.
local clients = {}

local function set_lips(player, speaking)
    if (player.teamspeak_lips == true) == speaking then return end
    player.teamspeak_lips = speaking or nil
    if VoiceServer.ConnectedPlayer(player.source) then
        Player(player.source).state:set("sky_voice:talking", player.teamspeak_lips, true)
    end
end

local function set_session(player, id, uid)
    if player.teamspeak_id == id and player.teamspeak_uid == uid then return end
    player.teamspeak_id, player.teamspeak_uid = id, uid
    VoiceTeamSpeak.roster_revision = VoiceTeamSpeak.roster_revision + 1
    player.routing_frame = nil
    local released_station = false
    if id then
        clients[player.source] = player
    else
        clients[player.source] = nil
        player.teamspeak_status = nil
        set_lips(player, false)
        player.teamspeak_inside = nil
        player.teamspeak_room = nil
        player.last_acoustic_report = nil
        player.teamspeak_radio_activity = nil
        if player.teamspeak_radio_signals then
            player.teamspeak_radio_signals = nil
            TriggerClientEvent("sky_voice:teamspeak:radioSignal", player.source, false, false)
        end
        VoiceServer.StopRadio(player)
        released_station = VoiceServer.ReleaseStationOnDisconnect(player)
    end
    if not released_station then VoiceServer.Publish(player) end
    TriggerEvent("sky_voice:teamspeak:connectionChanged", player.source, id ~= nil)
    if uid then
        TriggerEvent("yaca:external:playerTeamSpeakIdentifier", player.source, uid)
        TriggerClientEvent("sky_voice:compatibility:teamspeakIdentity", player.source, id, uid)
    end
end

VoiceTeamSpeak = { clients = clients, roster_revision = 0 }

function VoiceTeamSpeak.UpdateLips(player)
    local status = player.teamspeak_status
    set_lips(player, not player.muted and status ~= nil and status.talking == true and status.microphone_enabled == true)
end

AddEventHandler("onResourceStop", function(name)
    if name ~= GetCurrentResourceName() then return end
    for _, player in pairs(clients) do set_lips(player, false) end
end)

function VoiceTeamSpeak.Remove(player)
    set_session(player)
    local bridge = player.teamspeak_bridge
    if not bridge then return end
    player.teamspeak_bridge = nil
    TriggerEvent("sky_voice:ts3:close", player.source, bridge.lease)
end

RegisterNetEvent("sky_voice:teamspeak:connect", function(connection)
    if VoiceServer.teamspeak_error or type(connection) ~= "number" or not math.tointeger(connection)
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
        secondary_radio_output = allowed_pans[value.secondary_radio_output] or 0,
        call_output = allowed_pans[value.call_output] or 0,
        spatial_voice = value.spatial_voice ~= false
    }
end)

AddEventHandler("sky_voice:ts3:available", function(ready)
    local failure = ready ~= true and "teamspeak_config_invalid" or nil
    if VoiceServer.teamspeak_error == failure then return end
    VoiceServer.teamspeak_error = failure
    for _, player in pairs(VoiceServer.players) do VoiceServer.Publish(player) end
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
        version = 3, serverUid = config.ServerUid,
        channel = config.ChannelId, channelPassword = password, marker = marker, nickname = name,
        channelNickname = channel_nickname,
        excludedChannels = #excluded_channels > 0 and excluded_channels or nil,
        effects = next(VoiceEffects.teamspeak_profiles) and VoiceEffects.teamspeak_profiles or nil
    })
end)

AddEventHandler("sky_voice:ts3:reply", function(src, lease, payload)
    local player = VoiceServer.players[src]
    local bridge = player and player.teamspeak_bridge
    if not bridge or bridge.lease ~= lease or not bridge.pending then return end
    bridge.pending = nil
    TriggerClientEvent("sky_voice:teamspeak:reply", src, bridge.connection, payload)
end)

AddEventHandler("sky_voice:ts3:linked", function(src, lease, id, uid)
    local player = VoiceServer.players[src]
    local bridge = player and player.teamspeak_bridge
    if not bridge or bridge.lease ~= lease or type(uid) ~= "string" then return end
    set_session(player, id, uid)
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
    VoiceTeamSpeak.UpdateLips(player)
    TriggerClientEvent("sky_voice:teamspeak:status", src, talking, mic, sound)
    TriggerEvent("sky_voice:teamspeak:playerStatusChanged", src, player.teamspeak_status)
end)

function VoiceServer.SetPlayerRadioSpeaker(value, enabled)
    local src = VoiceServer.ConnectedPlayer(value)
    if not src or type(enabled) ~= "boolean" then return false, "invalid_setting" end
    local player = VoiceServer.players[src]
    if not player or (enabled and not player.radio and not player.secondary_radio) then return false, "not_ready" end
    if (player.radio_speaker == true) ~= enabled then
        player.radio_speaker = enabled or nil
        VoiceServer.Publish(player)
    end
    return true
end

exports("setPlayerRadioSpeaker", VoiceServer.SetPlayerRadioSpeaker)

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
