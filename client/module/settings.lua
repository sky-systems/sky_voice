local resource = GetCurrentResourceName()
local game_voice
local mute_hud = Config.MuteHud or {}
local mute_visible = false
local mute_duration
local mute_reason
local shown_state
local shown_mode_index
local next_admin_read = 0
local select_admin
VoiceClient.volumes = {
    radio = tonumber(GetResourceKvpString("radio_volume")) or 60,
    call = tonumber(GetResourceKvpString("call_volume")) or 80,
    click_on = tonumber(GetResourceKvpString("click_on_volume")) or 60,
    click_off = tonumber(GetResourceKvpString("click_off_volume")) or 60
}
local volumes = VoiceClient.volumes

for kind, percent in pairs(volumes) do
    volumes[kind] = math.max(0, math.min(100, percent))
    if kind == "radio" or kind == "call" then LegacyVoice.SetVolume(kind, volumes[kind]) end
end

local function send_settings(open_admin)
    shown_state = VoiceClient.state
    shown_mode_index = VoiceClient.local_mode_index
    local admin = VoiceClient.admin
    SendNUIMessage({
        action = "sky_voice:settings",
        open = VoiceClient.settings_open == true,
        open_admin = open_admin,
        state = shown_state and { backend = shown_state.backend, mode = shown_state.mode, error = shown_state.error },
        admin = admin and { modes = admin.modes, default_mode = admin.default_mode, revision = admin.revision },
        profile_revision = VoiceClient.profile_revision,
        mode_version = VoiceClient.mode_version,
        labels = VoiceText,
        modes = VoiceClient.local_modes or VoiceRanges.modes,
        mode_index = shown_mode_index,
        max_proximity_distance = Config.max_proximity_distance,
        max_modes = Config.max_modes,
        call_volume = volumes.call,
        game_voice = game_voice
    })
end

local function update_mute_hud(force)
    local state = VoiceClient.state
    local visible = mute_hud.Enabled ~= false and state ~= nil and not state.error and state.muted == true
    local duration = visible and state.mute_duration or nil
    local reason = visible and state.mute_reason or nil
    if not force and visible == mute_visible and duration == mute_duration and reason == mute_reason then return end

    mute_visible, mute_duration, mute_reason = visible, duration, reason
    SendNUIMessage({
        action = "sky_voice:muteHud",
        visible = visible,
        position = mute_hud.Position,
        duration = duration,
        reason = reason,
        labels = visible and VoiceText.mute_hud or nil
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
        if not VoiceClient.state then VoiceClient.Sync() end
        VoiceClient.settings_open = true
        game_voice = VoiceClient.ReadGameVoiceSettings()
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
        close_settings()
    else
        open_settings(false)
    end
end, false)

RegisterCommand(Config.Commands.Admin, function()
    open_settings(true)
end, false)

RegisterNUICallback("ready", function(_, cb)
    send_settings()
    update_mute_hud(true)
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
    elseif data.kind == "admin" then
        VoiceClient.Request("admin", data.value, cb)
    else
        cb({ ok = false, error = "invalid_setting" })
    end
end)

RegisterNUICallback("volume", function(data, cb)
    local state = VoiceClient.state
    if not VoiceClient.settings_open or not state or state.error or state.backend ~= "legacy"
        or type(data) ~= "table" or data.kind ~= "call" then
        cb({ ok = false, error = "invalid_setting" })
        return
    end

    local ok, failure = VoiceClient.SetVolume("call", data.value)
    cb({ ok = ok, error = failure })
end)

function VoiceClient.SetVolume(kind, value)
    local percent = tonumber(value)
    if not percent or not (percent >= 0 and percent <= 100) then return false, "invalid_setting" end
    if kind == "radio" or kind == "call" then
        if VoiceClient.state and VoiceClient.state.backend == "enhanced" then return false, "unsupported_backend" end
        LegacyVoice.SetVolume(kind, percent)
    end
    volumes[kind] = percent
    SetResourceKvp(("%s_volume"):format(kind), tostring(percent))
    LocalPlayer.state:set(kind, percent, true)
    if kind == "call" and VoiceClient.settings_open then send_settings() end
    return true
end

AddEventHandler("sky_voice:stateChanged", function()
    update_mute_hud()
    if not VoiceClient.settings_open then return end

    local state = VoiceClient.state
    if not shown_state or not state or state.backend ~= shown_state.backend or state.error ~= shown_state.error
        or state.mode ~= shown_state.mode or VoiceClient.local_mode_index ~= shown_mode_index then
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
