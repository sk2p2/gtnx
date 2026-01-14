GTNX_NEEDS_SRV = GTNX_NEEDS_SRV or {}
local DB = GTNX_NEEDS_SRV.DB
local State = GTNX_NEEDS_SRV.State

GTNX_NEEDS_SRV.Health = GTNX_NEEDS_SRV.Health or {}
local H = GTNX_NEEDS_SRV.Health

local function ownerId(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if exports.gtnx_audit and exports.gtnx_audit.Write then
    pcall(function() exports.gtnx_audit:Write(event, payload) end)
  end
end

local function shouldBlackout(st)
  if not GTNX_NEEDS.cfg.healthRules.blackout.enable then return false end
  local thr = GTNX_NEEDS.cfg.healthRules.blackout.threshold or 5
  if (st.hunger <= thr) or (st.thirst <= thr) then
    return (math.random() < (GTNX_NEEDS.cfg.healthRules.blackout.chancePerDamageTick or 0.12))
  end
  return false
end

CreateThread(function()
  Wait(3000)
  while true do
    Wait((GTNX_NEEDS.cfg.healthRules.damageTickSec or 10) * 1000)
    if not GTNX_NEEDS.cfg.healthRules.enable then goto cont end

    for _, src in ipairs(GetPlayers()) do
      src = tonumber(src)
      if src then
        local o, st = State.Get(src)
        if (st.hunger <= 0.0) or (st.thirst <= 0.0) then
          local dmg = GTNX_NEEDS.cfg.healthRules.damagePerTick or 4
          TriggerClientEvent('gtnx:needs:applyDamage', src, dmg)

          if shouldBlackout(st) then
            TriggerClientEvent('gtnx:needs:blackout', src, GTNX_NEEDS.cfg.healthRules.blackout.durationMs or 4500)
          end

          audit('needs.critical_damage', { owner_id=o, hunger=st.hunger, thirst=st.thirst, dmg=dmg })
        end
      end
    end

    ::cont::
  end
end)
