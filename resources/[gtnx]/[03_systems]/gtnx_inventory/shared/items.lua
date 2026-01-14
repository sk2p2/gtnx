GTNX_INV = GTNX_INV or {}

-- Definiciones fallback (si no existe gtnx_data:GetItems()).
-- weight en KG, stack=true/false, unique=true/false
GTNX_INV.items = {
  money = { label='Cash', weight=0.0, stack=true, unique=false, usable=false },
  baggy = { label='Baggy', weight=0.01, stack=true, unique=false, usable=false },
  capsule = { label='Cápsula', weight=0.01, stack=true, unique=false, usable=false },
  plastic = { label='Plástico', weight=0.05, stack=true, unique=false, usable=false },

  bandage = { label='Vendaje', weight=0.05, stack=true, unique=false, usable=true, durability=false },

  lockpick = { label='Ganzúa', weight=0.10, stack=true, unique=false, usable=true, durability=true, durabilityLossOnUse=8 },
  advancedlockpick = { label='Ganzúa Pro', weight=0.12, stack=true, unique=false, usable=true, durability=true, durabilityLossOnUse=5 },

  radio_jammer = { label='Inhibidor', weight=0.45, stack=false, unique=true, usable=true, durability=true, durabilityLossOnUse=2 },
  fake_id = { label='Docs Falsos', weight=0.02, stack=false, unique=true, usable=true, durability=false },

  -- drugs items (for your gtnx_illegal_drugs)
  green_leaf = { label='Green Leaf (RP)', weight=0.02, stack=true, unique=false, usable=false },
  green_pouch = { label='Green Pouch (RP)', weight=0.03, stack=true, unique=false, usable=false },
  green_bag = { label='Green Bag (RP)', weight=0.04, stack=true, unique=false, usable=true, durability=false },

  white_powder_raw = { label='White Raw (RP)', weight=0.02, stack=true, unique=false, usable=false },
  white_powder = { label='White Powder (RP)', weight=0.03, stack=true, unique=false, usable=false },
  white_pack = { label='White Pack (RP)', weight=0.04, stack=true, unique=false, usable=true, durability=false },

  red_chem_raw = { label='Red Raw (RP)', weight=0.03, stack=true, unique=false, usable=false },
  red_chem = { label='Red Chem (RP)', weight=0.04, stack=true, unique=false, usable=false },
  red_caps = { label='Red Caps (RP)', weight=0.04, stack=true, unique=false, usable=true, durability=false },
}

function GTNX_INV.GetItemDef(name)
  name = tostring(name or ''):lower()
  if GTNX_INV.cfg.preferDataResource and GetResourceState('gtnx_data') == 'started' and exports.gtnx_data and exports.gtnx_data.GetItems then
    local ok, items = pcall(function() return exports.gtnx_data:GetItems() end)
    if ok and type(items) == 'table' and items[name] then return items[name] end
  end
  return GTNX_INV.items[name]
end

function GTNX_INV.GetAllItemDefs()
  if GTNX_INV.cfg.preferDataResource and GetResourceState('gtnx_data') == 'started' and exports.gtnx_data and exports.gtnx_data.GetItems then
    local ok, items = pcall(function() return exports.gtnx_data:GetItems() end)
    if ok and type(items) == 'table' then return items end
  end
  return GTNX_INV.items
end
