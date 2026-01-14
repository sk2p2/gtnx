GTNX_VIP_SRV = GTNX_VIP_SRV or {}
local VIP = GTNX_VIP_SRV.VIP
local Perks = GTNX_VIP_SRV.Perks

local function regSecure(name, handler)
  if GetResourceState('gtnx_security')=='started' and exports.gtnx_security then
    exports.gtnx_security:RegisterSecureNetEvent(name, handler, {
      rateLimit = { rate=6, burst=10 },
      strikesOnLimit = 1
    })
  else
    RegisterNetEvent(name)
    AddEventHandler(name, function(...) handler(source, ...) end)
  end
end

local function notify(src, msg, typ)
  TriggerClientEvent('gtnx:vip:notify', src, msg, typ or 'info')
end

-- exports
exports('Get', function(src) return VIP.Get(src) end)
exports('GetByOwnerId', function(ownerId) return VIP.GetByOwnerId(ownerId) end)
exports('SetTier', function(actorSrcOr0, targetOwnerId, tier, days, reason) return VIP.SetTier(actorSrcOr0, targetOwnerId, tier, days, reason) end)
exports('Extend', function(actorSrcOr0, targetOwnerId, addDays, reason) return VIP.Extend(actorSrcOr0, targetOwnerId, addDays, reason) end)

exports('GetTier', function(src) return Perks.GetTier(src) end)
exports('GetPerks', function(src) return Perks.GetPerks(src) end)
exports('GetPerk', function(src, key, default) return Perks.GetPerk(src, key, default) end)

-- UI: pedir mi estado vip
regSecure('gtnx:vip:request', function(src, reqId)
  local v = VIP.Get(src)
  local perks = Perks.GetPerks(src)
  TriggerClientEvent('gtnx:vip:resp', src, reqId, true, { vip=v, perks=perks, tiers=GTNX_VIP.TIERS })
end)

-- Staff: set vip (para panel owner/staff)
regSecure('gtnx:vip:staff:set', function(src, targetOwnerId, tier, days, reason)
  if not VIP.IsStaff(src) then notify(src, 'No tenés permisos.', 'error') return end
  local ok, res = VIP.SetTier(src, targetOwnerId, tier, days, reason)
  notify(src, ok and 'VIP actualizado.' or ('Error: '..tostring(res)), ok and 'success' or 'error')
end)
