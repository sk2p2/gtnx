GTNX_DATA = GTNX_DATA or {}

-- Crafting (ej: blackmarket / jobs)
GTNX_DATA.crafting = {
  -- Ejemplo: “kit de reparación” (si querés que se pueda craftear)
  repairkit = {
    output = { item='repairkit', count=1 },
    timeSec = 18,
    station = 'workbench',
    requires = {
      { item='bread', count=1 }, -- placeholders, los cambiamos por materiales reales después
      { item='water', count=1 },
    }
  }
}

return GTNX_DATA.crafting
