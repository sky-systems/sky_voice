local supported = { ["jg-hud"] = true, vms_hud = true, ["tuff-hud"] = true }
local subscribers = {}
local last_reading
local pending

local function read_hud_state()
    local state = VoiceClient.state
    local proximity = state and not state.error and LocalPlayer.state.proximity
    local is_teamspeak = state and state.backend == "teamspeak"
    local ready = state and not state.error and
        (state.backend == "enhanced"
        or (state.backend == "legacy" and LegacyVoice and LegacyVoice.ready == true)
        or (is_teamspeak and state.teamspeak_connected == true))
    local talking = false
    if ready and not state.muted then
        if is_teamspeak then
            local plugin = VoiceClient.teamspeak_status
            talking = plugin ~= nil and plugin.talking == true and plugin.mic ~= false
        else
            local active = NetworkIsPlayerTalking(PlayerId())
            talking = not not (active and active ~= 0)
        end
    end
    return {
        ready = not not ready,
        talking = talking,
        backend = state and state.backend,
        range = proximity and proximity.distance or 0.0,
        mode = proximity and proximity.index or VoiceRanges.default_mode,
        modes = #(VoiceClient.local_modes or VoiceRanges.modes),
        muted = state ~= nil and state.muted == true,
        radio = state and state.radio or 0,
        secondary_radio = state and state.secondary_radio or 0,
        radio_active = state ~= nil and (state.transmitting == true or state.secondary_transmitting == true)
    }
end

exports("getHudVoiceState", read_hud_state)

local function publish_change()
    if pending or not next(subscribers) then return end
    pending = true
    SetTimeout(0, function()
        pending = false
        if not next(subscribers) then return end
        local reading = read_hud_state()
        if last_reading then
            local changed
            for key, value in pairs(reading) do
                if last_reading[key] ~= value then
                    changed = true
                    break
                end
            end
            if not changed and last_reading.backend == reading.backend then return end
        end
        last_reading = reading
        TriggerEvent("sky_voice:hudChanged")
    end)
end

local function update_observer()
    local state = VoiceClient.state
    VoiceClient.ObserveVoice("externalHud", next(subscribers) and state and not state.error and publish_change or nil)
end

exports("setHudVoiceUpdates", function(enabled)
    local owner = GetInvokingResource()
    if not owner or type(enabled) ~= "boolean" then return false end
    subscribers[owner] = enabled or nil
    if not next(subscribers) then last_reading = nil end
    update_observer()
    return true
end)

AddEventHandler("sky_voice:stateChanged", function()
    if not next(subscribers) then return end
    update_observer()
    publish_change()
end)

AddEventHandler("sky_voice:profileChanged", publish_change)
AddEventHandler("sky_voice:compatibility:range", publish_change)

AddEventHandler("onClientResourceStop", function(resource)
    if not subscribers[resource] then return end
    subscribers[resource] = nil
    if not next(subscribers) then last_reading = nil end
    update_observer()
end)

AddEventHandler("onClientResourceStart", function(resource)
    if not supported[resource] then return end
    local current = read_hud_state()
    if not VoiceClient.state or VoiceClient.state.error then return end
    TriggerEvent("pma-voice:setTalkingMode", current.mode)
    TriggerEvent("pma-voice:radioActive", current.radio_active)
    TriggerEvent("sky_voice:hudChanged")
end)
