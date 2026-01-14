GTNX_SECURITY_SRV = GTNX_SECURITY_SRV or {}
GTNX_SECURITY_SRV.Integrity = GTNX_SECURITY_SRV.Integrity or {}

local C = GTNX_SECURITY.cfg
local I = GTNX_SECURITY_SRV.Integrity

local pending = {}  -- pending[src] = {nonce, dueAt}

local function metric(name, value)
  if not (C.metrics.enable and GetResourceState('gtnx_metrics') == 'started' and exports.gtnx_metrics) then return end
  pcall(function() exports.gtnx_metrics:Inc((C.metrics.prefix or 'security.') .. name, value or 1) end)
end

local function audit(ev, payload)
  if not (C.audit.enable and GetResourceState('gtnx_audit') == 'started' and exports.gtnx_audit) then return end
  pcall(function() exports.gtnx_audit:Write(ev, payload) end)
end

local function strike(src, reason, points)
  if not GTNX_SECURITY_SRV.Strikes then return end
  GTNX_SECURITY_SRV.Strikes.Add(src, reason, points or 1)
end

local function nonce()
  return tostring(math.random(100000,999999)) .. ':' .. tostring(GetGameTimer())
end

local function sendChallenge(src, timeoutSec, reason)
  if not C.integrity.enable then return end
  if src <= 0 then return end
  local n = nonce()
  pending[src] = { nonce=n, dueAt = GetGameTimer() + math.floor((timeoutSec or 10) * 1000), reason = reason or 'join' }
  TriggerClientEvent('gtnx:security:challenge', src, {
    nonce = n,
    res = GetCurrentResourceName(),
    v = GetResourceMetadata(GetCurrentResourceName(), 'version', 0) or '0',
  })
end

AddEventHandler('playerJoining', function()
  local src = source
  sendChallenge(src, C.integrity.timeoutSec, 'join')
end)

AddEventHandler('playerDropped', function()
  local src = source
  pending[src] = nil
end)

RegisterNetEvent('gtnx:security:challengeResp')
AddEventHandler('gtnx:security:challengeResp', function(payload)
  local src = source
  payload = payload or {}
  local p = pending[src]
  if not p then return end

  if tostring(payload.nonce or '') ~= tostring(p.nonce) then
    metric('integrity.bad_nonce', 1)
    audit('security.integrity.bad_nonce', { src=src, got=payload.nonce })
    strike(src, 'integrity_bad_nonce', 2)
    return
  end

  pending[src] = nil
  metric('integrity.ok', 1)
  audit('security.integrity.ok', { src=src, client = payload.client or {} })
end)

CreateThread(function()
  while true do
    Wait(1000)
    local nowT = GetGameTimer()
    for src, p in pairs(pending) do
      if nowT > (p.dueAt or 0) then
        pending[src] = nil
        metric('integrity.timeout', 1)
        audit('security.integrity.timeout', { src=src, reason=p.reason })

        local pts = (p.reason == 'recheck') and (C.integrity.recheck.strikesOnFail or 1) or (C.integrity.strikesOnFail or 2)
        strike(src, 'integrity_timeout', pts)

        if C.integrity.kickOnFail then
          DropPlayer(src, 'Security: integridad fallida (timeout).')
        end
      end
    end
  end
end)

-- periodic recheck
CreateThread(function()
  if not (C.integrity.enable and C.integrity.recheck and C.integrity.recheck.enable) then return end
  while true do
    Wait((C.integrity.recheck.everySec or 180) * 1000)
    for _, src in ipairs(GetPlayers()) do
      sendChallenge(tonumber(src), C.integrity.recheck.timeoutSec or 10, 'recheck')
    end
  end
end)

function I.ForceCheck(src)
  sendChallenge(src, 10, 'manual')
end
