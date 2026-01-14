GTNX_SUPPORT = GTNX_SUPPORT or {}

GTNX_SUPPORT.cfg = {
  debug = (GetConvar('gtnx:supportDebug','0') == '1'),

  commands = {
    ticket = 'ticket',     -- /ticket "texto"
    report = 'report',     -- /report [id] "texto"
    mytickets = 'mytickets',
  },

  permissions = {
    -- fallback ACE si no hay gtnx_staff/gtnx_power:
    aceStaff = 'gtnx.support.staff',
  },

  rateLimits = {
    createTicket = { rate=1, burst=2 },  -- 1/min es mejor; acá 1/s para dev. Ajustamos luego
    createReport = { rate=1, burst=2 },
    staffOps     = { rate=6, burst=10 },
  },

  text = {
    minLen = 8,
    maxLen = 320,
  },

  tickets = {
    maxOpenPerPlayer = 3,
    autoCloseHours = 72, -- si queda “waiting” y nadie responde (se puede ajustar)
    priorities = { 'low','normal','high','urgent' },
    categories = { 'ooc','ic','bug','payment','whitelist','other' },
  },

  reports = {
    maxOpenPerPlayer = 4,
    categories = { 'rdm','vdm','metagaming','powergaming','cheats','bugabuse','harassment','other' },
  },

  notify = {
    useUiKitIfPresent = true,
  },

  hooks = {
    enable = true, -- emite eventos server para discord bot / pipelines
  }
}
