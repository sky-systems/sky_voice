if type(PlayFacialAnim) ~= "function" then return end

local state_key = "sky_voice:talking"
local speech_dict = "mp_facial"
local idle_dict = "facials@gen_male@variations@normal"
local speakers = {}
local running = false
local requested = false

local function stop_speaking(speaker)
    if speaker.ped and DoesEntityExist(speaker.ped) then
        PlayFacialAnim(speaker.ped, "mood_normal_1", idle_dict)
    end
end

local function update_speakers()
    if running then return end
    running = true
    CreateThread(function()
        if not requested then
            RequestAnimDict(speech_dict)
            RequestAnimDict(idle_dict)
            requested = true
        end

        local deadline = GetGameTimer() + 2000
        while not (HasAnimDictLoaded(speech_dict) and HasAnimDictLoaded(idle_dict)) do
            if GetGameTimer() >= deadline or not next(speakers) then
                running = false
                return
            end
            Wait(50)
        end

        while next(speakers) do
            for src, speaker in pairs(speakers) do
                local player = GetPlayerFromServerId(src)
                local ped = player ~= -1 and GetPlayerPed(player) or 0
                if ped ~= 0 and DoesEntityExist(ped) then
                    if speaker.ped ~= ped then
                        stop_speaking(speaker)
                        PlayFacialAnim(ped, "mic_chatter", speech_dict)
                        speaker.ped = ped
                    end
                elseif speaker.ped or GetGameTimer() >= speaker.deadline then
                    stop_speaking(speaker)
                    speakers[src] = nil
                end
            end
            if next(speakers) then Wait(200) end
        end
        running = false
    end)
end

local function set_speaking(src, speaking)
    local speaker = speakers[src]
    if speaking and not speaker then
        speakers[src] = { deadline = GetGameTimer() + 2000 }
        update_speakers()
    elseif not speaking and speaker then
        stop_speaking(speaker)
        speakers[src] = nil
    end
end

AddStateBagChangeHandler(state_key, nil, function(bag_name, _, value)
    local src = tonumber(bag_name:match("^player:(%d+)$"))
    if src then set_speaking(src, value == true) end
end)

CreateThread(function()
    for _, player in ipairs(GetActivePlayers()) do
        local src = GetPlayerServerId(player)
        if Player(src).state[state_key] == true then set_speaking(src, true) end
    end
end)

AddEventHandler("onClientResourceStop", function(name)
    if name ~= GetCurrentResourceName() then return end
    for _, speaker in pairs(speakers) do stop_speaking(speaker) end
    if requested then
        RemoveAnimDict(speech_dict)
        RemoveAnimDict(idle_dict)
    end
end)
