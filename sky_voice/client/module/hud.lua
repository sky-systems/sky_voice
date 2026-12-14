local positions = {
    "top-left", "top-center", "top-right",
    "center-left", "center", "center-right",
    "bottom-left", "bottom-center", "bottom-right"
}
local valid_positions = {}
for _, position in ipairs(positions) do valid_positions[position] = true end

local range_config = Config.RangeHud or {}
local mute_config = Config.MuteHud or {}
local defaults = {
    range_enabled = GetConvarInt("voice_enableUi", range_config.Enabled == false and 0 or 1) == 1,
    range_position = valid_positions[range_config.Position] and range_config.Position or "bottom-right",
    mute_enabled = mute_config.Enabled ~= false,
    mute_position = valid_positions[mute_config.Position] and mute_config.Position or "top-center"
}

local hud = { positions = positions }
for key, default in pairs(defaults) do
    local stored = GetResourceKvpString("hud_" .. key)
    if type(default) == "boolean" and (stored == "true" or stored == "false") then
        hud[key] = stored == "true"
    elseif valid_positions[stored] and type(default) == "string" then
        hud[key] = stored
    else
        hud[key] = default
    end
end
VoiceClient.hud = hud

local range_label
local range_distance
local range_voice = "idle"
local primary_radio, secondary_radio = 0, 0
local radio_transmitting, secondary_transmitting = false, false
local in_call = false
local mute_visible = false
local mute_duration
local mute_reason

local function radio_label(channel, label)
    if channel == 0 then return end
    local detail = tostring(channel)
    if type(channel) == "number" and (channel < 0 or #detail > 8) then detail = VoiceText.hud_radio_connected end
    return label .. " " .. detail
end

local function send_range_hud()
    local reason = VoiceText.hud_voice[range_voice] or VoiceLocales.en.hud_voice[range_voice]
    SendNUIMessage({
        action = "sky_voice:rangeHud",
        visible = hud.range_enabled and (range_label ~= nil or reason ~= nil
            or primary_radio ~= 0 or secondary_radio ~= 0 or in_call),
        position = hud.range_position,
        label = range_label,
        distance = range_distance,
        language = VoiceText.language,
        unit = VoiceText.distance_unit,
        voice_state = reason and "blocked" or range_voice,
        voice_reason = reason,
        radio = radio_label(primary_radio, VoiceText.hud_radio),
        secondary_radio = radio_label(secondary_radio, VoiceText.hud_secondary_radio),
        radio_transmitting = radio_transmitting,
        secondary_transmitting = secondary_transmitting,
        call = in_call and VoiceText.hud_call or nil
    })
end

local function set_range_voice(status)
    if range_voice == status then return end
    range_voice = status
    if hud.range_enabled then send_range_hud() end
end

local function update_range_voice(reading)
    set_range_voice(reading.status)
end

local function watch_range_voice()
    local state = VoiceClient.state
    VoiceClient.ObserveVoice("rangeHud", hud.range_enabled and state and not state.error and update_range_voice or nil)
    if not hud.range_enabled then
        range_voice = "idle"
    elseif state and state.error then
        set_range_voice("unavailable")
    elseif state and state.muted then
        set_range_voice("muted")
    end
end

if Config.Commands.RangePreview then
    local preview_until
    local preview_points

    RegisterCommand(Config.Commands.RangePreview, function()
        if not range_distance then return end
        local expires = GetGameTimer() + 3000
        if preview_until then
            preview_until = expires
            return
        end
        preview_until = expires
        if not preview_points then
            preview_points = {}
            local segments = 48
            for index = 0, segments - 1 do
                local angle = 2.0 * math.pi * index / segments
                preview_points[index + 1] = vector2(math.cos(angle), math.sin(angle))
            end
            preview_points[segments + 1] = preview_points[1]
        end

        CreateThread(function()
            local radius
            local offsets = {}
            while range_distance and GetGameTimer() < preview_until do
                if radius ~= range_distance then
                    radius = range_distance
                    for index, point in ipairs(preview_points) do
                        offsets[index] = point * radius
                    end
                end
                local ped = PlayerPedId()
                if DoesEntityExist(ped) then
                    local center = GetEntityCoords(ped)
                    local last = offsets[1]
                    for index = 2, #offsets do
                        local next_point = offsets[index]
                        DrawLine(center.x + last.x, center.y + last.y, center.z,
                            center.x + next_point.x, center.y + next_point.y, center.z, 255, 255, 255, 180)
                        last = next_point
                    end
                end
                Wait(0)
            end
            preview_until = nil
        end)
    end, false)
end

function VoiceClient.UpdateRangeHud(label, distance)
    if range_label == label and range_distance == distance then return end
    range_label, range_distance = label, distance
    if hud.range_enabled then send_range_hud() end
end

local function update_mute_hud(force)
    local state = VoiceClient.state
    local visible = hud.mute_enabled and state ~= nil and not state.error and state.mute_duration ~= nil
    local duration = visible and state.mute_duration or nil
    local reason = visible and state.mute_reason or nil
    if not force and visible == mute_visible and duration == mute_duration and reason == mute_reason then return end

    mute_visible, mute_duration, mute_reason = visible, duration, reason
    SendNUIMessage({
        action = "sky_voice:muteHud",
        visible = visible,
        position = hud.mute_position,
        duration = duration,
        reason = reason,
        labels = visible and VoiceText.mute_hud or nil
    })
end

function VoiceClient.SetHudPreference(key, value)
    if key == "reset" then
        for setting, default in pairs(defaults) do
            DeleteResourceKvp("hud_" .. setting)
            hud[setting] = default
        end
        watch_range_voice()
        send_range_hud()
        update_mute_hud(true)
        return true
    end

    local default = defaults[key]
    if default == nil or type(value) ~= type(default)
        or (type(value) == "string" and not valid_positions[value]) then
        return false
    end
    if hud[key] == value then return true end

    hud[key] = value
    if value == default then
        DeleteResourceKvp("hud_" .. key)
    else
        SetResourceKvp("hud_" .. key, tostring(value))
    end
    if key == "range_enabled" or key == "range_position" then
        if key == "range_enabled" then watch_range_voice() end
        send_range_hud()
    else
        update_mute_hud(true)
    end
    return true
end

AddEventHandler("sky_voice:nuiReady", function()
    send_range_hud()
    update_mute_hud(true)
end)

AddEventHandler("sky_voice:stateChanged", function()
    local state = VoiceClient.state
    local available = state and not state.error
    local primary = available and (state.radio_frequency or state.radio) or 0
    local secondary = available and (state.secondary_radio_frequency or state.secondary_radio) or 0
    local transmitting = primary ~= 0 and state.transmitting == true
    local secondary_active = secondary ~= 0 and state.secondary_transmitting == true
    local call_active = available and (state.call or 0) > 0 or false
    local connections_changed = primary ~= primary_radio or secondary ~= secondary_radio
        or transmitting ~= radio_transmitting or secondary_active ~= secondary_transmitting or call_active ~= in_call
    primary_radio, secondary_radio = primary, secondary
    radio_transmitting, secondary_transmitting = transmitting, secondary_active
    in_call = call_active
    watch_range_voice()
    if connections_changed and hud.range_enabled then send_range_hud() end
    update_mute_hud()
end)
