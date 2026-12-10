local resource = GetCurrentResourceName()
local game_voice
local shown_state
local shown_mode_index
local next_admin_read = 0
local select_admin
local empty_receive = {}
local native_output = false
local valid_outputs = { left = true, center = true, right = true }
local teamspeak_preferences_queued = false
local stored_activation = GetResourceKvpString("teamspeak_activation")
local activation = Config.TeamSpeak.VoiceActivation == true
if Config.TeamSpeak.AllowPlayerVoiceActivation ~= false and stored_activation then
    activation = stored_activation == "true"
end

local function stored_output(kind)
    local side = GetResourceKvpString(kind .. "_output")
    return valid_outputs[side] and side or "center"
end

local outputs = {
    radio = stored_output("radio"),
    secondary_radio = stored_output("secondary_radio")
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
    if kind == "radio" or kind == "call" then LegacyVoice.SetVolume(kind, volumes[kind]) end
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
            voice_activation = activation
        })
    end)
end

local function refresh_radio_output()
    local teamspeak = teamspeak_playback()
    local native = editable_playback() and not teamspeak and GetConvar("voice_useNativeAudio", "false")
    local supported = teamspeak or native == "true" or native == "1"
    if native_output == supported then return false end
    native_output = supported
    if teamspeak then return true end
    for kind, side in pairs(outputs) do
        if not LegacyVoice.SetRadioOutput(kind, supported and side or "center") then
            outputs[kind] = "center"
        end
    end
    return true
end

local function send_settings(open_admin)
    shown_state = VoiceClient.state
    shown_mode_index = VoiceClient.local_mode_index
    local admin = VoiceClient.admin
    SendNUIMessage({
        action = "sky_voice:settings",
        open = VoiceClient.settings_open == true,
        open_admin = open_admin,
        state = shown_state and {
            backend = shown_state.backend,
            mode = shown_state.mode,
            error = shown_state.error,
            radio_receive = shown_state.radio_receive,
            teamspeak_connected = shown_state.teamspeak_connected
        },
        admin = admin and { modes = admin.modes, default_mode = admin.default_mode, revision = admin.revision },
        profile_revision = VoiceClient.profile_revision,
        mode_version = VoiceClient.mode_version,
        labels = VoiceText,
        modes = VoiceClient.local_modes or VoiceRanges.modes,
        mode_index = shown_mode_index,
        max_proximity_distance = Config.max_proximity_distance,
        max_modes = Config.max_modes,
        hud = VoiceClient.hud,
        playback = editable_playback() and {
            radio = volumes.radio,
            secondary_radio = teamspeak_playback() and volumes.secondary_radio or nil,
            call = volumes.call,
            radio_output = native_output and outputs.radio or nil,
            secondary_radio_output = native_output and outputs.secondary_radio or nil
        },
        teamspeak = teamspeak_playback() and {
            disconnected = VoiceText.teamSpeakDisconnected or VoiceLocales.en.teamSpeakDisconnected,
            secondary_volume = VoiceText.teamSpeakSecondaryVolume or VoiceLocales.en.teamSpeakSecondaryVolume,
            voice_activation = activation,
            editable_activation = Config.TeamSpeak.AllowPlayerVoiceActivation ~= false
        } or nil,
        game_voice = not teamspeak_playback() and game_voice or nil
    })
end

local function close_settings()
    if not VoiceClient.settings_open then return end
    VoiceClient.settings_open = false
    VoiceClient.admin_read = nil
    select_admin = false
    SetNuiFocus(false, false)
    send_settings()
end

local function open_settings(open_admin)
    if not VoiceClient.settings_open then
        VoiceClient.ReleaseRadio()
        VoiceClient.Sync()
        VoiceClient.settings_open = true
        refresh_radio_output()
        game_voice = VoiceClient.ReadGameVoiceSettings()
        VoiceClient.admin = nil
        SetNuiFocus(true, true)
        send_settings()
    end

    if Config.allow_ingame_range_edit == false then return end
    next_admin_read = next_admin_read + 1
    VoiceClient.admin_read = next_admin_read
    select_admin = open_admin
    TriggerServerEvent("sky_voice:admin:read", next_admin_read)
end

RegisterCommand(Config.Commands.Settings, function()
    if VoiceClient.settings_open then
        close_settings()
    else
        open_settings(false)
    end
end, false)

if Config.allow_ingame_range_edit ~= false then
    RegisterCommand(Config.Commands.Admin, function()
        open_settings(true)
    end, false)
end

RegisterNUICallback("ready", function(_, cb)
    send_settings()
    TriggerEvent("sky_voice:nuiReady")
    cb({ ok = true })
end)

RegisterNUICallback("close", function(_, cb)
    close_settings()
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
    elseif data.kind == "admin" or data.kind == "radio_receive" then
        VoiceClient.Request(data.kind, data.value, cb)
    else
        cb({ ok = false, error = "invalid_setting" })
    end
end)

local function can_edit_playback(data)
    return VoiceClient.settings_open and editable_playback() and type(data) == "table"
end

RegisterNUICallback("teamspeakActivation", function(data, cb)
    if not can_edit_playback(data) or not teamspeak_playback()
        or Config.TeamSpeak.AllowPlayerVoiceActivation == false or type(data.enabled) ~= "boolean" then
        cb({ ok = false, error = "invalid_setting" })
        return
    end
    activation = data.enabled
    SetResourceKvp("teamspeak_activation", tostring(activation))
    VoiceClient.SendTeamSpeakPlayback()
    cb({ ok = true })
end)

RegisterNUICallback("volume", function(data, cb)
    if not can_edit_playback(data) or (data.kind ~= "radio" and data.kind ~= "call"
        and not (data.kind == "secondary_radio" and teamspeak_playback())) then
        cb({ ok = false, error = "invalid_setting" })
        return
    end

    local ok, failure = VoiceClient.SetVolume(data.kind, data.value)
    cb({ ok = ok, error = failure })
end)

RegisterNUICallback("radioOutput", function(data, cb)
    if not can_edit_playback(data) or not valid_outputs[data.value] or not outputs[data.kind] then
        cb({ ok = false, error = "invalid_setting" })
        return
    end
    if not native_output then
        cb({ ok = false, error = "unsupported_backend" })
        return
    end
    if not teamspeak_playback() and not LegacyVoice.SetRadioOutput(data.kind, data.value) then
        cb({ ok = false, error = "radio_output_unavailable" })
        return
    end

    outputs[data.kind] = data.value
    SetResourceKvp(data.kind .. "_output", data.value)
    VoiceClient.SendTeamSpeakPlayback()
    cb({ ok = true })
end)

function VoiceClient.SetVolume(kind, value)
    local percent = tonumber(value)
    if not percent or not (percent >= 0 and percent <= 100) then return false, "invalid_setting" end
    local playback_volume = kind == "radio" or kind == "call" or kind == "secondary_radio"
    if playback_volume then
        if VoiceClient.state and VoiceClient.state.backend == "enhanced" then return false, "unsupported_backend" end
        if not teamspeak_playback() and kind ~= "secondary_radio" then LegacyVoice.SetVolume(kind, percent) end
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

AddEventHandler("sky_voice:stateChanged", function()
    local output_changed = refresh_radio_output()
    if not VoiceClient.settings_open then return end

    local state = VoiceClient.state
    local receive = state and state.radio_receive or empty_receive
    local previous = shown_state and shown_state.radio_receive or empty_receive
    if output_changed or not shown_state or not state or state.backend ~= shown_state.backend or state.error ~= shown_state.error
        or state.mode ~= shown_state.mode or VoiceClient.local_mode_index ~= shown_mode_index
        or state.teamspeak_connected ~= shown_state.teamspeak_connected
        or receive.radio ~= previous.radio or receive.secondary_radio ~= previous.secondary_radio then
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
    if name == resource then close_settings() end
end)
