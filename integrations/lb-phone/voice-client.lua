-- Add at the end of lb-phone/client/custom/functions/voice.lua.
if Config.Voice.System == "sky_voice" then
    local sky = exports.sky_voice

    function SetCallVolume(volume)
        local sound = settings and settings.sound
        volume = tonumber(volume) or (sound and tonumber(sound.callVolume)) or 0.5
        local percent = math.floor(math.max(0, math.min(1, volume)) * 100 + 0.5)
        sky:setPlaybackVolume("call", percent)
    end

    function AddToCall(callId)
        sky:addPlayerToCall(callId)
        SetCallVolume()
    end

    function RemoveFromCall()
        sky:removePlayerFromCall()
    end

    function IsTalking()
        return sky:getHudVoiceState().talking
    end

    function GetVoiceMaxDistance()
        return sky:getHudVoiceState().range
    end
end
