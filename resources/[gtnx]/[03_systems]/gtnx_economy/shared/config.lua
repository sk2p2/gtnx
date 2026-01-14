GTNX_ECO = GTNX_ECO or {}

GTNX_ECO.cfg = {
  debug = (GetConvar('gtnx:economyDebug', '0') == '1'),

  -- If gtnx_accounts exists: which wallet to charge/pay
  wallets = {
    defaultPay = 'bank',
    defaultCharge = 'bank',
  },

  rateLimit = {
    windowSec = 10,
    maxReq = 18,
  },

  pricing = {
    -- base multiplier applied to all prices (anti-inflation can move this)
    baseMultiplier = 1.00,
    minMultiplier = 0.70,
    maxMultiplier = 1.60,

    -- per-store multiplier
    storeMultipliers = {
      -- ['24_7'] = 1.00,
      -- ['hardware'] = 1.05,
    },

    -- per-item overrides (base price)
    itemBasePrice = {
      water = 120,
      bread = 180,
      phone = 25000,
      repairkit = 1200,
    },
  },

  shops = {
    command = 'shop',

    maxDistance = 3.0,
    maxCartItems = 24,
    maxQtyPerLine = 250,

    -- Fallback shops if gtnx_data not present
    catalog = {
      ['24_7'] = {
        label = '24/7',
        payWallet = 'bank',
        items = {
          { item='water', label='Agua', price=120 },
          { item='bread', label='Pan', price=180 },
          { item='phone', label='Teléfono', price=25000 },
        }
      },
      ['hardware'] = {
        label = 'Ferretería',
        payWallet = 'bank',
        items = {
          { item='repairkit', label='Kit Reparación', price=1200 },
        }
      }
    }
  },

  paychecks = {
    enabled = true,

    -- minutes between paychecks
    intervalMin = 25,

    -- anti-afk: require last heartbeat within this many seconds
    requireHeartbeat = true,
    heartbeatMaxAgeSec = 160,

    -- fallback by job if gtnx_data jobs not present
    jobBaseSalary = {
      unemployed = 0,
      police = 4200,
      ambulance = 3600,
      mechanic = 3200,
      taxi = 2600,
    },

    -- bonus by grade number (0..N)
    gradeBonus = {
      [0] = 1.00,
      [1] = 1.10,
      [2] = 1.20,
      [3] = 1.35,
      [4] = 1.55,
    },

    -- optional “clean economy”: clamp absurd salaries
    minPay = 0,
    maxPay = 25000,
  },

  sinks = {
    enabled = true,
    intervalMin = 60,

    -- global sinks applied to everyone
    global = {
      -- { key='phone_bill', label='Servicio Telefónico', amount=350, wallet='bank' },
    },
  },

  antiInflation = {
    enabled = true,
    intervalMin = 45,

    -- We compute a simple flow score from purchases+paychecks over window
    windowMin = 90,

    -- If purchases are too high vs pay (inflation pressure), raise multiplier slightly
    raiseIfNetOutflowBelow = -500000,  -- (outflow - inflow) threshold
    lowerIfNetOutflowAbove =  500000,  -- opposite direction threshold

    step = 0.02, -- multiplier change per cycle
  },

  perms = {
    manage = 'gtnx.economy.manage',
  }
}
