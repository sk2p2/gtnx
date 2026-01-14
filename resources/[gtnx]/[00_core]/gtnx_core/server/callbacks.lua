GTNX_CB = {
  handlers = {}
}

-- Registrar callback server-side (tipo ESX, pero propio)
function GTNX_CB.Register(name, fn)
  name = tostring(name)
  GTNX_CB.handlers[name] = fn
end

-- Evento RPC-like (más simple) para callbacks
RegisterNetEvent('gtnx:cb:call', function(name, requestId, payload)
  local src = source

  if not GTNX_RATELIMIT.Allow(src, 'cb', GTNX_CONFIG.core.rate.netEventPer10s) then
    TriggerClientEvent('gtnx:cb:res', src, requestId, false, GTNX_LOCALE.rate_limited)
    return
  end

  local okPayload, why = GTNX_SECURITY.ValidatePayload(payload)
  if not okPayload then
    TriggerClientEvent('gtnx:cb:res', src, requestId, false, why)
    return
  end

  local fn = GTNX_CB.handlers[tostring(name)]
  if not fn then
    TriggerClientEvent('gtnx:cb:res', src, requestId, false, 'Callback inexistente')
    return
  end

  local ok, result = pcall(fn, src, payload)
  if not ok then
    TriggerClientEvent('gtnx:cb:res', src, requestId, false, 'Error interno')
    if GTNX_CONFIG.core.debug then print('[gtnx_cb] error: ' .. tostring(result)) end
    return
  end

  TriggerClientEvent('gtnx:cb:res', src, requestId, true, result)
end)
