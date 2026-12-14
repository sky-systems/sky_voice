local config = Config.Megaphone
if not config.Enabled then return end

local resource = GetCurrentResourceName()
local vehicle = config.Vehicle
local item_request
local vehicle_request

local function feedback(player, ok, reason)
    if not ok and VoiceServer.players[player.source] == player then
        TriggerClientEvent("sky_voice:megaphoneDenied", player.source, reason or "invalid_setting")
    end
end

local function current_vehicle(src)
    local ped = GetPlayerPed(src)
    if ped and ped ~= 0 then return GetVehiclePedIsIn(ped, false), ped end
end

local item_entries = config.Items or {}
if config.Items == nil and config.Item and config.Item.Enabled then
    item_entries = { [assert(config.Item.Name)] = config.Item }
end
local items = {}
for name, entry in pairs(item_entries) do
    assert(type(name) == "string" and name:match("^[%w_]+$") and type(entry) == "table",
        "Invalid Config.Megaphone.Items entry.")
    if entry.Enabled ~= false then
        assert(type(entry.Label) == "string" and type(entry.Weight) == "number" and entry.Weight >= 0
            and (entry.Image == nil or type(entry.Image) == "string")
            and config.Profiles[entry.Profile], ("Invalid Config.Megaphone.Items.%s."):format(name))
        items[#items + 1] = { name = name, label = entry.Label, weight = entry.Weight,
            profile = entry.Profile, image = entry.Image }
    end
end
table.sort(items, function(a, b) return a.name < b.name end)

if #items > 0 then
    local framework
    local registered = {}

    local function has_handheld(player, name)
        local fw = framework
        if not (fw and registered[name] and current_vehicle(player.source) == 0) then return false end
        local has_item = fw.HasItem(player.source, name, 1)
        return has_item and framework == fw and VoiceServer.players[player.source] == player and current_vehicle(player.source) == 0
    end

    local function activate_item(player, entry, find_item)
        local current = player.megaphone
        if current and current.use and current.use.kind == "item" then
            if find_item then return true end -- Compatibility API enables explicitly.
            if current.use.reference == entry.name then return VoiceServer.SetPortableMegaphone(player, "item") end
        end

        local now = GetGameTimer()
        if player.megaphone_item_request or
            (player.last_item_megaphone and now - player.last_item_megaphone < 350) then return true end
        player.last_item_megaphone = now
        local request = {}
        player.megaphone_item_request = request
        local allowed
        if find_item then
            for _, candidate in ipairs(items) do
                if has_handheld(player, candidate.name) then
                    entry, allowed = candidate, true
                    break
                end
            end
        else
            allowed = has_handheld(player, entry.name)
        end
        if player.megaphone_item_request ~= request then return true end
        player.megaphone_item_request = nil
        if not allowed then return false, "megaphone_access" end

        return VoiceServer.SetPortableMegaphone(player, "item", entry.profile, has_handheld, entry.name)
    end

    item_request = function(player, enabled)
        if enabled then return activate_item(player, nil, true) end
        player.megaphone_item_request = nil
        return VoiceServer.SetPortableMegaphone(player, "item")
    end

    AddEventHandler("onResourceStart", function(name)
        if name ~= resource and name ~= "sky_base" then return end
        -- onResourceStart fires during startup, so the Base exports are called on the next tick.
        SetTimeout(0, function()
            if GetResourceState("sky_base") ~= "started" then
                print("[sky_voice] Handheld megaphones require sky_base.")
                return
            end

            local fw = exports.sky_base:Get().FW
            for _, entry in ipairs(items) do
                if not registered[entry.name] then
                    local definition = {
                        name = entry.name, label = entry.label, weight = entry.weight,
                        stack = false, close = true, consume = 0, image = entry.image,
                        client = entry.image and { image = entry.image } or nil
                    }
                    if fw.RegisterItem(definition, { preserveExisting = true })
                        and fw.RegisterUsableItem(entry.name, function(src)
                            local player = VoiceServer.players[tonumber(src)]
                            if player then feedback(player, activate_item(player, entry, false)) end
                        end) ~= false then
                        registered[entry.name] = true
                    else
                        print(("[sky_voice] Could not register megaphone item %q. Check the inventory catalog."):format(entry.name))
                    end
                end
            end
            framework = fw
        end)
    end)

    AddEventHandler("onResourceStop", function(name)
        if name == "sky_base" then
            framework = nil
            registered = {}
        end
    end)
end

if vehicle and vehicle.Enabled then
    assert(config.Profiles[vehicle.Profile], "Invalid Config.Megaphone.Vehicle.Profile.")
    local classes, models, excluded = {}, {}, {}
    local seats = vehicle.Seats
    local jobs = vehicle.Jobs or {}
    local server_vehicle_class = GetVehicleClass
    local class_aliases = {
        compacts = 0,
        sedans = 1,
        suvs = 2,
        coupes = 3,
        muscle = 4,
        sports_classics = 5,
        sports = 6,
        super = 7,
        motorcycles = 8,
        off_road = 9,
        industrial = 10,
        utility = 11,
        vans = 12,
        cycles = 13,
        boats = 14,
        helicopters = 15,
        planes = 16,
        service = 17,
        emergency = 18,
        military = 19,
        commercial = 20,
        trains = 21,
        open_wheel = 22
    }
    for _, value in ipairs(vehicle.Classes or {}) do
        local class = class_aliases[value] or value
        assert(type(class) == "number" and math.tointeger(class) and class >= 0 and class <= 22,
            "Invalid Config.Megaphone.Vehicle.Classes entry.")
        classes[class] = true
    end
    for _, model in ipairs(vehicle.Models or {}) do
        assert(type(model) == "string" and model ~= "", "Invalid Config.Megaphone.Vehicle.Models entry.")
        models[joaat(model) & 0xFFFFFFFF] = true
    end
    for _, model in ipairs(vehicle.ExcludedModels or {}) do
        assert(type(model) == "string" and model ~= "", "Invalid Config.Megaphone.Vehicle.ExcludedModels entry.")
        excluded[joaat(model) & 0xFFFFFFFF] = true
    end
    for _, seat in ipairs(seats) do
        assert(math.type(seat) == "integer" and seat >= -1, "Invalid Config.Megaphone.Vehicle.Seats entry.")
    end
    for job, grade in pairs(jobs) do
        assert(type(job) == "string" and job ~= "" and math.type(grade) == "integer" and grade >= 0,
            "Invalid Config.Megaphone.Vehicle.Jobs entry.")
    end

    local require_job = next(jobs) ~= nil
    local job_cache

    AddEventHandler("onResourceStop", function(name)
        if name == "sky_jobs_base" then job_cache = nil end
    end)

    local function allows_job(src)
        if not require_job then return true end
        if not job_cache then
            if GetResourceState("sky_jobs_base") ~= "started" then return false end
            local api = exports.sky_jobs_base:Get()
            job_cache = api and api.PlayerCache
            if not job_cache then return false end
        end

        local minimum = jobs[job_cache.GetJob(src)]
        if minimum == nil then return false end
        local grade = tonumber(job_cache.GetJobData(src, "grade"))
        return grade ~= nil and grade >= minimum
    end

    local function allows_vehicle(player, expected)
        local src = player.source
        local entity, ped = current_vehicle(src)
        if not entity or entity == 0 or (expected and entity ~= expected) then return end
        local model = GetEntityModel(entity) & 0xFFFFFFFF
        if excluded[model] then return end
        for _, seat in ipairs(seats) do
            if GetPedInVehicleSeat(entity, seat) == ped and allows_job(src) then return entity, model end
        end
    end

    vehicle_request = function(player, enabled, net_id, reported_class)
        if not enabled then
            player.vehicle_megaphone_request = nil
            VoiceServer.SetPortableMegaphone(player, "vehicle")
            return
        end

        local now = GetGameTimer()
        if player.vehicle_megaphone_request or
            (player.last_vehicle_megaphone and now - player.last_vehicle_megaphone < 200) then return end
        player.last_vehicle_megaphone = now

        local request = {}
        player.vehicle_megaphone_request = request
        local entity, model = allows_vehicle(player)
        if player.vehicle_megaphone_request ~= request then return end
        player.vehicle_megaphone_request = nil
        if not entity then
            feedback(player, false, "megaphone_access")
            return
        end

        local class
        if not models[model] then
            if server_vehicle_class then
                class = server_vehicle_class(entity)
            elseif type(reported_class) == "number" and math.tointeger(reported_class)
                and type(net_id) == "number" and net_id > 0 and net_id == NetworkGetNetworkIdFromEntity(entity) then
                -- The engine class is client metadata on current artifacts. Seat, job and model exclusions are server checks.
                class = reported_class
            end
            if not classes[class] then
                feedback(player, false, "megaphone_access")
                return
            end
        end

        local current = player.megaphone
        if current and current.use and current.use.kind == "vehicle" then return end
        local function still_allowed(target, expected)
            local vehicle_entity, vehicle_model = allows_vehicle(target, expected)
            return vehicle_entity ~= nil and vehicle_model == model
        end
        feedback(player, VoiceServer.SetPortableMegaphone(player, "vehicle", vehicle.Profile, still_allowed, entity))
    end

    RegisterNetEvent("sky_voice:vehicleMegaphone", function(enabled, net_id, class)
        local player = VoiceServer.players[tonumber(source)]
        if player and type(enabled) == "boolean" then vehicle_request(player, enabled, net_id, class) end
    end)
end

if item_request or vehicle_request then
    RegisterNetEvent("sky_voice:compatibility:megaphone", function(enabled, net_id, class)
        local player = VoiceServer.players[tonumber(source)]
        if not player or type(enabled) ~= "boolean" then return end
        if not enabled then
            if vehicle_request then vehicle_request(player, false) end
            if item_request then item_request(player, false) end
            return
        end

        local entity = current_vehicle(player.source)
        if entity and entity ~= 0 and vehicle_request then
            vehicle_request(player, true, net_id, class)
        elseif item_request then
            feedback(player, item_request(player, true))
        else
            feedback(player, false, "megaphone_access")
        end
    end)
end
