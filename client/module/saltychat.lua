local resource = GetCurrentResourceName()
local enabled = GetResourceState("saltychat") ~= "started"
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

local function publish_radio()
    if not enabled then return end
    for _, kind in ipairs(radio_kinds) do
        local channel = radio_channels[kind]
        if published_channels[kind] ~= channel then
            published_channels[kind] = channel
            TriggerEvent("SaltyChat_RadioChannelChanged", channel ~= 0 and tostring(channel) or nil, kind == "radio")
        end
    end

    local state = VoiceClient.state
    local receive = state and state.radio_receive
    local receiving = (not receive or receive.radio) and next(radio_senders.radio) ~= nil
    local transmitting = radio_channels.radio ~= 0 and state.transmitting == true
    local secondary = (not receive or receive.secondary_radio) and next(radio_senders.secondary_radio) ~= nil
    local secondary_transmitting = false
    if state and state.backend == "teamspeak" then
        receiving = state.teamspeak_connected == true and teamspeak_primary_receive
        secondary = state.teamspeak_connected == true and teamspeak_secondary_receive
        secondary_transmitting = state.secondary_transmitting == true
    end
    if published.radio_receive == receiving and published.radio_transmit == transmitting
        and published.secondary_receive == secondary and published.secondary_transmit == secondary_transmitting then return end
    published.radio_receive, published.radio_transmit = receiving, transmitting
    published.secondary_receive, published.secondary_transmit = secondary, secondary_transmitting
    TriggerEvent("SaltyChat_RadioTrafficStateChanged", receiving, transmitting, secondary, secondary_transmitting)
end

local function sync_senders(kind, members)
    local senders = {}
    for player_src, active in pairs(members) do
        local id = tonumber(player_src)
        if id and id ~= own_server_id and active then senders[id] = true end
    end
    radio_senders[kind] = senders
    publish_radio()
end

RegisterNetEvent("pma-voice:syncRadioData", function(members)
    if source ~= 65535 or radio_channels.radio == 0 then return end
    sync_senders("radio", members)
end)

local function update_sender(kind, player_src, active)
    if source ~= 65535 or radio_channels[kind] == 0 then return end
    local id = tonumber(player_src)
    if not id or id == own_server_id then return end
    radio_senders[kind][id] = active and true or nil
    publish_radio()
end

RegisterNetEvent("pma-voice:setTalkingOnRadio", function(player_src, active)
    update_sender("radio", player_src, active)
end)
RegisterNetEvent("pma-voice:removePlayerFromRadio", function(player_src)
    update_sender("radio", player_src, false)
end)
RegisterNetEvent("sky_voice:roster", function(kind, room, members)
    if source ~= 65535 or kind ~= "secondary_radio" or room ~= radio_channels.secondary_radio then return end
    sync_senders(kind, members)
end)
RegisterNetEvent("sky_voice:member", function(kind, room, player_src, active)
    if kind == "radio" and room == radio_channels.secondary_radio then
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

exports("GetPluginState", function()
    return enabled and published.SaltyChat_PluginStateChanged or 0
end)

exports("GetVoiceRange", function()
    return enabled and published.distance or 0.0
end)

exports("GetRadioChannel", function(primary)
    local channel = radio_channels[primary == false and "secondary_radio" or "radio"]
    if enabled and channel ~= 0 then return tostring(channel) end
end)

exports("GetRadioVolume", function()
    return VoiceClient.volumes.radio / 100
end)

exports("GetMicClick", function()
    return VoiceClient.mic_clicks
end)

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
