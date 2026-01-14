GTNX_ECO_SRV = GTNX_ECO_SRV or {}
local Pricing = GTNX_ECO_SRV.Pricing
local Shops = GTNX_ECO_SRV.Shops
local Paychecks = GTNX_ECO_SRV.Paychecks
local Sinks = GTNX_ECO_SRV.Sinks

local function hasCap(src, cap)
  if src <= 0 then return true end
  if GetResourceState('gtnx_power') == 'started' and exports.gtnx_power and exports.gtnx_power.Has then
    local ok, allowed = pcall(function() return exports.gtnx_power:Has(src, cap) end)
    if ok then return allowed == true end
  end
  return IsPlayerAceAllowed(src, cap)
end

exports('GetMultiplier', function() return Pricing.GetMultiplier() end)
exports('SetMultiplier', function(actorSrc, mult)
  if not hasCap(actorSrc, GTNX_ECO.cfg.perms.manage) then return false, 'no_perms' end
  return Pricing.SetMultiplier(actorSrc, mult)
end)

exports('SetItemPrice', function(actorSrc, item, price)
  if not hasCap(actorSrc, GTNX_ECO.cfg.perms.manage) then return false, 'no_perms' end
  return Pricing.SetItemPrice(actorSrc, item, price)
end)

exports('SetStoreMultiplier', function(actorSrc, store, mult)
  if not hasCap(actorSrc, GTNX_ECO.cfg.perms.manage) then return false, 'no_perms' end
  return Pricing.SetStoreMult(actorSrc, store, mult)
end)

exports('GetPrice', function(item, store) return Pricing.GetFinalPrice(item, store) end)
exports('GetPricingSnapshot', function() return Pricing.GetSnapshot() end)

exports('OpenShopPayload', function(src, storeId) return Shops.OpenPayload(src, storeId) end)
exports('Purchase', function(src, storeId, cart) return Shops.Purchase(src, storeId, cart) end)

exports('GivePaycheck', function(src, reason) return Paychecks.Give(src, reason) end)

exports('RegisterSink', function(def) return Sinks.Register(def) end)
