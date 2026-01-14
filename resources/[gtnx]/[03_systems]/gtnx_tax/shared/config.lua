GTNX_TAX = GTNX_TAX or {}

GTNX_TAX.cfg = {
  debug = (GetConvar('gtnx:taxDebug','0') == '1'),

  -- Frecuencia del ciclo
  cycle = {
    -- daily: se calcula 1 vez por día (recomendado)
    mode = 'daily', -- 'daily' | 'weekly'
    hour = 5,       -- hora server local (aprox) para correr el ciclo
    minute = 10,
  },

  -- Ventana de pago antes de mora
  payment = {
    dueDays = 7,           -- 7 días para pagar antes de mora
    graceDays = 1,         -- 1 día extra “tolerancia”
    minInvoice = 500,      -- no emitir facturas menores a esto
    autopay = {
      enable = false,      -- futuro: autopay desde cuenta bancaria
      requireConsent = true
    }
  },

  -- Penalidades por mora (se aplica por día)
  delinquency = {
    enable = true,
    dailyInterestRate = 0.004,   -- 0.4% diario
    dailyPenaltyFlat = 50,       -- penalización fija por día
    maxMultiplier = 2.5,         -- deuda máxima = factura * 2.5 (cap)
    actions = {
      -- flags para integraciones con otros sistemas
      markAsDelinquent = true,   -- estado en DB
      vehicleLock = true,        -- “vehículo con deuda” (hook)
      propertyLock = false,      -- “propiedad bloqueada” (hook)
    }
  },

  treasury = {
    accountName = 'treasury',     -- cuenta destino (gtnx_accounts)
    label = 'Tesorería GTNX',
  },

  -- Reglas base (si no existe gtnx_data o no devuelve reglas)
  rulesFallback = {
    vehicle = {
      -- impuesto base anual (se prorratea por ciclo)
      baseAnnual = 6000,
      -- % anual por valor del vehículo (si existe valoración)
      pctOfValueAnnual = 0.018,
      -- multiplicadores por categoría/clase
      classMultiplier = {
        super = 1.8,
        sports = 1.35,
        sedan = 1.0,
        suv = 1.1,
        motorcycle = 0.75,
        industrial = 1.25,
        emergency = 0.0, -- exento
      },
      -- mínimo por vehículo por año
      minAnnual = 2400,
    },
    property = {
      baseAnnual = 12000,
      pctOfValueAnnual = 0.012,
      typeMultiplier = {
        house = 1.25,
        apartment = 0.9,
        business = 1.4,
      },
      minAnnual = 6000,
    }
  },

  -- Exenciones por rol/código (se resuelve con gtnx_power si existe)
  exemptions = {
    roles = {
      -- ['police'] = { vehicle=true, property=false },
    },
    ownerId = {
      -- ['license:xxxx'] = { vehicle=true, property=true },
    }
  },

  notify = {
    useUiKitIfPresent = true,
    showDetailedBreakdown = true,
  },

  security = {
    -- si existe gtnx_security se usa en eventos
    staffAce = 'gtnx.tax.staff',
  }
}
