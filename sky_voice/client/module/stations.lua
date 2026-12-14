local resource = GetCurrentResourceName()
local mode = Config.Megaphone.Target
if not Config.Megaphone.Enabled or (mode ~= "none" and mode ~= "ox_target") then return end

local labels = VoiceText.station
local stations = {}
for name, station in pairs(VoiceStations) do
    if station.interact then
        stations[name] = {
            name = name,
            position = station.position,
            radius = station.radius,
            bucket = station.bucket
        }
    end
end

local zones = {}
local using_target = false
local keys_running = false
local stopping = false
local prompt
local notice
local shown_text
local shown_key
local pending
local serial = 0
local next_use = 0
local target_position
local next_target_sample = 0

local function display(force)
    local message = notice and notice.text or prompt
    local key = not notice and prompt ~= nil
    if not force and shown_text == message and shown_key == key then return end
    shown_text, shown_key = message, key
    SendNUIMessage({ action = "sky_voice:stationHint", text = message, key = key })
end

local function set_prompt(text)
    if prompt == text then return end
    prompt = text
    display()
end

local function show_notice(text)
    local current = { text = text }
    notice = current
    display()
    SetTimeout(2400, function()
        if notice ~= current then return end
        notice = nil
        display()
    end)
end

RegisterNetEvent("sky_voice:stationAdminResult", function(result, command)
    if source ~= 65535 then return end
    if result == "usage" then
        show_notice(labels.admin.usage:format(command, command))
    else
        show_notice(labels.admin[result] or VoiceText.errors[result] or VoiceText.errors.invalid_setting)
    end
end)

local function available(station)
    local state = VoiceClient.state
    return stations[station.name] == station and state and not state.error and not VoiceClient.settings_open
        and (not state.megaphone or state.interactive_station)
        and (station.bucket == nil or station.bucket == state.bucket)
end

local function is_active(station)
    return VoiceClient.state and VoiceClient.state.interactive_station == station.name
end

local function use_station(station, enabled)
    local now = GetGameTimer()
    if pending or now < next_use or not available(station) then return end
    if #(GetEntityCoords(PlayerPedId()) - station.position) > station.radius then return end

    next_use = now + 400
    serial = serial + 1
    local request_id = serial
    pending = request_id
    TriggerServerEvent("sky_voice:stationRequest", station.name, enabled, request_id)
    SetTimeout(3500, function()
        if pending ~= request_id then return end
        pending = nil
        show_notice(VoiceText.errors.timeout)
    end)
end

RegisterNetEvent("sky_voice:stationResult", function(request_id, ok, failure, enabled)
    if source ~= 65535 or not pending or pending ~= request_id then return end
    pending = nil
    if not ok then
        local text = failure == "muted" and VoiceText.hud_voice.muted
        show_notice(text or labels.errors[failure] or VoiceText.errors[failure] or VoiceText.errors.invalid_setting)
    elseif using_target then
        show_notice(enabled and labels.on or labels.off)
    end
end)

local function nearest_station()
    local state = VoiceClient.state
    if not state or state.error or VoiceClient.settings_open or (state.megaphone and not state.interactive_station) then
        return nil, 750
    end
    local position = GetEntityCoords(PlayerPedId())
    local nearest, best_distance
    local delay = 750
    for _, station in pairs(stations) do
        if station.bucket == nil or station.bucket == state.bucket then
            local distance = #(position - station.position)
            if distance <= station.radius + 40 then delay = 250 end
            if distance <= station.radius and (not best_distance or distance < best_distance) then
                nearest, best_distance = station, distance
            end
        end
    end
    return nearest, delay
end

local function start_keys()
    if keys_running or using_target or stopping or not next(stations) then return end
    keys_running = true
    CreateThread(function()
        local station
        local next_scan = 0
        while not stopping and not using_target and next(stations) do
            local now = GetGameTimer()
            if now >= next_scan then
                local delay
                station, delay = nearest_station()
                next_scan = now + delay
            end

            if station and available(station) and not IsNuiFocused() and not IsPauseMenuActive() then
                set_prompt(is_active(station) and labels.stop or labels.start)
                DisableControlAction(0, 38, true)
                if IsDisabledControlJustPressed(0, 38) then use_station(station, not is_active(station)) end
                Wait(0)
            else
                set_prompt(nil)
                Wait(next_scan - now)
            end
        end
        set_prompt(nil)
        keys_running = false
    end)
end

local function can_target(station, enabled)
    if pending or not available(station) or is_active(station) ~= enabled then return false end
    local now = GetGameTimer()
    if now >= next_target_sample or not target_position then
        target_position = GetEntityCoords(PlayerPedId())
        next_target_sample = now + 100
    end
    return #(target_position - station.position) <= station.radius
end

local function add_target(station)
    local name = "sky_voice:station:" .. station.name
    local function option(suffix, label, enabled)
        return {
            name = name .. suffix,
            label = label,
            distance = station.radius * 2,
            canInteract = function() return can_target(station, enabled) end,
            onSelect = function() use_station(station, not enabled) end
        }
    end
    zones[station.name] = exports.ox_target:addSphereZone({
        coords = station.position,
        radius = station.radius,
        drawSprite = false,
        options = { option(":start", labels.start, false), option(":stop", labels.stop, true) }
    })
end

local function remove_target(name)
    local id = zones[name]
    if id and exports.ox_target:zoneExists(id) then exports.ox_target:removeZone(id) end
    zones[name] = nil
end

local function start_target()
    if using_target then return end
    using_target = true
    set_prompt(nil)
    for _, station in pairs(stations) do add_target(station) end
end

RegisterNetEvent("sky_voice:temporaryStations", function(snapshot)
    if source ~= 65535 then return end
    local target_ready = using_target and GetResourceState("ox_target") == "started"
    for name in pairs(stations) do
        if not VoiceStations[name] and not snapshot[name] then
            stations[name] = nil
            if target_ready then remove_target(name) end
        end
    end
    for name, station in pairs(snapshot) do
        if not stations[name] then
            station.name = name
            stations[name] = station
            if target_ready then add_target(station) end
        end
    end
    start_keys()
end)

AddEventHandler("onClientResourceStart", function(name)
    if name ~= resource and (name ~= "ox_target" or mode ~= "ox_target") then return end
    if mode == "ox_target" and GetResourceState("ox_target") == "started" then
        start_target()
    else
        start_keys()
    end
end)

AddEventHandler("onClientResourceStop", function(name)
    if name == "ox_target" and using_target then
        zones = {}
        using_target = false
        start_keys()
    elseif name == resource then
        stopping = true
        if using_target and GetResourceState("ox_target") == "started" then
            for name in pairs(zones) do remove_target(name) end
        end
        notice = nil
        set_prompt(nil)
        display()
    end
end)

AddEventHandler("sky_voice:nuiReady", function()
    display(true)
end)
