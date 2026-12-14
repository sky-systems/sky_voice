local config = Config.TeamSpeak
local profiles = VoiceTeamSpeakProfiles
local acoustics = profiles.acoustics
local filters = profiles.filters
local clients = VoiceTeamSpeak.clients
local interval = math.max(80, math.min(500, math.tointeger(config.UpdateMs) or 120))
local speaker_distance = math.max(0.5, math.min(32.0, tonumber(config.SpeakerDistance) or 8.0))
local default_audio = {
    radio = 0.6, secondary_radio = 0.6, call = 0.8, radio_output = 0, secondary_radio_output = 0,
    call_output = 0, spatial_voice = true
}
local slots = {
    { key = "radio", members = "members", output = "radio_output", signal = "radio_signal" },
    { key = "secondary_radio", members = "listeners", output = "secondary_radio_output", signal = "secondary_radio_signal" }
}
local cell_size = 32
local tower_revision = 0
local published_roster_revision

local function each_nearby(grids, bucket, position, distance, visit)
    local grid = grids[bucket]
    if not grid then return end
    local x, y = position.x, position.y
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

local function index_player(grids, entry)
    local grid = grids[entry.bucket]
    if not grid then
        grid = { list = {}, cells = {} }
        grids[entry.bucket] = grid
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

local function spatial_mix(position, bucket, listener, reach)
    if not position or not listener.position or bucket ~= listener.bucket then return end
    local offset = position - listener.position
    local distance = #offset
    if reach and distance > reach then return end
    local gain = reach and (1.0 - 0.8 * distance / reach) or 1.0
    if not listener.audio.spatial_voice then return gain, 0.0 end
    local side = (offset.x * listener.right_x + offset.y * listener.right_y) / math.max(distance, 0.5)
    local pan = math.abs(side) > 0.1 and side * 0.75 or 0.0
    return gain, pan
end

local function acoustic_rule(sender, listener)
    local from, to = sender.player, listener.player
    local indoors = from.teamspeak_inside and to.teamspeak_inside
    if acoustics.Floors and indoors and math.abs(sender.position.z - listener.position.z) >= acoustics.Floors.height then
        return acoustics.Floors
    end
    if acoustics.Rooms and from.teamspeak_inside ~= nil and to.teamspeak_inside ~= nil then
        if from.teamspeak_inside ~= to.teamspeak_inside
            or (indoors and from.teamspeak_room ~= 0 and to.teamspeak_room ~= 0 and from.teamspeak_room ~= to.teamspeak_room) then
            return acoustics.Rooms
        end
    end
    if acoustics.Vehicles and sender.vehicle ~= listener.vehicle
        and (sender.vehicle == 0 or listener.vehicle == 0 or acoustics.Vehicles.different) then
        return acoustics.Vehicles
    end
end

if acoustics.Rooms or acoustics.Floors then
    RegisterNetEvent("sky_voice:teamspeak:acoustics", function(inside, value)
        local player = clients[tonumber(source)]
        local room = type(value) == "number" and math.tointeger(value)
        if not player or type(inside) ~= "boolean" or not room or room < -2147483648 or room > 4294967295 then return end
        local now = GetGameTimer()
        if player.last_acoustic_report and now - player.last_acoustic_report < 100 then return end
        player.last_acoustic_report = now
        player.teamspeak_inside = inside
        player.teamspeak_room = inside and (room & 0xFFFFFFFF) or 0
    end)
end

local function add_route(sender, listener, gain, pan, filter)
    if listener.player.deafened then return false end
    if sender == listener or not (gain > 0) or listener.incoming[sender.source] then return false end
    local audible_gain = math.floor(gain * 100 + 0.5) / 100
    if audible_gain == 0.0 then audible_gain = gain end
    listener.incoming[sender.source] = { sender.source, audible_gain, math.floor(pan * 100 + 0.5) / 100, filter }
    sender.targets[#sender.targets + 1] = listener.source
    return true
end

local function tower_signal(entry, network)
    if not entry.position then return 0 end
    local player = entry.player
    local cache = player.tower_signals
    if not cache or cache.position ~= entry.position or cache.bucket ~= entry.bucket
        or cache.revision ~= tower_revision or cache.networks ~= profiles.coverage_revision then
        cache = {
            position = entry.position, bucket = entry.bucket, revision = tower_revision,
            networks = profiles.coverage_revision, signals = {}
        }
        player.tower_signals = cache
    end
    if cache.signals[network] ~= nil then return cache.signals[network] end

    local nearest
    local x, y, z = entry.position.x, entry.position.y, entry.position.z
    for _, tower in ipairs(network) do
        if tower.enabled and (tower.bucket == nil or tower.bucket == entry.bucket) then
            local dx, dy, dz = x - tower.position.x, y - tower.position.y, z - tower.position.z
            local distance_squared = dx * dx + dy * dy + dz * dz
            if distance_squared <= tower.distance_squared then
                local ratio = distance_squared / tower.distance_squared
                if not nearest or ratio < nearest then nearest = ratio end
                if nearest == 0 then break end
            end
        end
    end
    local strength = nearest and math.max(0.01, 1.0 - math.sqrt(nearest)) or 0.0
    cache.signals[network] = strength
    return strength
end

local function radio_strength(rule, sender, listener, transmit_strength)
    if rule.mode == "global" then return 1.0 end
    if not listener.position or sender.bucket ~= listener.bucket then return 0 end
    if rule.mode == "tower" then return math.min(transmit_strength, tower_signal(listener, rule.network)) end
    local distance = #(sender.position - listener.position)
    if distance > rule.distance then return 0 end
    return math.max(0.01, 1.0 - distance / rule.distance)
end

local function route_radio_listener(sender, listener, slot, rule, transmit_strength, position_audio, reach, filter)
    if not listener or listener == sender then return end
    local strength = radio_strength(rule, sender, listener, transmit_strength)
    if strength <= 0 then return end

    local gain, pan = 1.0, 0.0
    if position_audio then gain, pan = spatial_mix(sender.position, sender.bucket, listener, reach) end
    if not gain then return end

    local audio = listener.audio
    local fade = rule.fade and (0.25 + 0.75 * strength) or 1.0
    if audio[slot.output] ~= 0 then pan = audio[slot.output] end
    if not add_route(sender, listener, gain * audio[slot.key] * fade, pan, filter) then return end
    if sender.talking then
        listener[slot.signal] = math.max(listener[slot.signal] or 0, math.floor(strength * 100 + 0.5))
    end
    return fade
end

local function radio_rule(room)
    if not room.coverage then room.coverage = profiles.RadioRule(room.id) end
    return room.coverage
end

local function route_radio(online, grids, sender, room)
    local rule = radio_rule(room)
    local transmit_strength = rule.mode == "tower" and tower_signal(sender, rule.network) or 1.0
    if transmit_strength <= 0 then return end
    local use_position = room.profile.mode == 1
    local reach = use_position and rule.mode == "global" and math.min(room.profile.distance, sender.range) or nil
    local filter = sender.test_filters.Radio or sender.effects.Radio or rule.filter
    local speakers

    for _, slot in ipairs(slots) do
        local members = room[slot.members]
        if members then
            for src in pairs(members) do
                local listener = online[src]
                local fade = route_radio_listener(sender, listener, slot, rule, transmit_strength, use_position, reach, filter)
                if fade and listener.position and listener.player.radio_speaker then
                    if not speakers then speakers = {} end
                    speakers[listener] = fade
                end
            end
        end
    end

    if not speakers then return end
    local speaker_filter = sender.test_filters.RadioSpeaker or sender.effects.RadioSpeaker or filters.RadioSpeaker
    for holder, fade in pairs(speakers) do
        each_nearby(grids, holder.bucket, holder.position, speaker_distance, function(other)
            if room.members[other.source] ~= nil or (room.listeners and room.listeners[other.source] ~= nil) then return end
            local gain, pan = spatial_mix(holder.position, holder.bucket, other, speaker_distance)
            if gain then add_route(sender, other, gain * fade, pan, speaker_filter) end
        end)
    end
end

local function route_call(online, grids, sender, room)
    local reach = room.profile.mode == 1 and math.min(room.profile.distance, sender.range) or nil
    local filter = sender.test_filters.Call or sender.effects.Call or filters.Call
    local speaker_filter = sender.test_filters.CallSpeaker or sender.effects.CallSpeaker or filters.CallSpeaker
    for src in pairs(room.members) do
        local holder = online[src]
        if holder and holder ~= sender then
            local gain, pan = 1.0, 0.0
            if reach then gain, pan = spatial_mix(sender.position, sender.bucket, holder, reach) end
            if holder.audio.call_output ~= 0 then pan = holder.audio.call_output end
            local received = gain and add_route(sender, holder, gain * holder.audio.call, pan, filter)
            if received and holder.position and holder.player.call_speaker then
                each_nearby(grids, holder.bucket, holder.position, speaker_distance, function(other)
                    if room.members[other.source] ~= nil then return end
                    local output_gain, output_pan = spatial_mix(holder.position, holder.bucket, other, speaker_distance)
                    if output_gain then
                        add_route(sender, other, output_gain * other.audio.call, output_pan, speaker_filter)
                    end
                end)
            end
        end
    end
end

local function route_announcement(grids, sender, megaphone)
    local station = VoiceStations[megaphone.station]
    if not station or megaphone.bucket ~= sender.bucket or #(sender.position - station.position) > station.radius then return end
    local group = profiles.speaker_groups[megaphone.speaker_group]
    local best = {}
    for _, speaker in ipairs(group.speakers) do
        if speaker.volume > 0 then
            each_nearby(grids, sender.bucket, speaker.position, speaker.distance, function(listener)
                if listener == sender or listener.incoming[sender.source] then return end
                local gain, pan = spatial_mix(speaker.position, sender.bucket, listener, speaker.distance)
                if not gain then return end
                gain = gain * speaker.volume
                local route = best[listener]
                if not route or gain > route.gain then best[listener] = { gain = gain, pan = pan } end
            end)
        end
    end
    local filter = sender.test_filters.Announcement or sender.effects.Announcement or group.filter
    for listener, route in pairs(best) do
        add_route(sender, listener, route.gain, route.pan, filter)
    end
end

local function send_radio_signals(entry)
    local player = entry.player
    local signals = player.teamspeak_radio_signals
    local changed = false
    for _, slot in ipairs(slots) do
        local room = player[slot.key]
        local previous = signals and signals[slot.key]
        if room then
            local rule = radio_rule(room)
            local coverage
            if rule.mode == "tower" then coverage = math.floor(tower_signal(entry, rule.network) * 100 + 0.5)
            elseif rule.mode == "global" then coverage = 100 end
            local strength = entry[slot.signal]
            if not previous or previous.channel ~= room.id or previous.coverage ~= coverage or previous.signal ~= strength then
                if not signals then signals = {} end
                signals[slot.key] = { channel = room.id, mode = rule.mode, coverage = coverage, signal = strength, receiving = strength ~= nil }
                changed = true
            end
        elseif previous then
            signals[slot.key] = nil
            changed = true
        end
    end
    if not changed then return end
    player.teamspeak_radio_signals = next(signals) and signals or nil
    TriggerClientEvent("sky_voice:teamspeak:radioSignal", player.source, signals.radio or false, signals.secondary_radio or false)
end

exports("getPlayerRadioSignal", function(value, slot)
    local src = VoiceServer.ConnectedPlayer(value)
    local player = src and clients[src]
    slot = slot or "radio"
    local room = player and (slot == "radio" or slot == "secondary_radio") and player[slot]
    local state = room and player.teamspeak_radio_signals and player.teamspeak_radio_signals[slot]
    if state and state.channel == room.id then
        return { channel = state.channel, mode = state.mode, coverage = state.coverage, signal = state.signal, receiving = state.receiving }
    end
end)

exports("setRadioTowerEnabled", function(name, enabled)
    local tower = type(name) == "string" and profiles.towers[name]
    if not tower or type(enabled) ~= "boolean" then return false, "invalid_setting" end
    if tower.enabled ~= enabled then
        tower.enabled = enabled
        tower_revision = tower_revision + 1
    end
    return true
end)

local no_effects = {}

local function frame_changed(last, targets, incoming, forced, range)
    if not last or last[5] ~= forced or last[6] ~= range or #last[3] ~= #targets or #last[4] ~= #incoming then
        return true
    end
    for i, target in ipairs(targets) do
        if last[3][i] ~= target then return true end
    end
    for i, route in ipairs(incoming) do
        local previous = last[4][i]
        if previous[1] ~= route[1] or previous[2] ~= route[2]
            or previous[3] ~= route[3] or previous[4] ~= route[4] then return true end
    end
    return false
end

local function update()
    local online, grids = {}, {}
    for src, player in pairs(clients) do
        local ped = GetPlayerPed(src)
        local entry = {
            source = src, player = player, range = VoiceServer.ProximityDistance(player),
            audio = player.teamspeak_audio or default_audio,
            talking = player.teamspeak_status and player.teamspeak_status.talking,
            targets = {}, incoming = {},
            test_filters = player.test_voice_effects or no_effects,
            effects = player.voice_effects or no_effects
        }
        online[src] = entry
        if ped and ped ~= 0 and DoesEntityExist(ped) then
            entry.position = GetEntityCoords(ped)
            entry.bucket = GetPlayerRoutingBucket(src)
            if acoustics.Vehicles then entry.vehicle = GetVehiclePedIsIn(ped, false) or 0 end
            if entry.audio.spatial_voice then
                local heading = math.rad(GetEntityHeading(ped))
                entry.right_x, entry.right_y = math.cos(heading), math.sin(heading)
            end
            index_player(grids, entry)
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
                if player.call and player.call.members[sender.source] then route_call(online, grids, sender, player.call) end
                local megaphone = player.megaphone
                if megaphone and megaphone.speaker_group then route_announcement(grids, sender, megaphone) end
                local route = megaphone and not megaphone.speaker_group and "Megaphone" or "Proximity"
                local test_filter = sender.test_filters[route]
                local profile = route == "Megaphone" and VoiceEffects.teamspeak_ids[megaphone.effect]
                local filter = test_filter or sender.effects[route] or profile or filters[route]
                each_nearby(grids, sender.bucket, sender.position, sender.range, function(other)
                    if other == sender or other.incoming[sender.source] then return end
                    local gain, pan = spatial_mix(sender.position, sender.bucket, other, sender.range)
                    if not gain then return end
                    local rule = acoustic_rule(sender, other)
                    if rule then add_route(sender, other, gain * rule.volume, pan, test_filter or sender.effects[route] or rule.filter)
                    else add_route(sender, other, gain, pan, filter) end
                end)
            end
        end
    end

    local frames
    local roster_revision = VoiceTeamSpeak.roster_revision
    local roster_changed = roster_revision ~= published_roster_revision
    published_roster_revision = roster_revision
    for src, entry in pairs(online) do
        local player = entry.player
        local incoming = {}
        for _, route in pairs(entry.incoming) do incoming[#incoming + 1] = route end
        table.sort(incoming, function(a, b) return a[1] < b[1] end)
        table.sort(entry.targets)
        local receiving, secondary = entry.radio_signal ~= nil, entry.secondary_radio_signal ~= nil
        local activity = (receiving and 1 or 0) + (secondary and 2 or 0)
        if activity ~= player.teamspeak_radio_activity then
            player.teamspeak_radio_activity = activity
            TriggerClientEvent("sky_voice:teamspeak:radioActivity", src, receiving, secondary)
        end
        send_radio_signals(entry)
        local forced = not player.muted and (player.transmitting or player.secondary_transmitting == true)
        if roster_changed or frame_changed(player.routing_frame, entry.targets, incoming, forced, entry.range) then
            local frame = { src, player.teamspeak_bridge.lease, entry.targets, incoming, forced, entry.range }
            player.routing_frame = frame
            frames = frames or {}
            frames[#frames + 1] = frame
        end
    end
    if frames then TriggerEvent("sky_voice:ts3:frames", frames) end
end

CreateThread(function()
    Wait(0)
    TriggerEvent("sky_voice:ts3:boot", config.ServerUid, config.ChannelId)
    while true do
        if next(clients) then
            update()
            Wait(interval)
        else
            Wait(400)
        end
    end
end)
