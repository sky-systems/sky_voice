local resource = GetCurrentResourceName()
local enabled = not IsOriginalVoiceResourceStarted("saltychat")
local published = {}
local radio_kinds = { "radio", "secondary_radio" }
local radio_channels = { radio = 0, secondary_radio = 0 }
local radio_senders = { radio = {}, secondary_radio = {} }
local published_channels = {}
local teamspeak_primary_receive, teamspeak_secondary_receive = false, false
local own_server_id

local function publish(event, value)
    if not enabled or value == nil or published[event] == value then return end
    published[event] = value
    TriggerEvent(event, value)
end

function VoiceClient.PublishSaltyRange(distance, selected, modes)
    if not enabled then return end
    if published.modes == modes and published.selected == selected and published.distance == distance then return end
    published.modes, published.selected = modes, selected

    local index = selected - 1
    if modes[selected].distance ~= distance then
        index = -1
        for candidate, mode in ipairs(modes) do
            if mode.distance == distance then
                index = candidate - 1
                break
            end
        end
    end
    local count = #modes
    if published.distance == distance and published.range_index == index and published.range_count == count then return end
    published.distance, published.range_index, published.range_count = distance, index, count
    TriggerEvent("SaltyChat_VoiceRangeChanged", distance, index, count)
end

function VoiceClient.CompatibilityRadioFrequency(kind)
    local state = VoiceClient.state
    local channel = state and not state.error and state[kind]
    if not channel or channel == 0 then return "0" end
    return state[kind .. "_frequency"] or tostring(channel)
end

function VoiceClient.SetCompatibleRadio(kind, frequency)
    if kind ~= "radio" and kind ~= "secondary_radio" then return false, "unsupported_channel" end
    if frequency == nil or frequency == false then frequency = "0" end
    if type(frequency) ~= "number" and type(frequency) ~= "string" then return false, "invalid_setting" end
    if not VoiceClient.state or VoiceClient.state.error then return false, "not_ready" end
    TriggerServerEvent("sky_voice:compatibility:radio", kind, frequency)
    return true
end

local function publish_radio()
    local state = VoiceClient.state
    local receiving = next(radio_senders.radio) ~= nil
    local secondary = next(radio_senders.secondary_radio) ~= nil
    if state and state.backend == "teamspeak" then
        receiving = state.teamspeak_connected == true and teamspeak_primary_receive
        secondary = state.teamspeak_connected == true and teamspeak_secondary_receive
    end
    VoiceClient.UpdateMicClickReception(receiving or secondary)

    if not enabled then return end
    for _, kind in ipairs(radio_kinds) do
        local frequency = VoiceClient.CompatibilityRadioFrequency(kind)
        if published_channels[kind] ~= frequency then
            published_channels[kind] = frequency
            TriggerEvent("SaltyChat_RadioChannelChanged", frequency ~= "0" and frequency or nil, kind == "radio")
        end
    end
    local transmitting = radio_channels.radio ~= 0 and state and state.transmitting == true or false
    local secondary_transmitting = radio_channels.secondary_radio ~= 0 and state and state.secondary_transmitting == true or false
    if published.radio_receiving == receiving and published.radio_transmit == transmitting
        and published.secondary_receiving == secondary and published.secondary_transmit == secondary_transmitting then return end
    published.radio_receiving, published.radio_transmit = receiving, transmitting
    published.secondary_receiving, published.secondary_transmit = secondary, secondary_transmitting
    TriggerEvent("SaltyChat_RadioTrafficStateChanged", receiving, transmitting, secondary, secondary_transmitting)
end

local function sync_senders(kind, members)
    local senders = {}
    for player_src, active in pairs(members) do
        local id = tonumber(player_src)
        if id and id ~= own_server_id and active then senders[id] = true end
    end
    local previous = radio_senders[kind]
    radio_senders[kind] = senders
    for id in pairs(previous) do
        if not senders[id] then TriggerEvent("sky_voice:compatibility:radioPeer", kind, id, false) end
    end
    for id in pairs(senders) do
        if not previous[id] then TriggerEvent("sky_voice:compatibility:radioPeer", kind, id, true) end
    end
    publish_radio()
end

local function update_sender(kind, player_src, active)
    if radio_channels[kind] == 0 then return end
    local id = tonumber(player_src)
    if not id or id == own_server_id then return end
    if (radio_senders[kind][id] == true) == (active == true) then return end
    radio_senders[kind][id] = active and true or nil
    TriggerEvent("sky_voice:compatibility:radioPeer", kind, id, active == true)
    publish_radio()
end

RegisterNetEvent("sky_voice:roster", function(kind, room, members)
    if source ~= 65535 or not radio_channels[kind] or room ~= radio_channels[kind] then return end
    sync_senders(kind, members)
end)
RegisterNetEvent("sky_voice:member", function(kind, room, player_src, active)
    if source ~= 65535 or kind ~= "radio" then return end
    if room == radio_channels.radio then
        update_sender("radio", player_src, active)
    elseif room == radio_channels.secondary_radio then
        update_sender("secondary_radio", player_src, active)
    end
end)

RegisterNetEvent("sky_voice:teamspeak:radioActivity", function(primary, secondary)
    if source ~= 65535 then return end
    teamspeak_primary_receive, teamspeak_secondary_receive = primary, secondary
    publish_radio()
end)

local function publish_voice(reading)
    publish("SaltyChat_MicEnabledChanged", reading.mic_enabled)
    publish("SaltyChat_SoundEnabledChanged", reading.voice_enabled)
    if reading.voice_enabled == false or reading.volume ~= nil or (reading.teamspeak and reading.voice_enabled ~= nil) then
        publish("SaltyChat_SoundStateChanged", reading.voice_enabled == false or reading.volume == 0)
    end
    publish("SaltyChat_PluginStateChanged", reading.ready and 2 or 0)
    if reading.mic_muted or reading.mic_enabled ~= nil then
        publish("SaltyChat_MicStateChanged", reading.mic_muted)
    end
    publish("SaltyChat_TalkStateChanged", reading.talking)
end

local function update_state()
    local state = VoiceClient.state
    local available = state and not state.error
    for _, kind in ipairs(radio_kinds) do
        local channel = available and state[kind] or 0
        if channel ~= radio_channels[kind] then
            radio_channels[kind] = channel
            for id in pairs(radio_senders[kind]) do
                TriggerEvent("sky_voice:compatibility:radioPeer", kind, id, false)
            end
            radio_senders[kind] = {}
            if channel ~= 0 then own_server_id = GetPlayerServerId(PlayerId()) end
        end
    end
    publish_radio()
    if available and enabled then
        VoiceClient.ObserveVoice("saltychat", publish_voice)
    else
        VoiceClient.ObserveVoice("saltychat")
        publish("SaltyChat_PluginStateChanged", 0)
        publish("SaltyChat_TalkStateChanged", false)
    end
end

local sound_cues = { mic_click_on = true, mic_click_off = false }

local salty = {
    PlaySound = function(name, loop)
        if type(name) ~= "string" or loop == true then return false, "unsupported_sound" end
        local active = sound_cues[name:gsub("%.wav$", "")]
        if active == nil then return false, "unsupported_sound" end
        local volume = VoiceClient.volumes[active and "click_on" or "click_off"]
        SendNUIMessage({ action = "sky_voice:radioClick", active = active, volume = volume / 100 })
        return true
    end,
    GetPluginState = function() return enabled and published.SaltyChat_PluginStateChanged or 0 end,
    GetVoiceRange = function() return enabled and published.distance or 0.0 end,
    GetRadioChannel = function(primary)
        local frequency = VoiceClient.CompatibilityRadioFrequency(primary == false and "secondary_radio" or "radio")
        if enabled and frequency ~= "0" then return frequency end
    end,
    GetRadioVolume = function() return VoiceClient.volumes.radio / 100 end,
    GetRadioSpeaker = function() return VoiceClient.state and VoiceClient.state.radio_speaker == true or false end,
    GetMicClick = function() return VoiceClient.mic_clicks end,
    SetRadioChannel = function(frequency, primary)
        return VoiceClient.SetCompatibleRadio(primary == false and "secondary_radio" or "radio", frequency)
    end,
    SetRadioVolume = function(volume)
        if type(volume) ~= "number" or volume ~= volume then return false, "invalid_setting" end
        return VoiceClient.SetVolume("radio", math.max(0, math.min(100, volume * 100)))
    end,
    SetRadioSpeaker = function(state)
        if type(state) ~= "boolean" or not VoiceClient.state or VoiceClient.state.backend ~= "teamspeak" then return false end
        VoiceClient.Request("radio_speaker", state)
        return true
    end,
    SetMicClick = function(state)
        if type(state) ~= "boolean" then return false, "invalid_setting" end
        VoiceClient.mic_clicks = state
        SetResourceKvp("mic_clicks", tostring(state))
        return true
    end
}

for name, handler in pairs(salty) do exports(name, handler) end
RegisterVoiceAlias("saltychat", salty)

AddEventHandler("sky_voice:stateChanged", update_state)

AddEventHandler("onClientResourceStart", function(name)
    if name == "saltychat" then
        enabled = false
        VoiceClient.ObserveVoice("saltychat")
    elseif name == resource then
        update_state()
    end
end)

AddEventHandler("onClientResourceStop", function(name)
    if name == "saltychat" and not enabled then
        enabled = true
        published = {}
        published_channels = {}
        VoiceClient.RefreshProximity()
        update_state()
    elseif name == resource and enabled then
        for _, kind in ipairs(radio_kinds) do
            radio_channels[kind], radio_senders[kind] = 0, {}
        end
        publish_radio()
        publish("SaltyChat_TalkStateChanged", false)
        publish("SaltyChat_PluginStateChanged", 0)
        enabled = false
    end
end)
