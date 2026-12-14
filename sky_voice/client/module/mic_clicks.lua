local modes = { script = true, always = true, never = true }
local saved = GetResourceKvpString("mic_click_mode")
local suppressors = {}
local receiving = false

VoiceClient.mic_clicks = GetResourceKvpString("mic_clicks") ~= "false"
VoiceClient.mic_click_mode = modes[saved] and saved or (modes[Config.MicClickMode] and Config.MicClickMode or "script")

function VoiceClient.SetMicClickMode(mode)
    if type(mode) ~= "string" or not modes[mode] then return false end
    VoiceClient.mic_click_mode = mode
    SetResourceKvp("mic_click_mode", mode)
    return true
end

function VoiceClient.PlayMicClick(active)
    local mode = VoiceClient.mic_click_mode
    if next(suppressors) or mode == "never" or (mode == "script" and not VoiceClient.mic_clicks) then return end

    local volume = VoiceClient.volumes[active and "click_on" or "click_off"]
    if volume > 0 then
        SendNUIMessage({ action = "sky_voice:radioClick", active = active, volume = volume / 100 })
    end
end

function VoiceClient.UpdateMicClickReception(active)
    if receiving == active then return end
    receiving = active
    VoiceClient.PlayMicClick(active)
end

exports("setRadioMicClicksSuppressed", function(suppressed)
    local owner = GetInvokingResource()
    if not owner or type(suppressed) ~= "boolean" then return false end
    suppressors[owner] = suppressed and true or nil
    return true
end)

AddEventHandler("onClientResourceStop", function(name)
    suppressors[name] = nil
end)
