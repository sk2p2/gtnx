GTNX_NEEDS = GTNX_NEEDS or {}

GTNX_NEEDS.cfg = {
  debug = (GetConvar('gtnx:needsDebug','0') == '1'),

  defaults = {
    hunger = 100.0,
    thirst = 100.0,
    stress = 0.0,
  },

  clamp = {
    min = 0.0,
    max = 100.0,
  },

  ticks = {
    -- server ticks (seconds)
    needsEverySec = 30,      -- baja hambre/sed
    stressEverySec = 20,     -- sube estrés “pasivo”
    saveEverySec = 90,       -- persistencia
    hudPushEverySec = 5,     -- push a HUD
  },

  drain = {
    hungerPerTick = 0.8,     -- por needsEverySec
    thirstPerTick = 1.2,     -- por needsEverySec
    stressPerTick = 0.2,     -- por stressEverySec (idle)
  },

  modifiers = {
    sprint = { hunger=0.15, thirst=0.30, stress=-0.05 },
    shooting = { stress=0.8 },
    damaged = { stress=0.6 },
    drivingFast = { stress=0.15 },
  },

  healthRules = {
    enable = true,
    -- Si hambre o sed 0 => daño cada X segundos
    damageTickSec = 10,
    damagePerTick = 4, -- hp
    -- “desmayo” suave cuando está crítico
    blackout = {
      enable = true,
      threshold = 5, -- si hunger<=5 o thirst<=5
      chancePerDamageTick = 0.12,
      durationMs = 4500,
    }
  },

  stressEffects = {
    enable = true,
    -- umbrales
    mild = 45,
    medium = 70,
    high = 85,
  },

  inventoryIntegration = {
    enable = true,
    -- Mapeo de items -> efectos
    consume = {
      water = { thirst=35, hunger=0, stress=-3 },
      sandwich = { hunger=28, thirst=0, stress=-2 },
      coffee = { thirst=10, hunger=0, stress=-6 },
      energy = { thirst=8, hunger=0, stress=-10 }, -- ojo: después lo balanceás con gtnx_economy
    }
  },

  preferHudResource = true, -- si gtnx_hud existe, le pusheamos directo
}
