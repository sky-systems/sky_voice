local storage_key = "server_voice_settings"
local save_interval = 800
local last_save = {}
local default_radio_limit = Config.public_radio_limit
local saved_radio_limit
local allow_range_edit = Config.allow_ingame_range_edit ~= false

local function normalize(value, current)
    if type(value) ~= "table" then return nil end
    local requested = value.modes
    if not current and not requested and type(value.distances) == "table" then
        requested = {}
        for index, mode in ipairs(Config.modes) do
            requested[index] = { name = mode.name, label = mode.label, distance = value.distances[index] }
        end
    end
    if type(requested) ~= "table" or #requested < 1 or #requested > Config.max_modes then return nil end

    local default_mode = math.tointeger(value.default_mode)
    if not default_mode or default_mode < 1 or default_mode > #requested then return nil end

    local radio_limit = value.public_radio_limit
    if radio_limit == nil and current then radio_limit = saved_radio_limit end
    if radio_limit ~= nil then
        radio_limit = math.tointeger(radio_limit)
        if not radio_limit or radio_limit < 0 or radio_limit > Config.max_radio_channel then return nil end
    end

    local modes = {}
    local seen = {}
    local next_mode_id = current and current.next_mode_id or 1
    for index = 1, #requested do
        local mode = requested[index]
        if type(mode) ~= "table" then return nil end
        local distance = tonumber(mode.distance)
        if not distance or not (distance >= 0.5 and distance <= Config.max_proximity_distance) then return nil end
        distance = math.floor(distance * 10 + 0.5) / 10
        if distance > Config.max_proximity_distance then return nil end

        local name = mode.name
        if current and not name then
            repeat
                name = ("custom_%d"):format(next_mode_id)
                next_mode_id = next_mode_id + 1
            until not (VoiceRanges.mode_indices[name] or seen[name])
        elseif type(name) ~= "string" or #name > 32 or not name:match("^[%w_]+$")
            or seen[name] or (current and not VoiceRanges.mode_indices[name]) then
            return nil
        end
        local serial = not current and tonumber(name:match("^custom_(%d+)$"))
        if serial and serial < 2147483647 then next_mode_id = math.max(next_mode_id, serial + 1) end

        local label = mode.label
        if label ~= nil then
            if type(label) ~= "string" or #label > 96 or label:find("%c") then return nil end
            label = label:match("^%s*(.-)%s*$")
            if label == "" then label = nil end
        end
        if name:match("^custom_%d+$") and not label then return nil end
        modes[index] = { name = name, label = label, distance = distance }
        seen[name] = true
    end

    if not current then
        local saved_next = math.tointeger(value.next_mode_id)
        if saved_next and saved_next <= 2147483647 then next_mode_id = math.max(next_mode_id, saved_next) end
    end
    local default_name = modes[default_mode].name
    table.sort(modes, function(left, right) return left.distance < right.distance end)
    for index, mode in ipairs(modes) do
        if modes[index - 1] and modes[index - 1].distance == mode.distance then return nil end
        if mode.name == default_name then default_mode = index end
    end
    return { modes = modes, default_mode = default_mode, public_radio_limit = radio_limit, next_mode_id = next_mode_id }
end

local function apply(profile)
    saved_radio_limit = profile.public_radio_limit
    profile.public_radio_limit = saved_radio_limit or default_radio_limit
    VoiceSettings = profile
    VoiceRanges.SetModes(profile.modes, profile.default_mode)
end

local defaults = {
    modes = Config.modes,
    default_mode = Config.default_mode,
    revision = 0,
    next_mode_id = 1
}

local stored = GetResourceKvpString(storage_key)
local persisted
if stored then
    local decoded, value = pcall(json.decode, stored)
    if decoded then persisted = normalize(value) end
    local revision = persisted and math.tointeger(value.revision)
    if revision and revision >= 0 and revision < 2147483647 then
        persisted.revision = revision
    else
        persisted = nil
        print("[sky_voice] Stored voice settings are invalid. Using config defaults.")
    end
end
if persisted and not allow_range_edit then
    defaults.public_radio_limit = persisted.public_radio_limit
    persisted = nil
end
apply(persisted or defaults)

RegisterNetEvent("sky_voice:admin:read", function(read_id)
    local player_src = VoiceServer.ConnectedPlayer(source)
    if player_src then
        local settings = allow_range_edit and IsPlayerAceAllowed(player_src, "sky_voice.admin") and VoiceSettings or false
        TriggerClientEvent("sky_voice:admin:state", player_src, settings, nil, nil, math.tointeger(read_id))
    end
end)

RegisterNetEvent("sky_voice:admin:save", function(request_id, value)
    local player_src = VoiceServer.ConnectedPlayer(source)
    local request = math.tointeger(request_id)
    if not player_src or not request then return end
    if not IsPlayerAceAllowed(player_src, "sky_voice.admin") then
        TriggerClientEvent("sky_voice:admin:state", player_src, false, request, "admin_denied")
        return
    end
    if not allow_range_edit then
        TriggerClientEvent("sky_voice:admin:state", player_src, false, request, "range_edit_disabled")
        return
    end

    local now = GetGameTimer()
    local current = VoiceSettings
    if last_save[player_src] and now - last_save[player_src] < save_interval then
        TriggerClientEvent("sky_voice:admin:state", player_src, current, request, "slow_down")
        return
    end
    last_save[player_src] = now

    local profile = normalize(value, current)
    if not profile then
        TriggerClientEvent("sky_voice:admin:state", player_src, current, request, "invalid_profile")
        return
    end
    if math.tointeger(value.revision) ~= current.revision then
        TriggerClientEvent("sky_voice:admin:state", player_src, current, request, "stale_settings")
        return
    end

    profile.revision = (current.revision + 1) % 2147483647
    local encoded = json.encode(profile)
    local saved = pcall(SetResourceKvp, storage_key, encoded)
    if not saved or GetResourceKvpString(storage_key) ~= encoded then
        print("[sky_voice] Server voice settings could not be saved.")
        TriggerClientEvent("sky_voice:admin:state", player_src, current, request, "save_failed")
        return
    end

    apply(profile)
    TriggerClientEvent("sky_voice:profile", -1, profile)
    for src, player in pairs(VoiceServer.players) do
        local old_mode = current.modes[player.mode]
        local mode = VoiceRanges.mode_indices[old_mode.name] or profile.default_mode
        local distance = profile.modes[mode].distance
        player.mode = mode
        if VoiceServer.enhanced and not player.proximity_override and not player.megaphone and distance ~= old_mode.distance
            and not VoiceServer.ApplyProximity(player) then
            -- A failed reduction must not leave the old, wider range active.
            EnhancedVoice.LeaveProximity(src)
            VoiceServer.ApplyProximity(player)
        end
        VoiceServer.Publish(player)
    end
    if profile.public_radio_limit < current.public_radio_limit then
        VoiceServer.RevalidateRadios()
    end
    TriggerClientEvent("sky_voice:admin:state", player_src, profile, request)
end)

AddEventHandler("playerDropped", function()
    last_save[tonumber(source)] = nil
end)
