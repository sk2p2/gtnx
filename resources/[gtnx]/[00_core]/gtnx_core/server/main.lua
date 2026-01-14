GTNX = GTNX or {}

-- ========= RPC Server =========
GTNX.RPC = {
  handlers = {},
  pending = {}, -- para server->client
  nextId = 0,
}

local function nextReqId()
  GTNX.RPC.nextId = (GTNX.RPC.nextId + 1) % 2147483647
  return GTNX.RPC.nextId
end

function GTNX.RPC.Register(name, fn, opts)
  opts = opts or {}
  GTNX.RPC.handlers[tostring(name)] = { fn = fn, opts = opts }
end

local function replyToClient(src, reqId, ok, data)
  TriggerClientEvent(GTNX_RPC.events.s2c_response, src, reqId, ok, data)
end

-- Client -> Server RPC
RegisterNetEvent(GTNX_RPC.events.c2s_request, function(reqId, name, payload)
  local src = source

  if not GTNX_RATELIMIT.Allow(src, 'rpc', GTNX_CONFIG.core.rate.rpcPer10s) then
    replyToClient(src, reqId, false, GTNX_LOCALE.rate_limited)
    return
  end

  local okPayload, why = GTNX_SECURITY.ValidatePayload(payload)
  if not okPayload then
    replyToClient(src, reqId, false, why)
    return
  end

  local entry = GTNX.RPC.handlers[tostring(name)]
  if not entry then
    replyToClient(src, reqId, false, 'RPC inexistente')
    return
  end

  local opts = entry.opts or {}
  if opts.permission then
    local okPerm, msg = GTNX_PERMISSIONS.Require(src, opts.permission)
    if not okPerm then
      replyToClient(src, reqId, false, msg)
      return
    end
  end

  local ok, result = pcall(entry.fn, src, payload)
  if not ok then
    if GTNX_CONFIG.core.debug then print('[gtnx_rpc] error: ' .. tostring(result)) end
    replyToClient(src, reqId, false, 'Error interno')
    return
  end

  replyToClient(src, reqId, true, result)
end)

-- Server -> Client RPC (respuesta vuelve por c2s_response)
RegisterNetEvent(GTNX_RPC.events.c2s_response, function(reqId, ok, data)
  local src = source
  local p = GTNX.RPC.pending[reqId]
  if not p then return end
  if p.src ~= src then return end
  GTNX.RPC.pending[reqId] = nil
  p.resolve({ ok = ok, data = data })
end)

function GTNX.RPC.CallClient(src, name, payload, timeoutMs)
  timeoutMs = timeoutMs or GTNX_CONFIG.core.rpcTimeoutMs
  local reqId = nextReqId()

  local prom = promise.new()
  GTNX.RPC.pending[reqId] = { src = src, resolve = function(v) prom:resolve(v) end }

  TriggerClientEvent(GTNX_RPC.events.s2c_request, src, reqId, name, payload)

  SetTimeout(timeoutMs, function()
    if GTNX.RPC.pending[reqId] then
      GTNX.RPC.pending[reqId] = nil
      prom:resolve({ ok = false, data = 'timeout' })
    end
  end)

  return Citizen.Await(prom)
end


GTNX.RPC.Register('core.ping', function(src, payload)
  return { pong = true, t = os.time(), name = GetPlayerName(src) }
end)

GTNX.RPC.Register('core.hasPermission', function(src, payload)
  local cap = payload and payload.cap or ''
  return { cap = cap, allowed = GTNX_PERMISSIONS.Has(src, cap) }
end)

-- Evento base: keepalive audit (opcional)
CreateThread(function()
  Wait(5000)
  print('[gtnx_core] started OK')
end)
