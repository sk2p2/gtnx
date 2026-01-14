GTNX_DRUGS = GTNX_DRUGS or {}

GTNX_DRUGS.cfg = {
  debug = (GetConvar('gtnx:drugsDebug', '0') == '1'),

  commands = {
    ui = 'drugs',
  },

  rateLimit = {
    windowSec = 10,
    maxReq = 18,
  },

  payments = {
    dirtyWallet = 'dirty',
    cashWallet  = 'cash',
  },

  ui = {
    title = 'Contrabando (RP)',
    enable = true,
  },

  effects = {
    -- default rules when not specified on effect
    defaultPolicy = 'refresh', -- refresh | stack | deny
    maxConcurrent = 6,
    maxIntensity = 2.0, -- clamp for multipliers
  },

  heat = {
    enabled = true,
    baseChance = 0.03,
    chancePerPoint = 0.002,
    gainOnDeal = 1,
    gainOnRoute = 2,
    decayIntervalMin = 25,
    decayAmount = 1,
    min = 0,
    max = 120,
    alertEvent = true, -- triggers 'gtnx:drugs:alert'
  },

  -- Stations for crafting (IN-GAME)
  stations = {
    -- example points; replace with your Argentina map points
    process = {
      { id='proc_01', label='Mesa de Proceso', coords=vec3(1392.2, 3606.2, 38.9), radius=2.0 },
    },
    package = {
      { id='pack_01', label='Empaquetado', coords=vec3(1388.8, 3603.9, 38.9), radius=2.0 },
    },
  },

  -- Drugs definitions (abstract in-game chain)
  drugs = {
    -- “Green”
    green = {
      label = 'Green (RP)',
      rawItem = 'green_leaf',
      processedItem = 'green_pouch',
      packagedItem = 'green_bag',

      processRecipe = { -- raw -> processed
        inputs = { {item='green_leaf', qty=6} },
        outputs = { {item='green_pouch', qty=1} },
        timeSec = 10,
      },

      packageRecipe = { -- processed -> packaged
        inputs = { {item='green_pouch', qty=3}, {item='baggy', qty=1} },
        outputs = { {item='green_bag', qty=1} },
        timeSec = 8,
      },

      use = {
        item = 'green_bag',
        effects = {
          { id='relax', label='Relajación', durationSec=180, policy='refresh',
            modifiers = { stress=-0.35, stamina=1.15 } },
          { id='blur', label='Visión leve', durationSec=90, policy='refresh',
            modifiers = { screenfx='DrugsMichaelAliensFight' } },
        }
      }
    },

    -- “White”
    white = {
      label = 'White (RP)',
      rawItem = 'white_powder_raw',
      processedItem = 'white_powder',
      packagedItem = 'white_pack',

      processRecipe = {
        inputs = { {item='white_powder_raw', qty=4} },
        outputs = { {item='white_powder', qty=1} },
        timeSec = 12,
      },

      packageRecipe = {
        inputs = { {item='white_powder', qty=2}, {item='baggy', qty=1} },
        outputs = { {item='white_pack', qty=1} },
        timeSec = 10,
      },

      use = {
        item = 'white_pack',
        effects = {
          { id='rush', label='Rush', durationSec=120, policy='refresh',
            modifiers = { speed=1.15, stamina=1.25 } },
          { id='tunnel', label='Enfoque', durationSec=60, policy='refresh',
            modifiers = { recoil=0.85 } },
        }
      }
    },

    -- “Red”
    red = {
      label = 'Red (RP)',
      rawItem = 'red_chem_raw',
      processedItem = 'red_chem',
      packagedItem = 'red_caps',

      processRecipe = {
        inputs = { {item='red_chem_raw', qty=5} },
        outputs = { {item='red_chem', qty=1} },
        timeSec = 14,
      },

      packageRecipe = {
        inputs = { {item='red_chem', qty=2}, {item='capsule', qty=1} },
        outputs = { {item='red_caps', qty=1} },
        timeSec = 10,
      },

      use = {
        item = 'red_caps',
        effects = {
          { id='tank', label='Resistencia (RP)', durationSec=140, policy='refresh',
            modifiers = { armor=20, damageTaken=0.92 } }, -- IN-GAME scaling
          { id='adrenal', label='Adrenalina', durationSec=90, policy='refresh',
            modifiers = { speed=1.08, melee=1.12 } },
        }
      }
    },
  },

  -- Dealer NPCs (IN-GAME)
  dealers = {
    enabled = true,
    npcs = {
      {
        id='dealer_01',
        label='Dealer (RP)',
        model='g_m_y_mexgoon_02',
        coords=vec4(125.9, -1936.0, 21.4, 220.0),
        radius=2.0,
        -- What they sell (packaged items)
        stock = {
          { item='green_bag', label='Green Bag', price=2200, currency='dirty' },
          { item='white_pack', label='White Pack', price=3800, currency='dirty' },
          { item='red_caps', label='Red Caps', price=5200, currency='dirty' },
        },
      }
    }
  },

  -- Routes (IN-GAME deliveries)
  routes = {
    enabled = true,
    maxActivePerPlayer = 1,
    cooldownSec = 180,

    jobs = {
      {
        id='route_green',
        label='Ruta Green (RP)',
        rewardDirtyMin=9000,
        rewardDirtyMax=17000,
        steps = {
          { label='Pickup (RP)', coords=vec3(1527.5, 1729.1, 110.0) },
          { label='Drop (RP)',   coords=vec3(-156.3, 6144.0, 31.2) },
        },
      },
      {
        id='route_white',
        label='Ruta White (RP)',
        rewardDirtyMin=12000,
        rewardDirtyMax=21000,
        steps = {
          { label='Pickup (RP)', coords=vec3(1983.1, 3052.1, 47.2) },
          { label='Drop (RP)',   coords=vec3(1091.6, -3196.5, -39.9) },
        },
      },
    }
  },

  perms = {
    restricted = 'gtnx.drugs.restricted',
    manage = 'gtnx.drugs.manage',
  }
}
