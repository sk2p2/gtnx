GTNX_VEH = GTNX_VEH or {}

GTNX_VEH.cfg = {
  debug = (GetConvar('gtnx:vehDebug','0') == '1'),

  plates = {
    format = 'AAA111',     -- simple
    retries = 30,
  },

  security = {
    staffAce = 'gtnx.vehicles.staff',
  },

  economy = {
    -- fallback si no hay gtnx_data
    defaultPrice = 120000,
    taxesIncluded = false,
  },

  garages = {
    -- marcadores base (placeholder). Después lo conectamos con gtnx_data/zones
    list = {
      { id='pillbox', label='Garage Pillbox', x=215.1, y=-810.8, z=30.7, h=338.0 },
      { id='sandy',   label='Garage Sandy',   x=1736.6, y=3710.1, z=34.1, h=21.0  },
    },

    storeDistance = 25.0,
    spawnDistance = 65.0,
    spawnClearRadius = 3.0,
  },

  keys = {
    allowHotwire = true,
    hotwireSeconds = 20,
  },

  maintenance = {
    enable = true,
    -- desgaste por minuto de motor encendido (simple y barato)
    wearPerMinute = 0.15,          -- baja condición 0..100
    minCondition = 5,
    repair = {
      baseCost = 1500,
      costPerMissing = 55,         -- (100-cond)*costPerMissing
    }
  },

  insurance = {
    enable = true,
    defaultTier = 'basic',
    tiers = {
      basic = { premiumDaily = 250,  claimPct = 0.55, cooldownHours = 24 },
      plus  = { premiumDaily = 450,  claimPct = 0.75, cooldownHours = 18 },
      elite = { premiumDaily = 700,  claimPct = 0.90, cooldownHours = 12 },
    }
  },

  impound = {
    enable = true,
    feeBase = 2500,
    feePerDay = 900,
    yard = { x=409.4, y=-1623.6, z=29.3, h=229.0 },
  },

  delinquency = {
    -- hook con gtnx_tax
    blockSpawnIfDelinquent = true,
    blockTransferIfDelinquent = true,
  }
}
