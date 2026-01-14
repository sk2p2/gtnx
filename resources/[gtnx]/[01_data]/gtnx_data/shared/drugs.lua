GTNX_DATA = GTNX_DATA or {}

-- Drogas: efectos temporales, riesgos, tolerancia (para economía realista)
GTNX_DATA.drugs = {
  weed = {
    label='Marihuana',
    durationSec=600,
    effects = {
      speed=0.05,      -- +5%
      armor=0.00,
      recoil=-0.05,    -- -5% recoil
      stress=-15,
    },
    risks = {
      overdoseChance=0.00,
      paranoiaChance=0.08,
    },
    addiction = {
      addChance=0.05,
      decayPerHour=1.0,
    }
  },

  coke = {
    label='Cocaína',
    durationSec=420,
    effects = {
      speed=0.12,
      armor=0.08,
      recoil=-0.08,
      stress=-25,
    },
    risks = {
      overdoseChance=0.06,
      paranoiaChance=0.12,
    },
    addiction = {
      addChance=0.12,
      decayPerHour=0.8,
    }
  },
}

return GTNX_DATA.drugs
