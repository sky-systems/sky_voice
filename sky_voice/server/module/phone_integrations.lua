if not (Config.PhoneIntegrations and Config.PhoneIntegrations.LBPhone) then return end

local resource = "lb-phone"
local phone = exports[resource]

local function lb_phone_started()
    return GetResourceState(resource) == "started"
        and (GetResourceState("sky_phone") ~= "started" or GetResourcePath(resource) ~= GetResourcePath("sky_phone"))
end

local function participants(call)
    if type(call) ~= "table" then return end
    local caller = type(call.caller) == "table" and math.tointeger(call.caller.source) or nil
    local callee = type(call.callee) == "table" and math.tointeger(call.callee.source) or nil
    return caller, callee
end

function VoiceServer.AuthorizeLBPhoneCall(src, id)
    if not lb_phone_started() then return false end
    local ok, active, call_id, call = pcall(function() return phone:IsInCall(src) end)
    if not ok or active ~= true or tonumber(call_id) ~= id or type(call) ~= "table" or call.answered ~= true then return false end
    local caller, callee = participants(call)
    return src == caller or src == callee
end

AddEventHandler("lb-phone:callEnded", function(call)
    if GetInvokingResource() ~= resource or not lb_phone_started() or type(call) ~= "table" then return end
    local id = math.tointeger(call.callId)
    if not id or id < 1 then return end
    local caller, callee = participants(call)
    if caller then VoiceServer.ReleaseOwnedCall(caller, id, resource) end
    if callee then VoiceServer.ReleaseOwnedCall(callee, id, resource) end
end)
