GTNX_DATA = GTNX_DATA or {}

-- Catálogo base (precios realistas, impuestos por categoría)
GTNX_DATA.vehicles = {
  -- economy/compact
  blista = { label='Blista', class='compact', price=650000, taxClass='C', trunk=120 },
  panto  = { label='Panto', class='compact', price=520000, taxClass='C', trunk=90  },

  -- sedans
  tailgater = { label='Tailgater', class='sedan', price=1200000, taxClass='B', trunk=180 },

  -- sports
  ninef = { label='9F', class='sports', price=3800000, taxClass='A', trunk=120 },

  -- motos
  bati = { label='Bati 801', class='motorcycle', price=1450000, taxClass='B', trunk=20 },
}

GTNX_DATA.vehicleTaxClass = {
  S = { label='Superlujo', rate=0.020 }, -- 2% mensual
  A = { label='Alta',     rate=0.014 },
  B = { label='Media',    rate=0.010 },
  C = { label='Baja',     rate=0.006 },
  D = { label='Trabajo',  rate=0.003 },
}

return GTNX_DATA.vehicles
