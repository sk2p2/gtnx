GTNX_DATA = GTNX_DATA or {}

GTNX_DATA.fines = {
  traffic = {
    speeding_minor = { label='Exceso de velocidad (menor)', amount=25000 },
    speeding_major = { label='Exceso de velocidad (grave)', amount=90000 },
    reckless = { label='Conducción temeraria', amount=150000 },
  },

  crimes = {
    assault = { label='Agresión', amount=180000 },
    robbery = { label='Robo', amount=300000 },
    weapon_illegal = { label='Portación ilegal de arma', amount=220000 },
  }
}

return GTNX_DATA.fines
