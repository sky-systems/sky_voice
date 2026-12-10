function RegisterVoiceExports(handlers, pma_overrides)
    for name, handler in pairs(handlers) do
        exports(name, handler)
        local pma_handler = pma_overrides and pma_overrides[name] or handler
        AddEventHandler(("__cfx_export_pma-voice_%s"):format(name), function(bind)
            if type(bind) == "function" or (type(bind) == "table" and bind.__cfx_functionReference) then
                bind(pma_handler)
            end
        end)
    end
end
