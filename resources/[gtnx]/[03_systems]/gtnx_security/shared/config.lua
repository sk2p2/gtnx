GTNX_SECURITY = GTNX_SECURITY or {}

GTNX_SECURITY.cfg = {
  debug = (GetConvar('gtnx:securityDebug','0') == '1'),

  -- Si no hay gtnx_power, esto permite usar ACE
  permissions = {
    aceBypass = 'gtnx.security.bypass',     -- allow bypass of rate limits (admins)
    aceStaff  = 'gtnx.staff',              -- opcional si querés usarlo en otros sistemas
  },

  audit = {
    enable = true,          -- si existe gtnx_audit se usa
    redactKeys = { 'password', 'token', 'secret' }, -- simple redactor
  },

  metrics = {
    enable = true,          -- si existe gtnx_metrics se usa
    prefix = 'security.',
  },

  -- STRIKES: puntos por comportamiento raro; al pasar umbral aplica acción
  strikes = {
    enable = true,
    warnAt  = 4,            -- notifica (server log)
    kickAt  = 8,            -- kick
    banAt   = 999,          -- default: desactivado
    decay = {               -- se van “curando”
      everySec = 30,
      amount = 1,
    }
  },

  antiSpam = {
    enable = true,

    -- Rate limit por defecto para eventos “sin opts”
    default = { rate = 8, burst = 16 },   -- 8/s con burst 16

    -- Comandos/chat
    commands = { rate = 4, burst = 8 },
    chat     = { rate = 3, burst = 6 },

    -- Payload hard caps (bytes de json.encode)
    payloadMaxBytes = 20_000,

    -- Si un jugador dispara demasiados eventos desconocidos
    unknownEvents = {
      enable = true,
      rate = 3, burst = 6,
      strikes = 2,
    },
  },

  eventGuard = {
    enable = true,

    -- allowlist/denylist (aplica solo si enableAllowlist)
    enableAllowlist = false,
    allow = {
      -- 'gtnx:properties:enter',
    },
    deny = {
      -- ejemplos típicos de abuse (poné los tuyos si querés)
      'esx:onPlayerDeath',
      'esx_ambulancejob:revive',
    },

    -- Si alguien intenta disparar un evento DENY
    denyAction = 'strike', -- 'ignore' | 'strike' | 'kick'
  },

  integrity = {
    enable = true,
    timeoutSec = 12,        -- si no responde al challenge en 12s, strike/kick según cfg
    strikesOnFail = 2,
    kickOnFail = false,     -- si querés “duro”, ponelo true
    recheck = {
      enable = true,
      everySec = 180,       -- cada 3 min re-check
      timeoutSec = 10,
      strikesOnFail = 1,
    }
  }
}
