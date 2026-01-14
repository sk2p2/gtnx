GTNX_DATA = GTNX_DATA or {}

-- Casas (plantillas / categorías). Las casas reales se crean por staff y se guardan en DB.
GTNX_DATA.propertyTypes = {
  house_small = { label='Casa Pequeña', basePrice=6500000, taxRate=0.008, storage=60 },
  house_mid   = { label='Casa Media',   basePrice=12500000, taxRate=0.011, storage=90 },
  house_big   = { label='Casa Grande',  basePrice=24000000, taxRate=0.014, storage=140 },
  mansion     = { label='Mansión',      basePrice=65000000, taxRate=0.018, storage=220 },
}

-- Reglas generales
GTNX_DATA.propertiesConfig = {
  maxOwned = 2,            -- por personaje
  sellLoss = 0.12,         -- 12% al vender (sink)
  keyLimit = 6,            -- llaves compartidas
}

return GTNX_DATA.propertyTypes
