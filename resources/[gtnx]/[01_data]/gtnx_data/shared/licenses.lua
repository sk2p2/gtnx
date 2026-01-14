GTNX_DATA = GTNX_DATA or {}

GTNX_DATA.licenses = {
  driver = { label='Licencia de Conducir', price=120000, renew=60000, validDays=90 },
  weapon = { label='Permiso de Armas', price=380000, renew=200000, validDays=60 },
  fishing = { label='Permiso de Pesca', price=70000, renew=35000, validDays=120 },
}

return GTNX_DATA.licenses
