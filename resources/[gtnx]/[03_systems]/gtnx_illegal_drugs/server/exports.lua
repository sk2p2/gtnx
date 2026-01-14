GTNX_DRUGS_SRV = GTNX_DRUGS_SRV or {}
local Use = GTNX_DRUGS_SRV.Use
local Crafting = GTNX_DRUGS_SRV.Crafting
local Dealers = GTNX_DRUGS_SRV.Dealers
local Routes = GTNX_DRUGS_SRV.Routes
local Items = GTNX_DRUGS_SRV.Items

exports('GetDrugConfig', function()
  return GTNX_DRUGS.cfg.drugs
end)

exports('IsKnownItem', function(item)
  return Items.IsKnown(item)
end)

exports('TryUseDrug', function(src, drugKey)
  return Use.TryUse(src, drugKey)
end)

exports('Craft', function(src, drugKey, kind)
  return Crafting.Craft(src, drugKey, kind)
end)

exports('GetDealers', function()
  return Dealers.Payload()
end)

exports('ListRoutes', function()
  return Routes.List()
end)
