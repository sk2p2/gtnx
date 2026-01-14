GTNX_CODES_SRV = GTNX_CODES_SRV or {}
local Redeem = GTNX_CODES_SRV.Redeem

exports('Redeem', function(src, code)
  return Redeem.Try(src, code)
end)

-- Unified req/resp (for future panels)
RegisterNetEvent('gtnx:codes:req', function(reqId, action, payload)
  local src = source
  action = tostring(action or '')
  payload = payload or {}

  if action == 'ping' then
    TriggerClientEvent('gtnx:codes:resp', src, reqId, true, { ok=true }, nil)
    return
  end

  TriggerClientEvent('gtnx:codes:resp', src, reqId, false, nil, 'unknown_action')
end)
