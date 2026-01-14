-- Helpers
function table.clone(t)
  if type(t) ~= 'table' then return t end
  local out = {}
  for k,v in pairs(t) do out[k] = table.clone(v) end
  return out
end

GTNX_INV_SRV = GTNX_INV_SRV or {}
local Inv = GTNX_INV_SRV.Inv
local C = GTNX_INV_SRV.Containers
local Craft = GTNX_INV_SRV.Craft

exports('GiveItem', function(src, item, qty, meta)
  return Inv.Give(src, item, qty, meta or {})
end)

exports('RemoveItem', function(src, item, qty, meta)
  return Inv.Remove(src, item, qty, meta or {})
end)

exports('HasItem', function(src, item, qty)
  return Inv.Has(src, item, qty or 1)
end)

exports('GetInventory', function(src)
  local ownerId, inv = Inv.Get(src)
  return Inv.GetPublicState(ownerId, inv)
end)

exports('OpenInventory', function(src)
  TriggerClientEvent('gtnx:inv:openClient', src)
end)

exports('RegisterUsableItem', function(item, fn)
  return Inv.RegisterUsable(item, fn)
end)

exports('OpenContainer', function(src, containerId, opts)
  return C.Open(src, containerId, opts or {})
end)

exports('CloseContainer', function(src)
  return C.Close(src)
end)

exports('Craft', function(src, recipeId)
  return Craft.Craft(src, recipeId)
end)

exports('GetItemDef', function(name)
  return GTNX_INV.GetItemDef(name)
end)

exports('GetAllItemDefs', function()
  return GTNX_INV.GetAllItemDefs()
end)
