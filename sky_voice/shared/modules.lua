local resource = GetCurrentResourceName()

function LoadVoiceModule(path)
    local filename = ("%s/%s"):format(resource, path)
    local code = assert(LoadResourceFile(resource, path), "Missing voice module " .. filename)
    local chunk = assert(load(code, "@" .. filename, "t", _ENV))
    chunk()
end

if Config.Provider == "teamspeak" then
    LoadVoiceModule("config/teamspeak.lua")
end
