GTNX_DATA = GTNX_DATA or {}

GTNX_DATA.apartmentCatalog = {
  apt_low = { label='Depto Económico', rent=250000, buy=5500000, taxRate=0.006, storage=45 },
  apt_mid = { label='Depto Medio',     rent=420000, buy=9500000, taxRate=0.009, storage=70 },
  apt_hi  = { label='Depto Premium',   rent=780000, buy=18500000, taxRate=0.012, storage=110 },
}

GTNX_DATA.apartmentsConfig = {
  maxOwned = 1,
  rentLateFee = 0.08, -- recargo por atraso
}

return GTNX_DATA.apartmentCatalog
