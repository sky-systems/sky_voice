function IsOriginalVoiceResourceStarted(name)
    return GetResourceState(name) == "started" and GetResourceMetadata(name, "sky_voice_provider", 0) ~= "true"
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
