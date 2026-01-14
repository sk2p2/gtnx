GTNX_DRUGS_SRV = GTNX_DRUGS_SRV or {}
local DB = GTNX_DRUGS_SRV.DB
local Effects = GTNX_DRUGS_SRV.Effects

GTNX_DRUGS_SRV.Crafting = GTNX_DRUGS_SRV.Crafting or {}
local Crafting = GTNX_DRUGS_SRV.Crafting

local function hasInv()
  return GetResourceState('gtnx_inventory') == 'started' and exports.gtnx_inventory ~= nil
end

local function invHas(src, item, qty)
  local ok, v = pcall(function() return exports.gtnx_inventory:HasItem(src, item, qty) end)
  if ok then return v == true end
  return false
end

local function invRemove(src, item, qty)
  local ok, v = pcall(function() return exports.gtnx_inventory:RemoveItem(src, item, qty, { reason='drug_craft' }) end)
  if ok then return v == true end
  return false
end

local function invGive(src, item, qty)
  pcall(function() exports.gtnx_inventory:GiveItem(src, item, qty, { reason='drug_craft' }) end)
end

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

local function getOwnerIdFromSrc(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

local function validateRecipe(src, recipe)
  for _, inp in ipairs(recipe.inputs or {}) do
    local item = tostring(inp.item or ''):lower()
    local qty  = math.floor(tonumber(inp.qty) or 0)
    if item == '' or qty < 1 then return false, 'bad_recipe' end
    if not invHas(src, item, qty) then return false, 'missing_items' end
  end
  return true
end

local function consumeInputs(src, recipe)
  for _, inp in ipairs(recipe.inputs or {}) do
    local item = tostring(inp.item or ''):lower()
    local qty  = math.floor(tonumber(inp.qty) or 0)
    if not invRemove(src, item, qty) then return false end
  end
  return true
end

local function giveOutputs(src, recipe)
  for _, out in ipairs(recipe.outputs or {}) do
    local item = tostring(out.item or ''):lower()
    local qty  = math.floor(tonumber(out.qty) or 0)
    if item ~= '' and qty > 0 then
      invGive(src, item, qty)
    end
  end
end

function Crafting.Craft(src, drugKey, kind)
  if not hasInv() then return false, 'no_inventory' end

  drugKey = tostring(drugKey or '')
  kind = tostring(kind or '') -- 'process' or 'package'
  local d = (GTNX_DRUGS.cfg.drugs or {})[drugKey]
  if not d then return false, 'drug_not_found' end

  local recipe = (kind == 'process' and d.processRecipe) or (kind == 'package' and d.packageRecipe)
  if not recipe then return false, 'recipe_not_found' end

  local okV, err = validateRecipe(src, recipe)
  if not okV then return false, err end

  if not consumeInputs(src, recipe) then return false, 'consume_failed' end

  local t = math.floor(tonumber(recipe.timeSec) or 5)
  t = math.max(2, math.min(60, t))

  -- “craft time” simulated server-side (so no cheat client)
  local ownerId = getOwnerIdFromSrc(src)
  DB.Execute([[
    INSERT INTO gtnx_drugs_tx (owner_id, tx_type, amount, meta_json, created_at)
    VALUES (?, 'craft_start', 0, ?, UNIX_TIMESTAMP())
  ]], { ownerId, DB.jsonEncode({ drugKey=drugKey, kind=kind, seconds=t }) })

  audit('drugs.craft.start', { src=src, owner_id=ownerId, drugKey=drugKey, kind=kind, seconds=t })

  CreateThread(function()
    Wait(t * 1000)
    if GetPlayerName(src) then
      giveOutputs(src, recipe)
      DB.Execute([[
        INSERT INTO gtnx_drugs_tx (owner_id, tx_type, amount, meta_json, created_at)
        VALUES (?, 'craft_finish', 0, ?, UNIX_TIMESTAMP())
      ]], { ownerId, DB.jsonEncode({ drugKey=drugKey, kind=kind, outputs=recipe.outputs }) })
      audit('drugs.craft.finish', { src=src, owner_id=ownerId, drugKey=drugKey, kind=kind })
      TriggerClientEvent('gtnx:drugs:notify', src, 'Craft completado (RP).', 'success')
    end
  end)

  return true, { seconds=t }
end

RegisterNetEvent('gtnx:drugs:craft', function(drugKey, kind, reqId)
  local src = source
  local ok, dataOrErr = Crafting.Craft(src, drugKey, kind)
  TriggerClientEvent('gtnx:drugs:craftResp', src, reqId, ok==true, ok and dataOrErr or nil, ok and nil or dataOrErr)
end)
