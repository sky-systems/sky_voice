local resource = GetCurrentResourceName()
local game_voice
local shown_state
local shown_mode_index
local next_admin_read = 0
local select_admin
local native_output = false
local valid_outputs = { left = true, center = true, right = true }
local teamspeak_preferences_queued = false
local spatial_voice = GetResourceKvpInt("spatial_voice_disabled") == 0

local function stored_output(kind)
    local side = GetResourceKvpString(kind .. "_output")
    return valid_outputs[side] and side or "center"
end

local outputs = {
    radio = stored_output("radio"),
    secondary_radio = stored_output("secondary_radio"),
    call = stored_output("call")
}
VoiceClient.volumes = {
    radio = tonumber(GetResourceKvpString("radio_volume")) or 60,
    secondary_radio = tonumber(GetResourceKvpString("secondary_radio_volume")) or 60,
    call = tonumber(GetResourceKvpString("call_volume")) or 80,
    click_on = tonumber(GetResourceKvpString("click_on_volume")) or 60,
    click_off = tonumber(GetResourceKvpString("click_off_volume")) or 60
}
local volumes = VoiceClient.volumes

for kind, percent in pairs(volumes) do
    volumes[kind] = math.max(0, math.min(100, percent))
end

local function teamspeak_playback()
    local state = VoiceClient.state
    return state and not state.error and state.backend == "teamspeak"
end

local function editable_playback()
    local state = VoiceClient.state
    return state and not state.error and (state.backend == "legacy" or state.backend == "teamspeak")
end

function VoiceClient.SendTeamSpeakPlayback()
    if not teamspeak_playback() or teamspeak_preferences_queued then return end
    teamspeak_preferences_queued = true
    SetTimeout(120, function()
        teamspeak_preferences_queued = false
        if not teamspeak_playback() then return end
        TriggerServerEvent("sky_voice:teamspeak:playback", {
            radio = volumes.radio, secondary_radio = volumes.secondary_radio, call = volumes.call,
            radio_output = outputs.radio, secondary_radio_output = outputs.secondary_radio,
            call_output = outputs.call, spatial_voice = spatial_voice
        })
    end)
end

local function refresh_radio_output()
    local supported = teamspeak_playback()
        or (LegacyVoice and editable_playback() and VoiceCapabilities.LegacyNativeAudio()) or false
    if native_output == supported then return false end
    native_output = supported
    if not LegacyVoice then return true end
    for kind, side in pairs(outputs) do
        if kind ~= "call" and not LegacyVoice.SetRadioOutput(kind, supported and side or "center") then
            outputs[kind] = "center"
        end
    end
    return true
end

local function send_settings(open_admin)
    shown_state = VoiceClient.state
    shown_mode_index = VoiceClient.local_mode_index
    local admin = VoiceClient.admin
    local detail = shown_state and shown_state.error_detail
    local teamspeak = teamspeak_playback()
    SendNUIMessage({
        action = "sky_voice:settings",
        open = VoiceClient.settings_open == true,
        open_admin = open_admin,
        state = shown_state and {
            backend = shown_state.backend,
            mode = shown_state.mode,
            error = shown_state.error,
            error_text = detail and (VoiceText.errors[detail] or VoiceLocales.en.errors[detail]),
            teamspeak_connected = shown_state.teamspeak_connected
        },
        admin = admin and {
            modes = admin.modes, default_mode = admin.default_mode, revision = admin.revision,
            can_edit_ranges = Config.allow_ingame_range_edit ~= false,
            map = not Config.Admin or Config.Admin.Map ~= false
        },
        management_labels = VoiceText.voice_management or VoiceLocales.en.voice_management,
        profile_revision = VoiceClient.profile_revision,
        mode_version = VoiceClient.mode_version,
        labels = VoiceText,
        modes = VoiceClient.local_modes or VoiceRanges.modes,
        mode_index = shown_mode_index,
        max_proximity_distance = Config.max_proximity_distance,
        max_modes = Config.max_modes,
        hud = VoiceClient.hud,
        mic_click_mode = VoiceClient.mic_click_mode,
        playback = editable_playback() and {
            radio = volumes.radio,
            secondary_radio = teamspeak and volumes.secondary_radio or nil,
            call = volumes.call,
            radio_output = native_output and outputs.radio or nil,
            secondary_radio_output = native_output and outputs.secondary_radio or nil,
            call_output = teamspeak and outputs.call or nil,
            spatial_voice = teamspeak and (spatial_voice and "on" or "off") or nil
        },
        teamspeak = teamspeak and {
            disconnected = VoiceText.teamSpeakDisconnected or VoiceLocales.en.teamSpeakDisconnected,
            status = VoiceText.teamspeak_status or VoiceLocales.en.teamspeak_status,
            secondary_volume = VoiceText.teamSpeakSecondaryVolume or VoiceLocales.en.teamSpeakSecondaryVolume
        } or nil,
        game_voice = not teamspeak and game_voice or nil
    })
end

function VoiceClient.CloseSettings()
    if not VoiceClient.settings_open then return end
    VoiceClient.settings_open = false
    VoiceClient.CancelManagementRequest()
    VoiceClient.admin_read = nil
    select_admin = false
    SetNuiFocus(false, false)
    send_settings()
end

local function open_settings(open_admin)
    if VoiceClient.CloseTest then VoiceClient.CloseTest() end
    if not VoiceClient.settings_open then
        VoiceClient.ReleaseRadio()
        VoiceClient.Sync()
        VoiceClient.settings_open = true
        refresh_radio_output()
        game_voice = Config.Provider ~= "teamspeak" and VoiceClient.ReadGameVoiceSettings() or nil
        VoiceClient.admin = nil
        SetNuiFocus(true, true)
        send_settings()
    end

    next_admin_read = next_admin_read + 1
    VoiceClient.admin_read = next_admin_read
    select_admin = open_admin
    TriggerServerEvent("sky_voice:admin:read", next_admin_read)
end

RegisterCommand(Config.Commands.Settings, function()
    if VoiceClient.settings_open then
        VoiceClient.CloseSettings()
    else
        open_settings(false)
    end
end, false)

RegisterCommand(Config.Commands.Admin, function()
    open_settings(true)
end, false)

RegisterNUICallback("ready", function(_, cb)
    send_settings()
    TriggerEvent("sky_voice:nuiReady")
    cb({ ok = true })
end)

RegisterNUICallback("close", function(_, cb)
    VoiceClient.CloseSettings()
    cb({ ok = true })
end)

RegisterNUICallback("change", function(data, cb)
    if not VoiceClient.settings_open or type(data) ~= "table" then
        cb({ ok = false, error = "invalid_setting" })
        return
    end
    if data.kind == "mode" then
        VoiceClient.SelectMode(math.tointeger(data.value), cb)
    elseif data.kind == "hud" then
        local preference = data.value
        if type(preference) == "table" and VoiceClient.SetHudPreference(preference.key, preference.value) then
            cb({ ok = true, hud = VoiceClient.hud })
        else
            cb({ ok = false, error = "invalid_setting" })
        end
    elseif data.kind == "mic_click_mode" then
        local ok = VoiceClient.SetMicClickMode(data.value)
        cb({ ok = ok, error = not ok and "invalid_setting" or nil })
    elseif data.kind == "admin" then
        VoiceClient.Request(data.kind, data.value, cb)
    else
        cb({ ok = false, error = "invalid_setting" })
    end
end)

local function can_edit_playback(data)
    return VoiceClient.settings_open and editable_playback() and type(data) == "table"
end

RegisterNUICallback("volume", function(data, cb)
    if not can_edit_playback(data) or (data.kind ~= "radio" and data.kind ~= "call"
        and not (data.kind == "secondary_radio" and teamspeak_playback())) then
        cb({ ok = false, error = "invalid_setting" })
        return
    end

    local ok, failure = VoiceClient.SetVolume(data.kind, data.value)
    cb({ ok = ok, error = failure })
end)

function VoiceClient.GetPlaybackOutput(kind)
    return outputs[kind]
end

function VoiceClient.SetPlaybackOutput(kind, side)
    if not valid_outputs[side] or not outputs[kind] then return false, "invalid_setting" end
    local teamspeak = teamspeak_playback()
    if not native_output or (kind == "call" and not teamspeak) then return false, "unsupported_backend" end
    if not teamspeak and not LegacyVoice.SetRadioOutput(kind, side) then return false, "radio_output_unavailable" end
    outputs[kind] = side
    SetResourceKvp(kind .. "_output", side)
    VoiceClient.SendTeamSpeakPlayback()
    return true
end

RegisterNUICallback("playbackOutput", function(data, cb)
    if not can_edit_playback(data) then
        cb({ ok = false, error = "invalid_setting" })
        return
    end
    local ok, failure = VoiceClient.SetPlaybackOutput(data.kind, data.value)
    cb({ ok = ok, error = failure })
end)

RegisterNUICallback("spatialVoice", function(data, cb)
    if not can_edit_playback(data) or not teamspeak_playback() or (data.value ~= "on" and data.value ~= "off") then
        cb({ ok = false, error = "invalid_setting" })
        return
    end

    spatial_voice = data.value == "on"
    SetResourceKvpInt("spatial_voice_disabled", spatial_voice and 0 or 1)
    VoiceClient.SendTeamSpeakPlayback()
    cb({ ok = true })
end)

function VoiceClient.SetVolume(kind, value)
    local percent = tonumber(value)
    if not percent or not (percent >= 0 and percent <= 100) then return false, "invalid_setting" end
    local playback_volume = kind == "radio" or kind == "call" or kind == "secondary_radio"
    if playback_volume then
        if VoiceClient.state and VoiceClient.state.backend == "enhanced" then return false, "unsupported_backend" end
        if LegacyVoice and kind ~= "secondary_radio" then LegacyVoice.SetVolume(kind, percent) end
    end
    volumes[kind] = percent
    SetResourceKvp(("%s_volume"):format(kind), tostring(percent))
    LocalPlayer.state:set(kind, percent, true)
    if playback_volume then
        VoiceClient.SendTeamSpeakPlayback()
        if VoiceClient.settings_open then send_settings() end
    end
    return true
end

local volume_flags = { radio = "radioVolume", secondary_radio = "secondaryRadioVolume", call = "callVolume" }
local output_flags = { radio = "radioStereo", secondary_radio = "radioStereo", call = "callStereo" }

exports("getPlaybackSettings", function()
    return {
        radio = { volume = volumes.radio, output = outputs.radio },
        secondary_radio = { volume = volumes.secondary_radio, output = outputs.secondary_radio },
        call = { volume = volumes.call, output = outputs.call }
    }
end)

exports("setPlaybackVolume", function(kind, percent)
    local flag = volume_flags[kind]
    if not flag then return false, "invalid_setting" end
    local caps = VoiceClient.GetCapabilities()
    if not caps.ready then return false, caps.error end
    if not caps[flag] then return false, "unsupported_backend" end
    return VoiceClient.SetVolume(kind, percent)
end)

exports("setPlaybackOutput", function(kind, side)
    local flag = output_flags[kind]
    if not flag then return false, "invalid_setting" end
    local caps = VoiceClient.GetCapabilities()
    if not caps.ready then return false, caps.error end
    if not caps[flag] then return false, "unsupported_backend" end
    refresh_radio_output()
    return VoiceClient.SetPlaybackOutput(kind, side)
end)

AddEventHandler("sky_voice:stateChanged", function()
    local output_changed = refresh_radio_output()
    if not VoiceClient.settings_open then return end

    local state = VoiceClient.state
    if output_changed or not shown_state or not state or state.backend ~= shown_state.backend or state.error ~= shown_state.error
        or state.error_detail ~= shown_state.error_detail
        or state.mode ~= shown_state.mode or VoiceClient.local_mode_index ~= shown_mode_index
        or state.teamspeak_connected ~= shown_state.teamspeak_connected then
        send_settings()
    end
end)

AddEventHandler("sky_voice:adminChanged", function(read_id)
    if not VoiceClient.settings_open then return end
    local open_admin = read_id ~= nil and select_admin
    if read_id ~= nil then select_admin = false end
    send_settings(open_admin)
end)

AddEventHandler("sky_voice:profileChanged", function()
    if VoiceClient.settings_open then send_settings() end
end)

AddEventHandler("sky_voice:localModesChanged", function()
    if VoiceClient.settings_open then send_settings() end
end)

AddEventHandler("onClientResourceStop", function(name)
    if name == resource then VoiceClient.CloseSettings() end
end)
