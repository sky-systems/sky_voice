function IsOriginalVoiceResourceStarted(name)
    if GetResourceState(name) ~= "started" then return false end
    -- Enhanced normalizes "true" in manifest metadata to "1".
    local marker = GetResourceMetadata(name, "sky_voice_provider", 0)
    return marker ~= "true" and marker ~= "1"
end

function RegisterVoiceAlias(resource, handlers, overrides)
    for name, handler in pairs(handlers) do
        local alias_handler = overrides and overrides[name] or handler
        AddEventHandler(("__cfx_export_%s_%s"):format(resource, name), function(bind)
            if IsOriginalVoiceResourceStarted(resource) then return end
            if type(bind) == "function" or (type(bind) == "table" and bind.__cfx_functionReference) then
                bind(alias_handler)
            end
        end)
    end
end

function RegisterVoiceExports(handlers, pma_overrides)
    for name, handler in pairs(handlers) do
        exports(name, handler)
    end
    RegisterVoiceAlias("pma-voice", handlers, pma_overrides)
end
