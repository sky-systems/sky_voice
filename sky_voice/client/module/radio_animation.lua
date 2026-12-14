local config = Config.RadioAnimation or {}
if config.Enabled == false then return end

local resource = GetCurrentResourceName()
local fallback = { dict = "random@arrests", clip = "generic_radio_chatter" }
local presets = config.Presets or { shoulder = fallback }
local default = presets[config.Default or "shoulder"]
local clothing = {}

assert(default, "Config.RadioAnimation.Default must name a preset.")
for name, animation in pairs(presets) do
    assert(type(animation) == "table" and type(animation.dict) == "string" and animation.dict ~= ""
        and type(animation.clip) == "string" and animation.clip ~= "",
        ("Invalid Config.RadioAnimation.Presets.%s."):format(name))
end
for _, rule in ipairs(config.Clothing or {}) do
    local animation = presets[rule.Preset]
    assert(animation and type(rule.Component) == "number" and math.tointeger(rule.Component)
        and rule.Component >= 0 and rule.Component <= 11 and type(rule.Drawable) == "number"
        and math.tointeger(rule.Drawable) and rule.Drawable >= 0
        and (rule.Texture == nil or (type(rule.Texture) == "number" and math.tointeger(rule.Texture) and rule.Texture >= 0))
        and (rule.Model == nil or type(rule.Model) == "string"), "Invalid Config.RadioAnimation.Clothing entry.")
    clothing[#clothing + 1] = {
        model = rule.Model and joaat(rule.Model) & 0xFFFFFFFF,
        component = rule.Component, drawable = rule.Drawable, texture = rule.Texture, animation = animation
    }
end

local function select_animation(ped)
    if VoiceClient.radio_animation then return VoiceClient.radio_animation end
    if #clothing == 0 then return default end
    local model = GetEntityModel(ped) & 0xFFFFFFFF
    for _, rule in ipairs(clothing) do
        if (not rule.model or model == rule.model) and GetPedDrawableVariation(ped, rule.component) == rule.drawable
            and (not rule.texture or GetPedTextureVariation(ped, rule.component) == rule.texture) then
            return rule.animation
        end
    end
    return default
end

local active
local function stop()
    if not active then return end
    local current = active
    active = nil
    if current.playing and DoesEntityExist(current.ped) then StopAnimTask(current.ped, current.dict, current.clip, -4.0) end
    RemoveAnimDict(current.dict)
end

AddEventHandler("sky_voice:radioActivity", function(transmitting)
    stop()
    if not transmitting or VoiceClient.radio_anim_disabled or GetConvarInt("voice_enableRadioAnim", 1) ~= 1 then return end

    local ped = PlayerPedId()
    local animation = select_animation(ped)
    if not DoesAnimDictExist(animation.dict) then
        animation = default
        if not DoesAnimDictExist(animation.dict) then animation = fallback end
    end
    local current = { ped = ped, dict = animation.dict, clip = animation.clip }
    active = current
    RequestAnimDict(current.dict)
    CreateThread(function()
        local deadline = GetGameTimer() + 2000
        while active == current and not HasAnimDictLoaded(current.dict) and GetGameTimer() < deadline do
            Wait(25)
        end
        if active ~= current then return end
        if PlayerPedId() ~= ped or VoiceClient.radio_anim_disabled or not HasAnimDictLoaded(current.dict) then
            stop()
            return
        end
        TaskPlayAnim(ped, current.dict, current.clip, 4.0, -4.0, -1, 49, 0.0, false, false, false)
        current.playing = true
    end)
end)

AddEventHandler("pma-voice:toggleRadioAnim", function(disabled)
    if disabled then stop() end
end)

AddEventHandler("onClientResourceStop", function(name)
    if name == resource then stop() end
end)
