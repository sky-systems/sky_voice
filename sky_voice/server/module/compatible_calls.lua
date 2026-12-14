local sessions = {}

function VoiceServer.CompatibleCallKey(namespace, value)
    local kind = type(value)
    if kind == "number" and value > -math.huge and value < math.huge then
        return namespace .. ":" .. tostring(value)
    elseif kind == "string" and #value > 0 and #value <= 96 and not value:find("%c") then
        return namespace .. ":" .. value
    end
end

function VoiceServer.CompatibleCallPair(namespace, left, right, joining)
    left, right = math.tointeger(left), math.tointeger(right)
    if not left or not right or left <= 0 or right <= 0 or left == right or type(joining) ~= "boolean" then
        return false, "invalid_setting"
    end
    local key = ("%s:%d:%d"):format(namespace, math.min(left, right), math.max(left, right))
    return VoiceServer.SetCompatibleCall(GetInvokingResource(), key, joining, { left, right })
end

function VoiceServer.SetCompatibleCall(owner, key, joining, values)
    if not owner or not key or type(values) ~= "table" then return false, "invalid_setting" end
    local active = sessions[owner]
    local room = active and active[key]
    if not joining then
        if not room then return true end
        local changed = false
        for _, value in ipairs(values) do
            local src = math.tointeger(value)
            local player = src and VoiceServer.players[src]
            if player and player.call == room then
                VoiceServer.SetOwnedCall(src, 0, owner)
                changed = true
            end
        end
        return true, nil, changed
    end

    local additions, seen = {}, {}
    for _, value in ipairs(values) do
        local src = VoiceServer.ConnectedPlayer(value)
        if not src then return false, "invalid_setting" end
        local player = VoiceServer.players[src]
        if player and player.call and player.call ~= room then return false, "call_busy" end
        if (not player or not player.call) and not seen[src] then
            seen[src] = true
            additions[#additions + 1] = src
        end
    end
    if #additions == 0 then return room ~= nil end

    local id = room and room.id or VoiceServer.NextCompatibleCallId(owner)
    for index, src in ipairs(additions) do
        local ok, reason = VoiceServer.SetOwnedCall(src, id, owner)
        if not ok then
            for added = 1, index - 1 do VoiceServer.SetOwnedCall(additions[added], 0, owner) end
            return false, reason
        end
    end
    if not room then
        active = active or {}
        sessions[owner] = active
        room = VoiceServer.players[additions[1]].call
        active[key] = room
        room.on_empty = function()
            active[key] = nil
            if not next(active) then sessions[owner] = nil end
        end
    end
    return true, nil, true
end

function VoiceServer.CompatibleCallPeers(value)
    local src = math.tointeger(value)
    local player = src and VoiceServer.players[src]
    local room = player and player.call
    local peers = {}
    if room then
        for member in pairs(room.members) do
            if member ~= src then peers[#peers + 1] = member end
        end
        table.sort(peers)
    end
    return peers, room ~= nil
end
