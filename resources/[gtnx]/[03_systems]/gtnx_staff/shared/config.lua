GTNX_STAFF = GTNX_STAFF or {}

GTNX_STAFF.cfg = {
  debug = (GetConvar('gtnx:staffDebug','0') == '1'),

  commands = {
    staff = 'staff',
    staffMode = 'staffmode',
    noclip = 'noclip',
    spectate = 'spec',
    gotoPlayer = 'goto',
    bringPlayer = 'bring',
    freeze = 'freeze',
    unfreeze = 'unfreeze',
    warn = 'warn',
    kick = 'kick',
    jail = 'jail',
    unjail = 'unjail',
    mute = 'mute',
    unmute = 'unmute',
    notes = 'notes',
  },

  permissions = {
    -- fallback ACE si no hay gtnx_power:
    aceBase = 'gtnx.staff',
    aceBypass = 'gtnx.staff.bypass', -- no rate limit / etc
  },

  safety = {
    -- evita “romper” gameplay por accidente
    allowRevive = false,
    allowHeal = true,
    allowSlap = true,
  },

  spectate = {
    maxDistance = 800.0,
    tickMs = 250,
  },

  jail = {
    enable = true,
    bucketBase = 9900, -- bucket = base + src
    coords = { x=1690.8, y=2570.4, z=45.6, h=180.0 }, -- prisión simple (ajustá)
  },

  rateLimits = {
    staffActions = { rate=8, burst=14 },
  },

  notes = {
    maxLen = 220,
    maxPerTarget = 120,
  }
}
