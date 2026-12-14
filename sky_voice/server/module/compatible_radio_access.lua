local secured = {}
local permitted = {}
local slots = { "radio", "secondary_radio" }

local function make_range(first, last)
    first = VoiceServer.CompatibleFrequency(first)
    if first == nil or first == 0 then return end
    if last ~= nil then
        last = VoiceServer.CompatibleFrequency(last)
        if type(first) ~= "number" or type(last) ~= "number" or last < first then return end
    end
    return { first = first, last = last }, tostring(first) .. "|" .. (last and tostring(last) or "")
end

local function matches(ranges, frequency)
    for _, range in pairs(ranges) do
        if frequency == range.first then return true end
        if range.last and type(frequency) == "number" and frequency >= range.first and frequency <= range.last then return true end
    end
    return false
end

function VoiceServer.CompatibilityAllowsRadio(src, frequency)
    if not next(secured) or not matches(secured, frequency) then return true end
    local list = permitted[src]
    return list ~= nil and matches(list, frequency)
end

local function enforce(player)
    for _, slot in ipairs(slots) do
        local room = player[slot]
        if room and not VoiceServer.CompatibilityAllowsRadio(player.source, room.frequency or room.id) then
            VoiceServer.SetPlayerRadio(player.source, 0, slot == "secondary_radio")
        end
    end
end

function VoiceServer.SetCompatibleSecuredFrequency(state, first, last)
    if type(state) ~= "boolean" then return false end
    local range, key = make_range(first, last)
    if not range then return false end
    if state then
        secured[key] = range
        for _, player in pairs(VoiceServer.players) do enforce(player) end
    else
        secured[key] = nil
    end
    return true
end

function VoiceServer.SetCompatiblePermit(src, state, first, last)
    if type(state) ~= "boolean" then return false end
    src = VoiceServer.ConnectedPlayer(src)
    local range, key = make_range(first, last)
    if not src or not range then return false end
    local list = permitted[src]
    if state then
        list = list or {}
        permitted[src] = list
        list[key] = range
    elseif list then
        list[key] = nil
        if not next(list) then permitted[src] = nil end
        local player = VoiceServer.players[src]
        if player then enforce(player) end
    end
    return true
end

local function list_ranges(source)
    local result = {}
    for _, range in pairs(source or {}) do
        result[#result + 1] = { start = tostring(range.first), ["end"] = range.last and tostring(range.last) or nil }
    end
    table.sort(result, function(left, right) return left.start < right.start end)
    return result
end

function VoiceServer.GetCompatibleSecuredFrequencies()
    return list_ranges(secured)
end

function VoiceServer.GetCompatiblePermittedFrequencies(src)
    return list_ranges(permitted[math.tointeger(src)])
end

AddEventHandler("playerDropped", function()
    permitted[tonumber(source)] = nil
end)
