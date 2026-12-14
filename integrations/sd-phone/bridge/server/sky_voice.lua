local sky = exports.sky_voice

return function(voice)
    function voice.setPlayerCall(src, channel)
        if GetResourceState("sky_voice") ~= "started" then return false end
        return sky:setPlayerCall(src, channel)
    end

    -- Skip SD Phone's fallback that adds nearby players as full call participants.
    function voice.nativeSpeaker() return true end

    function voice.setPhoneSpeaker(src, enabled)
        if GetResourceState("sky_voice") ~= "started" or not sky:getCapabilities().callSpeaker then
            return false
        end
        return sky:setPlayerCallSpeaker(src, enabled)
    end

    local muteRequests = {}

    AddEventHandler("playerDropped", function()
        muteRequests[source] = nil
    end)

    lib.callback.register("sd-phone:server:call:skyVoiceMuted", function(src, callId, enabled)
        if type(enabled) ~= "boolean" or type(callId) ~= "number" or callId < 1
            or math.tointeger(callId) ~= callId or GetResourceState("sky_voice") ~= "started" then
            return false
        end
        local now = GetGameTimer()
        local recent = muteRequests[src]
        if not recent or now - recent.started >= 1000 then
            recent = { started = now, count = 0 }
            muteRequests[src] = recent
        end
        if recent.count >= 8 then return false end
        recent.count = recent.count + 1

        local state = sky:getPlayerVoiceState(src)
        if not state or state.call == 0 then return not enabled end
        if state.call ~= callId then return false end
        -- Sky Voice verifies that SD Phone owns the active room before muting its participant.
        return sky:setPlayerCallMuted(src, enabled)
    end)
end
