GTNX_APTS = GTNX_APTS or {}

GTNX_APTS.cfg = {
  debug = (GetConvar('gtnx:apartmentsDebug', '0') == '1'),

  locale = 'es',

  -- Keybind (client)
  interactKey = 38, -- E

  -- Staff perms (capability) - fallback ACE
  perms = {
    manage = 'gtnx.apartments.manage',
    forceEnter = 'gtnx.apartments.forceEnter',
  },

  -- Instancing buckets
  instance = {
    baseBucket = 12000,  -- bucket = baseBucket + unitId
    clearOnDrop = true,
  },

  -- Rent rules
  rent = {
    enabled = true,
    periodHours = 168, -- 7 días
    graceHours = 12,   -- tolerancia
    lockWhenOverdue = true,
  },

  -- Economy (prices / taxes hook later)
  economy = {
    buyWallet = 'bank',
    rentWallet = 'bank',
    refundOnCancel = false,
  },

  -- Markers / blips defaults (you can set per building in DB later)
  markers = {
    drawDist = 18.0,
    interactDist = 1.6,
  },

  -- Interiors presets (you can add more)
  interiors = {
    {
      id = 'apt_low_1',
      label = 'Depto Básico',
      -- coords inside (simple teleport interior)
      inside = vector3(266.0, -1007.5, -101.0),
      heading = 0.0,
      exitOffset = vector3(0.0, 0.8, 0.0),
    },
    {
      id = 'apt_mid_1',
      label = 'Depto Medio',
      inside = vector3(346.5, -1012.9, -99.2),
      heading = 180.0,
      exitOffset = vector3(0.0, 0.8, 0.0),
    },
    {
      id = 'apt_high_1',
      label = 'Depto Premium',
      inside = vector3(-781.9, 326.0, 223.3),
      heading = 180.0,
      exitOffset = vector3(0.0, 0.8, 0.0),
    },
  },

  -- Storage placeholder sizes (integrate later with gtnx_inventory)
  storage = {
    defaultSlots = 40,
    defaultWeight = 30000,
  }
}
