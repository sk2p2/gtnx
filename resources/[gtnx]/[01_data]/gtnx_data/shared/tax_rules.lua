GTNX_DATA = GTNX_DATA or {}

-- Motor de impuestos: reglas base (mensual por defecto)
GTNX_DATA.tax = {
  cycle = {
    intervalDays = 30,
    graceDays = 5,
  },

  treasury = {
    account = 'state', -- para gtnx_accounts después
  },

  vehicle = {
    -- usa vehicles.taxClass rate (mensual sobre valor)
    lateFeeRate = 0.06,
  },

  property = {
    lateFeeRate = 0.08,
  },

  income = {
    enabled = true,
    brackets = {
      { upTo=50000,   rate=0.00 },
      { upTo=200000,  rate=0.04 },
      { upTo=600000,  rate=0.07 },
      { upTo=1200000, rate=0.10 },
      { upTo=9999999, rate=0.13 },
    }
  }
}

return GTNX_DATA.tax
