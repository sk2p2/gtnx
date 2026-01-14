GTNX_INV_SRV = GTNX_INV_SRV or {}
local DB = GTNX_INV_SRV.DB
local Inv = GTNX_INV_SRV.Inv

GTNX_INV_SRV.Craft = GTNX_INV_SRV.Craft or {}
local Craft = GTNX_INV_SRV.Craft

local function getOwnerId(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

function Craft.Craft(src, recipeId)
  if not GTNX_INV.cfg.crafting.enabled then return false, 'disabled' end
  recipeId = tostring(recipeId or '')
  local r = GTNX_INV.cfg.crafting.recipes[recipeId]
  if not r then return false, 'recipe_not_found' end

  -- validate inputs
  for _, inp in ipairs(r.inputs or {}) do
    if not Inv.Has(src, inp.item, inp.qty) then
      return false, 'missing_items'
    end
  end

  -- consume
  for _, inp in ipairs(r.inputs or {}) do
    local ok = Inv.Remove(src, inp.item, inp.qty, { reason='craft' })
    if not ok then return false, 'consume_failed' end
  end

  local sec = math.max(2, math.min(60, tonumber(r.timeSec) or 5))
  local ownerId = getOwnerId(src)

  DB.Execute('INSERT INTO gtnx_inv_tx (owner_id, tx_type, meta_json, created_at) VALUES (?, ?, ?, UNIX_TIMESTAMP())',
    { ownerId, 'craft_start', DB.jsonEncode({ recipeId=recipeId, seconds=sec }) })
  audit('inventory.craft.start', { owner_id=ownerId, recipeId=recipeId })

  CreateThread(function()
    Wait(sec * 1000)
    if not GetPlayerName(src) then return end
    for _, out in ipairs(r.outputs or {}) do
      Inv.Give(src, out.item, out.qty, { reason='craft', recipeId=recipeId })
    end
    DB.Execute('INSERT INTO gtnx_inv_tx (owner_id, tx_type, meta_json, created_at) VALUES (?, ?, ?, UNIX_TIMESTAMP())',
      { ownerId, 'craft_finish', DB.jsonEncode({ recipeId=recipeId }) })
    audit('inventory.craft.finish', { owner_id=ownerId, recipeId=recipeId })
    TriggerClientEvent('gtnx:inv:notify', src, ('Craft OK: %s'):format(r.label or recipeId), 'success')
  end)

  return true, { seconds=sec }
end

RegisterNetEvent('gtnx:inv:craft', function(recipeId, reqId)
  local src = source
  local ok, dataOrErr = Craft.Craft(src, recipeId)
  TriggerClientEvent('gtnx:inv:craftResp', src, reqId, ok==true, ok and dataOrErr or nil, ok and nil or dataOrErr)
end)
