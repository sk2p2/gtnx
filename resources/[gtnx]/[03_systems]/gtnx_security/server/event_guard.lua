GTNX_SECURITY_SRV = GTNX_SECURITY_SRV or {}
GTNX_SECURITY_SRV.EventGuard = GTNX_SECURITY_SRV.EventGuard or {}

local C = GTNX_SECURITY.cfg
local EG = GTNX_SECURITY_SRV.EventGuard
local AntiSpam = GTNX_SECURITY_SRV.AntiSpam

local registered = {} -- name -> opts

local function jenc(v) return json.encode(v) end

local function redact(tbl)
  if type(tbl) ~= 'table' then return tbl end
  local out = {}
  for k,v in pairs(tbl) do
    local lk = tostring(k):lower()
    local red = false
    for _, rk in ipairs(C.audit.redactKeys or {}) do
      if lk:find(tostring(rk), 1, true) then red = true break end
    end
    out[k] = red and '<redacted>' or v
  end
  return out
end

local function audit(ev, payload)
  if not (C.audit.enable and GetResourceState('gtnx_audit') == 'started' and exports.gtnx_audit) then return end
  local safe = payload
  if type(payload) == 'table' then safe = redact(payload) end
  pcall(function() exports.gtnx_audit:Write(ev, safe) end)
end

local function metric(name, value)
  if not (C.metrics.enable and GetResourceState('gtnx_metrics') == 'started' and exports.gtnx_metrics) then return end
  pcall(function() exports.gtnx_metrics:Inc((C.metrics.prefix or 'security.') .. name, value or 1) end)
end

local function strike(src, reason, points)
  if not GTNX_SECURITY_SRV.Strikes then return end
  GTNX_SECURITY_SRV.Strikes.Add(src, reason, points or 1)
end

local function payloadSizeOk(args)
  local ok, s = pcall(function() return #jenc(args) end)
  if not ok then return false, 0 end
  return s <= (C.antiSpam.payloadMaxBytes or 20000), s
end

local function inList(name, list)
  for _, v in ipairs(list or {}) do
    if v == name then return true end
  end
  return false
end

function EG.Register(name, handler, opts)
  opts = opts or {}
  registered[name] = opts

  RegisterNetEvent(name)
  AddEventHandler(name, function(...)
    local src = source
    local args = {...}

    if not C.eventGuard.enable then
      return handler(src, table.unpack(args))
    end

    -- denylist
    if inList(name, C.eventGuard.deny) then
      metric('event.deny', 1)
      audit('security.event.deny', { src=src, event=name })
      if C.eventGuard.denyAction == 'kick' then
        DropPlayer(src, 'Security: evento bloqueado.')
        return
      elseif C.eventGuard.denyAction == 'strike' then
        strike(src, 'deny_event:'..name, 2)
      end
      return
    end

    -- allowlist opcional
    if C.eventGuard.enableAllowlist and (not inList(name, C.eventGuard.allow)) then
      metric('event.not_allowed', 1)
      audit('security.event.not_allowed', { src=src, event=name })
      strike(src, 'not_allowed_event:'..name, 1)
      return
    end

    -- payload size
    local okSize, sz = payloadSizeOk(args)
    if not okSize then
      metric('payload.too_large', 1)
      audit('security.payload.too_large', { src=src, event=name, bytes=sz })
      strike(src, 'payload_too_large:'..name, 2)
      return
    end

    -- rate limit
    local rl = opts.rateLimit or C.antiSpam.default
    local key = 'evt:'..name
    if not AntiSpam.Allow(src, key, rl.rate, rl.burst) then
      metric('rate_limited', 1)
      audit('security.rate_limited', { src=src, event=name })
      if opts.strikesOnLimit ~= nil then
        strike(src, 'rate_limited:'..name, opts.strikesOnLimit)
      else
        strike(src, 'rate_limited:'..name, 1)
      end
      return
    end

    -- custom validate
    if type(opts.validate) == 'function' then
      local ok, err = opts.validate(src, args)
      if ok ~= true then
        metric('invalid', 1)
        audit('security.invalid_payload', { src=src, event=name, err=err })
        strike(src, 'invalid_payload:'..name, opts.strikesOnInvalid or 1)
        return
      end
    end

    handler(src, table.unpack(args))
  end)
end

-- Para eventos que no registraste en EG, podés “trackear” unknown spam:
RegisterNetEvent('gtnx:security:unknownEventPing')
AddEventHandler('gtnx:security:unknownEventPing', function(name)
  local src = source
  if not (C.antiSpam.unknownEvents and C.antiSpam.unknownEvents.enable) then return end
  name = tostring(name or 'unknown')

  local rl = C.antiSpam.unknownEvents
  if not AntiSpam.Allow(src, 'unknown:'..name, rl.rate, rl.burst) then
    metric('unknown.spam', 1)
    audit('security.unknown_event_spam', { src=src, name=name })
    strike(src, 'unknown_event_spam', rl.strikes or 1)
  end
end)

function EG.GetRegistered()
  return registered
end
