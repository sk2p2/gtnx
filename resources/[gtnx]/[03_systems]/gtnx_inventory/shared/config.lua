GTNX_INV = GTNX_INV or {}

GTNX_INV.cfg = {
  debug = (GetConvar('gtnx:invDebug', '0') == '1'),

  commands = {
    inv = 'inv',
  },

  ui = {
    title = 'Inventario',
    enable = true,
  },

  limits = {
    slots = 40,
    maxWeight = 30.0,      -- kg
    maxStack = 9999,
  },

  antiSpam = {
    windowSec = 10,
    maxReq = 30,
  },

  drop = {
    enabled = true,
    dropRadius = 2.0,
    despawnMin = 25, -- minutes
  },

  containers = {
    defaultSlots = 40,
    defaultWeight = 60.0,
  },

  durability = {
    enabled = true,
    defaultMax = 100,
  },

  crafting = {
    enabled = true,
    stations = {
      { id='craft_basic', label='Mesa (RP)', coords=vec3(279.9, -306.7, 49.0), radius=2.0 },
    },
    recipes = {
      -- ejemplo: baggy x5
      baggy = {
        label = 'Bolsitas',
        timeSec = 6,
        inputs = { { item='plastic', qty=2 } },
        outputs = { { item='baggy', qty=5 } },
      }
    }
  },

  -- Prefer pulling item defs from gtnx_data if exists.
  preferDataResource = true,
}
