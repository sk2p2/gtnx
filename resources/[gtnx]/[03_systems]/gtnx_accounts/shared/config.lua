GTNX_ACCOUNTS = GTNX_ACCOUNTS or {}

GTNX_ACCOUNTS.cfg = {
  debug = (GetConvar('gtnx:accountsDebug', '0') == '1'),

  -- defaults
  starting = {
    cash = 2500,
    bank = 5000,
  },

  limits = {
    maxAbsAmount = 50_000_000, -- hard safety clamp
    minTransfer = 1,
  },

  wallets = {
    cash = { label = 'Efectivo', allowNegative = false },
    bank = { label = 'Banco', allowNegative = false },
  },

  invoice = {
    dueHoursDefault = 72, -- 3 días
    overdueGraceHours = 6,
  },

  audit = {
    enabled = true, -- si gtnx_audit está, escribe eventos
  },

  -- rate limit simple (por src)
  rate = {
    per10s = 10, -- operaciones sensibles por 10s
  }
}
