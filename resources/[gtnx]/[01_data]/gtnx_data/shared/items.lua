GTNX_DATA = GTNX_DATA or {}

-- Items “core” (inventario, needs, drogas, etc.)
-- Reglas:
-- id único
-- weight en gramos (para economía realista)
-- stackMax máximo por slot
-- legal = true/false
GTNX_DATA.items = {
  water = { label='Agua', weight=350, stackMax=10, legal=true, use='drink', thirst=25 },
  bread = { label='Pan', weight=250, stackMax=10, legal=true, use='eat', hunger=20 },

  phone = { label='Teléfono', weight=220, stackMax=1, legal=true, use='phone' },
  idcard = { label='DNI', weight=5, stackMax=1, legal=true, use='document' },

  bandage = { label='Venda', weight=30, stackMax=10, legal=true, use='heal', heal=10 },

  weed_bag = { label='Bolsa de Marihuana', weight=10, stackMax=50, legal=false, use='drug', drug='weed' },
  coke_bag = { label='Bolsa de Cocaína', weight=10, stackMax=50, legal=false, use='drug', drug='coke' },

  lockpick = { label='Ganzúa', weight=120, stackMax=5, legal=false, use='tool' },
  repairkit = { label='Kit de reparación', weight=2500, stackMax=1, legal=true, use='tool' },
}

-- Quick lookup
GTNX_DATA.itemsById = GTNX_DATA.itemsById or GTNX_DATA.items

return GTNX_DATA.items
