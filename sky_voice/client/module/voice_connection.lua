local config = Config.VoiceConnection
if config.Mode ~= "floating" and config.Mode ~= "fullscreen" then return end

local fullscreen = config.Mode == "fullscreen"
local teamspeak = Config.Provider == "teamspeak"
VoiceClient.show_connection_notice = true
local checks = config.Checks or {}
local default_text = VoiceLocales.en.voice_connection
local local_text = VoiceText.voice_connection or default_text
local team_text = VoiceText.teamspeak_status or VoiceLocales.en.teamspeak_status
local position = "bottom-center"
for _, value in ipairs(VoiceClient.hud.positions) do
    if value == config.Position then position = value end
end

local function milliseconds(value, fallback)
    local number = math.tointeger(value)
    return number and math.max(0, number) or fallback
end

local join_grace = milliseconds(config.JoinGraceMs, 12000)
local disconnect_grace = milliseconds(config.DisconnectGraceMs, 2500)
local tip_keys = {
    not_ready = { "reconnect" },
    voice_off = { "native_menu", "enable_voice" },
    mic_off = { "native_menu", "enable_mic" },
    legacy_disconnected = { "reconnect" },
    plugin_unreachable = { "ts_plugin", "ts_connect" },
    plugin_update = { "ts_update" },
    version_mismatch = { "support" },
    server_unavailable = { "ts_connect" },
    channel_unavailable = { "ts_channel", "support" },
    session_failed = { "ts_connect", "reconnect" },
    paused = { "ts_channel" },
    ts_mic_off = { "ts_unmute" },
    ts_output_off = { "ts_unmute" },
    connecting = { "ts_connect" }
}
local headings = {
    voice_off = "voice_off",
    mic_off = "mic_off",
    ts_mic_off = "mic_off",
    ts_output_off = "ts_output_off",
    plugin_unreachable = "ts_disconnected",
    plugin_update = "ts_update_required",
    version_mismatch = "ts_disconnected",
    server_unavailable = "ts_disconnected",
    channel_unavailable = "ts_channel_unavailable",
    session_failed = "ts_disconnected",
    paused = "ts_paused"
}
local titles = VoiceText.hud_voice or VoiceLocales.en.hud_voice
local descriptions = VoiceText.errors

local info_fields = {
    connecting = "address",
    plugin_unreachable = "address",
    server_unavailable = "address",
    channel_unavailable = "channel",
    session_failed = "address",
    paused = "channel"
}

local function optional_text(value)
    if type(value) == "string" then return value:match("^%s*(%S.-)%s*$") end
end

local team_info = {
    address = { label = local_text.ts_address, value = optional_text(config.TeamSpeakAddress) },
    channel = { label = local_text.ts_channel_label, value = optional_text(config.TeamSpeakChannel) }
}

local diagnostic
local active_at
local issue_at
local issue
local ready = false
local serial = 0
local presented
local rendered

local function read_issue()
    local state = VoiceClient.state
    if not state then return "not_ready" end
    if state.error then return state.error_detail or state.error end
    if state.backend == "teamspeak" then
        if state.teamspeak_error == "not_ready" then return "connecting" end
        if state.teamspeak_error then return "server_setup" end
        if not state.teamspeak_connected then
            if diagnostic == "paused" and checks.PausedChannel ~= true then return nil end
            return diagnostic or "plugin_unreachable"
        end
        local audio = VoiceClient.teamspeak_status
        if audio and checks.TeamSpeakOutput == true and audio.sound == false then return "ts_output_off" end
        if audio and checks.Microphone == true and audio.mic == false then return "ts_mic_off" end
        return nil
    end

    local voice_enabled, mic_enabled = VoiceClient.ReadGameVoiceProfile()
    if voice_enabled == false then return "voice_off" end
    if state.backend == "enhanced" and not VoiceClient.IsProximityReady(state) then return "not_ready" end
    if state.backend == "legacy" and not (LegacyVoice and LegacyVoice.ready) then return "legacy_disconnected" end
    if mic_enabled == false and checks.Microphone == true then return "mic_off" end
end

local function present(reason)
    if not ready or presented == reason then return end
    presented = reason
    rendered = nil
    serial = serial + 1
    if not reason then
        SendNUIMessage({ action = "sky_voice:voiceConnection", open = false })
        return
    end

    local heading = headings[reason] or "unavailable"
    local default_title = titles[heading] or local_text[heading] or default_text[heading]
    if reason == "connecting" or reason == "not_ready" then default_title = VoiceText.connecting end
    local body
    if reason ~= "connecting" and reason ~= "not_ready" and reason ~= "ts_output_off" then
        body = local_text[reason] or default_text[reason] or team_text[reason] or descriptions[reason] or VoiceLocales.en.errors[reason]
    end
    local override = config.Messages and config.Messages[reason]
    if type(override) ~= "table" then override = {} end
    local tips = {}
    if config.ShowTips ~= false then
        if type(override.Tips) == "table" then
            tips = override.Tips
        else
            for _, key in ipairs(tip_keys[reason] or { "support" }) do
                tips[#tips + 1] = local_text[key] or default_text[key]
            end
        end
    end
    local info_kind = teamspeak and info_fields[reason]
    local info = info_kind and team_info[info_kind]
    SendNUIMessage({
        action = "sky_voice:voiceConnection",
        open = true,
        revision = serial,
        mode = config.Mode,
        position = position,
        style = config.Style,
        language = VoiceText.language,
        title = type(override.Title) == "string" and override.Title ~= "" and override.Title or default_title,
        description = type(override.Description) == "string" and override.Description or body,
        tips = tips,
        info = info and info.value and { kind = info_kind, label = info.label, value = info.value } or nil,
        help = config.HelpText,
        lockHint = fullscreen and local_text.lock_hint or nil
    })
end

AddEventHandler("sky_voice:nuiReady", function()
    ready = true
    diagnostic = nil
    rendered = nil
    presented = nil
end)

if fullscreen then
    RegisterNUICallback("voiceConnectionShown", function(data, cb)
        if type(data) == "table" and data.revision == serial and presented then rendered = serial end
        cb({ ok = true })
    end)
end

if teamspeak then
    RegisterNUICallback("voiceConnectionDiagnostic", function(data, cb)
        if type(data) == "table" then
            local status = data.status
            if status == false then
                diagnostic = nil
            elseif status == "connecting" or (type(status) == "string" and team_text[status]) then
                diagnostic = status
            end
        end
        cb({ ok = true })
    end)
end

CreateThread(function()
    local next_check = 0
    local next_sync = 0
    while true do
        local now = GetGameTimer()
        if now >= next_check then
            if not NetworkIsPlayerActive(PlayerId()) then
                active_at, issue_at, issue = nil, nil, nil
                next_sync = 0
            elseif active_at or (IsScreenFadedIn() and not IsPauseMenuActive() and not IsNuiFocused()) then
                active_at = active_at or now
                issue = read_issue()
                issue_at = issue and (issue_at or now) or nil
                if issue == "not_ready" and now - active_at >= join_grace and now >= next_sync then
                    VoiceClient.Sync()
                    next_sync = now + 20000
                end
            end
            next_check = now + (issue and 350 or 1000)
        end

        local eligible = issue_at and now - active_at >= join_grace and now - issue_at >= disconnect_grace
        local visible = eligible and not IsPauseMenuActive() and not IsNuiFocused() and IsScreenFadedIn()
        present(visible and issue or nil)
        if visible and fullscreen and rendered == serial then
            DisableAllControlActions(0)
            EnableControlAction(0, 199, true) -- Pause on controller and keyboard.
            EnableControlAction(0, 200, true) -- Alternate pause control (Esc).
            Wait(0)
        else
            Wait(issue and 175 or 1000)
        end
    end
end)
