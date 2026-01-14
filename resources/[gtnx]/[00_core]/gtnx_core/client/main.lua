GTNX = GTNX or {}
GTNX.RPC = {
  handlers = {},
  pending = {},
  nextId = 0,
}

local function nextReqId()
  GTNX.RPC.nextId = (GTNX.RPC.nextId + 1) % 2147483647
  return GTNX.RPC.nextId
end

function GTNX.RPC.Register(name, fn)
  GTNX.RPC.handlers[tostring(name)] = fn
end

-- Server -> Client RPC request
RegisterNetEvent(GTNX_RPC.events.s2c_request, function(reqId, name, payload)
  local fn = GTNX.RPC.handlers[tostring(name)]
  if not fn then
    TriggerServerEvent(GTNX_RPC.events.c2s_response, reqId, false, 'RPC client inexistente')
    return
  end

  local ok, result = pcall(fn, payload)
  if not ok then
    TriggerServerEvent(GTNX_RPC.events.c2s_response, reqId, false, 'Error client')
    return
  end

  TriggerServerEvent(GTNX_RPC.events.c2s_response, reqId, true, result)
end)

-- Server -> Client RPC response (a calls del client)
RegisterNetEvent(GTNX_RPC.events.s2c_response, function(reqId, ok, data)
  local p = GTNX.RPC.pending[reqId]
  if not p then return end
  GTNX.RPC.pending[reqId] = nil
  p.resolve({ ok = ok, data = data })
end)

function GTNX.RPC.Call(name, payload, timeoutMs)
  timeoutMs = timeoutMs or (GTNX_CONFIG.core.rpcTimeoutMs or 8000)
  local reqId = nextReqId()
  local prom = promise.new()

  GTNX.RPC.pending[reqId] = { resolve = function(v) prom:resolve(v) end }
  TriggerServerEvent(GTNX_RPC.events.c2s_request, reqId, name, payload)

  SetTimeout(timeoutMs, function()
    if GTNX.RPC.pending[reqId] then
      GTNX.RPC.pending[reqId] = nil
      prom:resolve({ ok = false, data = 'timeout' })
    end
  end)

  return Citizen.Await(prom)
end

-- Callbacks client helper
function GTNX.CallCallback(name, payload, timeoutMs)
  timeoutMs = timeoutMs or 8000
  GTNX_CLIENT.cbNextId = (GTNX_CLIENT.cbNextId + 1) % 2147483647
  local id = GTNX_CLIENT.cbNextId

  local prom = promise.new()
  GTNX_CLIENT.cbPending[id] = { resolve = function(v) prom:resolve(v) end }

  TriggerServerEvent('gtnx:cb:call', name, id, payload)

  SetTimeout(timeoutMs, function()
    if GTNX_CLIENT.cbPending[id] then
      GTNX_CLIENT.cbPending[id] = nil
      prom:resolve({ ok = false, data = 'timeout' })
    end
  end)

  return Citizen.Await(prom)
end

-- RPC client base: ping
CreateThread(function()
  Wait(2000)
  local r = GTNX.RPC.Call('core.ping', {})
  if GTNX_CONFIG.core.debug then
    print(('gtnx ping => ok=%s data=%s'):format(tostring(r.ok), json.encode(r.data)))
  end
end)
