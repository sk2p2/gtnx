GTNX_POWER = GTNX_POWER or {}

-- Roles default. Se “seed”ean en DB si no hay roles cargados.
-- Herencia: un role “inherita” caps de otros roles.
GTNX_POWER.DEFAULT_ROLES = {
  owner = {
    level = 100,
    inherits = { 'admin' },
    caps = {
      'gtnx.owner',
      'gtnx.staff',
      'gtnx.staff.spectate',
      'gtnx.staff.noclip',
      'gtnx.staff.punish',
      'gtnx.staff.audit',
      'gtnx.staff.viewip',
      'gtnx.economy.admin',
      'gtnx.tax.admin',
      'gtnx.properties.admin',
      'gtnx.vehicles.admin',
    }
  },

  admin = {
    level = 80,
    inherits = { 'mod' },
    caps = {
      'gtnx.staff',
      'gtnx.staff.spectate',
      'gtnx.staff.noclip',
      'gtnx.staff.punish',
      'gtnx.staff.audit',
      'gtnx.economy.admin',
      'gtnx.tax.admin',
    }
  },

  mod = {
    level = 60,
    inherits = { 'helper' },
    caps = {
      'gtnx.staff',
      'gtnx.staff.spectate',
      'gtnx.staff.punish',
    }
  },

  helper = {
    level = 50,
    inherits = {},
    caps = {
      'gtnx.staff',
    }
  },

  vip = {
    level = 10,
    inherits = {},
    caps = {
      -- vip caps van acá después (ej: cola prioridad, etc)
    }
  },

  user = {
    level = 0,
    inherits = {},
    caps = {}
  }
}
