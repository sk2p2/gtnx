GTNX_DATA = GTNX_DATA or {}

-- Precios base (para shops en gtnx_economy)
GTNX_DATA.storePrices = {
  ['24_7'] = {
    water = 1200,
    bread = 1800,
    bandage = 6500,
    phone = 85000,
  },

  pharmacy = {
    bandage = 5000,
  },

  hardware = {
    repairkit = 185000,
    lockpick = 120000,
  }
}

return GTNX_DATA.storePrices
