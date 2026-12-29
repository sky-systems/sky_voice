local resource = GetCurrentResourceName()
local radio_name
VoiceServer.radio_checks = {}

if VoiceServer.enhanced then
    if GetConvar("voice_externalAddress", "") ~= "" or GetConvarInt("voice_externalPort", 0) ~= 0 then
        print("[sky_voice] Enhanced ignores the Legacy Mumble endpoint. Use voice_external_connect instead of voice_internal on the game server.")
    end
elseif VoiceServer.legacy and GetConvarInt("voice_externalDisallowJoin", 0) == 1 then
    print("[sky_voice] Dedicated Mumble host: voice_externalDisallowJoin blocks game connections.")
    AddEventHandler("playerConnecting", function()
        CancelEvent()
    end)
end

function VoiceServer.GetRadioName(player_src)
    if radio_name then
        local ok, name = pcall(radio_name.callback, player_src)
        if ok and type(name) == "string" then return name:sub(1, 128) end
    end
    return GetPlayerName(player_src) or ""
end

function VoiceServer.PublishPma(player, state)
    local last = player.pma
    if last and state.radio == last.radio and state.call == last.call
        and state.muted == last.muted and state.transmitting == last.transmitting then return end

    local bag = Player(player.source).state
    if not last then
        bag:set("voiceIntent", "speech", true)
        bag:set("disableRadio", 0, true)
        if VoiceServer.legacy then bag:set("assignedChannel", player.source, true) end
        last = {}
    end
    if state.radio ~= last.radio then
        bag:set("radioChannel", state.radio, true)
        TriggerClientEvent("pma-voice:clSetPlayerRadio", player.source, state.radio)
    end
    if state.call ~= last.call then
        bag:set("callChannel", state.call, true)
        TriggerClientEvent("pma-voice:clSetPlayerCall", player.source, state.call)
    end
    if state.muted ~= last.muted then bag:set("muted", state.muted, true) end
    if state.transmitting ~= last.transmitting then bag:set("radioActive", state.transmitting, true) end
    player.pma = state
end

local request_interval = 200

local function apply_request(player, kind, channel)
    player["pma_last_" .. kind] = GetGameTimer()
    VoiceServer.RequestChannel(player, kind, channel)
end

local function player_request(kind, channel)
    local player = VoiceServer.players[tonumber(source)]
    local id = tonumber(channel)
    if not player or not id or not (id >= 0 and id <= 2147483647) then return end

    local pending_key = "pma_pending_" .. kind
    local pending = player[pending_key]
    if pending then
        pending.channel, pending.room = id, player[kind]
        return
    end

    local last = player["pma_last_" .. kind]
    local delay = last and request_interval - (GetGameTimer() - last) or 0
    if delay <= 0 then
        apply_request(player, kind, id)
        return
    end

    -- Some radios leave the previous frequency and join the next in one action.
    pending = { channel = id, room = player[kind] }
    player[pending_key] = pending
    SetTimeout(delay, function()
        if VoiceServer.players[player.source] ~= player then return end
        player[pending_key] = nil
        if player[kind] ~= pending.room then return end
        apply_request(player, kind, pending.channel)
    end)
end
RegisterNetEvent("pma-voice:setPlayerRadio", function(channel) player_request("radio", channel) end)
RegisterNetEvent("pma-voice:setPlayerCall", function(channel) player_request("call", channel) end)

local function add_channel_check(channel, callback)
    local owner = GetInvokingResource()
    channel = tonumber(channel)
    if not owner or not channel or not (channel > 0 and channel <= Config.max_radio_channel)
        or (type(callback) ~= "function" and not (type(callback) == "table" and callback.__cfx_functionReference)) then
        return false, "invalid_setting"
    end
    VoiceServer.radio_checks[channel] = { owner = owner, callback = callback }
end

local function remove_channel_check(channel)
    local key = tonumber(channel)
    local check = VoiceServer.radio_checks[key]
    if check and check.owner == GetInvokingResource() then
        VoiceServer.radio_checks[key] = nil
        VoiceServer.RevalidateRadios()
    end
end

local function override_radio_name(_, callback)
    local owner = GetInvokingResource()
    if not owner or (type(callback) ~= "function" and not (type(callback) == "table" and callback.__cfx_functionReference)) then
        return false, "invalid_setting"
    end
    radio_name = { owner = owner, callback = callback }
end

local function valid_player(value)
    local player_src = VoiceServer.ConnectedPlayer(value)
    local player = player_src and VoiceServer.GetOrJoin(player_src)
    if player then
        return {
            radio = player.radio and player.radio.id or 0,
            call = player.call and player.call.id or 0,
            lastRadio = player.last_radio or 0,
            lastCall = player.last_call or 0
        }
    end
end

local function pma_radio(player_src, channel)
    local ok, failure = VoiceServer.SetPlayerRadio(player_src, channel)
    if not ok then return false, failure end
end

local function pma_call(player_src, channel)
    local ok, failure = VoiceServer.SetPlayerCall(player_src, channel)
    if not ok then return false, failure end
end

RegisterVoiceExports({
    setPlayerRadio = VoiceServer.SetPlayerRadio,
    setPlayerCall = VoiceServer.SetPlayerCall,
    getPlayersInRadioChannel = VoiceServer.GetRadioMembers,
    GetPlayersInRadioChannel = VoiceServer.GetRadioMembers,
    addChannelCheck = add_channel_check,
    removeChannelCheck = remove_channel_check,
    overrideRadioNameGetter = override_radio_name,
    isValidPlayer = valid_player
}, {
    setPlayerRadio = pma_radio,
    setPlayerCall = pma_call
})

AddEventHandler("onResourceStop", function(name)
    if name == resource then
        for src in pairs(VoiceServer.players) do
            local bag = Player(src).state
            bag:set("radioChannel", 0, true)
            bag:set("callChannel", 0, true)
            bag:set("radioActive", false, true)
            bag:set("muted", false, true)
            bag:set("proximity", {}, true)
            if VoiceServer.legacy then MumbleSetPlayerMuted(src, false) end
        end
        return
    end
    if radio_name and radio_name.owner == name then radio_name = nil end
    local changed
    for channel, check in pairs(VoiceServer.radio_checks) do
        if check.owner == name then
            VoiceServer.radio_checks[channel] = nil
            changed = true
        end
    end
    if changed then VoiceServer.RevalidateRadios() end
end)
