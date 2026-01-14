GTNX_CLIENT = GTNX_CLIENT or {}
GTNX_CLIENT.cbPending = {}
GTNX_CLIENT.cbNextId = 0

RegisterNetEvent('gtnx:cb:res', function(requestId, ok, data)
  local p = GTNX_CLIENT.cbPending[requestId]
  if not p then return end
  GTNX_CLIENT.cbPending[requestId] = nil
  p.resolve({ ok = ok, data = data })
end)
