local resource = GetCurrentResourceName()
local enabled = GetResourceState("saltychat") ~= "started"
local published = {}
local radio_channel = 0
local radio_senders = {}
local own_server_id
local watching = false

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
    if published.radio_channel ~= radio_channel then
        published.radio_channel = radio_channel
        local channel_name = radio_channel ~= 0 and tostring(radio_channel) or nil
        TriggerEvent("SaltyChat_RadioChannelChanged", channel_name, true)
    end

    local receiving = next(radio_senders) ~= nil
    local transmitting = radio_channel ~= 0 and VoiceClient.state.transmitting == true
    if published.radio_receive == receiving and published.radio_transmit == transmitting then return end
    published.radio_receive, published.radio_transmit = receiving, transmitting
    TriggerEvent("SaltyChat_RadioTrafficStateChanged", receiving, transmitting, false, false)
end

-- The existing pma roster and traffic events reach both FiveM editions.
RegisterNetEvent("pma-voice:syncRadioData", function(members)
    if source ~= 65535 or radio_channel == 0 then return end
    local senders = {}
    for player_src, active in pairs(members) do
        local id = tonumber(player_src)
        if id and id ~= own_server_id and active then senders[id] = true end
    end
    radio_senders = senders
    publish_radio()
end)

local function update_sender(player_src, active)
    if source ~= 65535 or radio_channel == 0 then return end
    local id = tonumber(player_src)
    if not id or id == own_server_id then return end
    radio_senders[id] = active and true or nil
    publish_radio()
end

RegisterNetEvent("pma-voice:setTalkingOnRadio", update_sender)
RegisterNetEvent("pma-voice:removePlayerFromRadio", function(player_src)
    update_sender(player_src, false)
end)

local function watch_voice()
    if watching or not enabled then return end
    watching = true
    CreateThread(function()
        local player = PlayerId()
        local next_profile_read = 0
        local voice_enabled, mic_enabled, volume
        while enabled do
            local state = VoiceClient.state
            if not state or state.error then break end

            local now = GetGameTimer()
            if now >= next_profile_read then
                voice_enabled, mic_enabled, volume = VoiceClient.ReadGameVoiceProfile()
                next_profile_read = now + 1000
                publish("SaltyChat_MicEnabledChanged", mic_enabled)
                publish("SaltyChat_SoundEnabledChanged", voice_enabled)
                if voice_enabled == false or volume ~= nil then
                    publish("SaltyChat_SoundStateChanged", voice_enabled == false or volume == 0)
                end
            end

            local ready = state.backend == "enhanced" or LegacyVoice.ready
            local mic_muted = state.muted or mic_enabled == false or voice_enabled == false
            local can_talk = ready and not mic_muted
            publish("SaltyChat_PluginStateChanged", ready and 2 or 0)
            if mic_muted or mic_enabled ~= nil then publish("SaltyChat_MicStateChanged", mic_muted) end
            publish("SaltyChat_TalkStateChanged", can_talk and NetworkIsPlayerTalking(player) and true or false)
            Wait(can_talk and 150 or 500)
        end
        watching = false
    end)
end

local function update_state()
    local state = VoiceClient.state
    local available = state and not state.error
    local channel = available and state.radio or 0
    if channel ~= radio_channel then
        radio_channel = channel
        radio_senders = {}
        own_server_id = channel ~= 0 and GetPlayerServerId(PlayerId()) or nil
    end
    publish_radio()
    if available then
        watch_voice()
    else
        publish("SaltyChat_PluginStateChanged", 0)
        publish("SaltyChat_TalkStateChanged", false)
    end
end

AddEventHandler("sky_voice:stateChanged", update_state)

AddEventHandler("onClientResourceStart", function(name)
    if name == "saltychat" then
        enabled = false
    elseif name == resource then
        update_state()
    end
end)

AddEventHandler("onClientResourceStop", function(name)
    if name == "saltychat" and not enabled then
        enabled = true
        published = {}
        VoiceClient.RefreshProximity()
        update_state()
    elseif name == resource and enabled then
        radio_channel, radio_senders = 0, {}
        publish_radio()
        publish("SaltyChat_TalkStateChanged", false)
        publish("SaltyChat_PluginStateChanged", 0)
        enabled = false
    end
end)
