local sky = exports.sky_voice

return function(voice)
    function voice.capabilities()
        local running = GetResourceState("sky_voice") == "started"
        local caps = running and sky:getCapabilities() or {}
        return {
            mute = running,
            callVolume = caps.callVolume == true,
            transmitState = caps.ready == true,
            radio = caps.radio == true
        }
    end

    function voice.setMuted(enabled)
        if GetResourceState("sky_voice") ~= "started" then return not enabled end
        local state = sky:getVoiceState()
        if not state or state.call == 0 then return not enabled end
        return lib.callback.await("sd-phone:server:call:skyVoiceMuted", false, state.call, enabled == true) == true
    end

    function voice.isTransmitting()
        if GetResourceState("sky_voice") ~= "started" then return true end
        local state = sky:getHudVoiceState()
        return not state.ready or state.talking
    end

    function voice.setCallVolume(volume)
        if GetResourceState("sky_voice") ~= "started" then return false end
        return sky:setPlaybackVolume("call", volume)
    end

    function voice.setRadioChannel(channel)
        if GetResourceState("sky_voice") ~= "started" then return false end
        -- SD Phone's internal channel number is ten times the displayed frequency.
        return sky:setRadioChannel(channel / 10)
    end

    function voice.setRadioVolume(volume)
        if GetResourceState("sky_voice") ~= "started" then return false end
        return sky:setPlaybackVolume("radio", volume)
    end
end
