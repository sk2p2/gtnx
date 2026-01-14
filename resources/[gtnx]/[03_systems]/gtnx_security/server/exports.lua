GTNX_SECURITY_SRV = GTNX_SECURITY_SRV or {}

local C = GTNX_SECURITY.cfg

-- STRIKES
GTNX_SECURITY_SRV.Strikes = GTNX_SECURITY_SRV.Strikes or {}
local S = GTNX_SECURITY_SRV.Strikes

local strikes = {} -- strikes[src] = {points, lastAt}

local function metric(name, value)
  if not (C.metrics.enable and GetResourceState('gtnx_metrics') == 'started' and exports.gtnx_metrics) then return end
  pcall(function() exports.gtnx_metrics:Inc((C.metrics.prefix or 'security.') .. name, value or 1) end)
end

local function audit(ev, payload)
  if not (C.audit.enable and GetResourceState('gtnx_audit') == 'started' and exports.gtnx_audit) then return end
  pcall(function() exports.gtnx_audit:Write(ev, payload) end)
end

function S.Get(src)
  local s = strikes[src]
  return s and s.points or 0
end

function S.Add(src, reason, points)
  if not (C.strikes and C.strikes.enable) then return end
  if src <= 0 then return end

  local s = strikes[src]
  if not s then s = { points = 0, lastAt = GetGameTimer() } strikes[src] = s end
  s.points = (s.points or 0) + (points or 1)
  s.lastAt = GetGameTimer()

  metric('strikes.add', points or 1)
  audit('security.strike', { src=src, reason=reason, points=points or 1, total=s.points })

  if C.strikes.warnAt and s.points >= C.strikes.warnAt and (s._warned ~= true) then
    s._warned = true
    print(('[gtnx_security] WARN src=%s strikes=%d reason=%s'):format(src, s.points, tostring(reason)))
  end

  if C.strikes.kickAt and s.points >= C.strikes.kickAt then
    metric('action.kick', 1)
    DropPlayer(src, 'Security: actividad sospechosa.')
    return
  end

  if C.strikes.banAt and s.points >= C.strikes.banAt and C.strikes.banAt < 999 then
    -- hook futuro (ban system)
    metric('action.ban', 1)
    DropPlayer(src, 'Security: baneado.')
  end
end

AddEventHandler('playerDropped', function()
  strikes[source] = nil
end)

-- decay
CreateThread(function()
  if not (C.strikes and C.strikes.enable and C.strikes.decay) then return end
  while true do
    Wait((C.strikes.decay.everySec or 30) * 1000)
    for src, s in pairs(strikes) do
      s.points = math.max(0, (s.points or 0) - (C.strikes.decay.amount or 1))
      if s.points == 0 then strikes[src] = nil end
    end
  end
end)

-- PUBLIC EXPORTS
local EG = GTNX_SECURITY_SRV.EventGuard
local Integrity = GTNX_SECURITY_SRV.Integrity
local AntiSpam = GTNX_SECURITY_SRV.AntiSpam

exports('RegisterSecureNetEvent', function(name, handler, opts)
  return EG.Register(name, handler, opts)
end)

exports('AllowRate', function(src, key, rate, burst)
  return AntiSpam.Allow(src, key, rate, burst)
end)

exports('AddStrike', function(src, reason, points)
  return S.Add(src, reason, points)
end)

exports('GetStrikes', function(src)
  return S.Get(src)
end)

exports('ForceIntegrityCheck', function(src)
  return Integrity.ForceCheck(src)
end)

-- Optional: command spam hook
AddEventHandler('chatMessage', function(src, name, msg)
  if not (C.antiSpam.enable) then return end
  local ok = AntiSpam.Allow(src, 'chat', C.antiSpam.chat.rate, C.antiSpam.chat.burst)
  if not ok then
    metric('chat.rate_limited', 1)
    audit('security.chat.rate_limited', { src=src })
    S.Add(src, 'chat_spam', 1)
    CancelEvent()
  end
end)
