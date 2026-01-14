GTNX_DATA = GTNX_DATA or {}

GTNX_DATA.phoneApps = {
  { id='contacts', label='Contactos', icon='contacts' },
  { id='messages', label='Mensajes', icon='messages' },
  { id='ads', label='Anuncios', icon='ads' },
  { id='bank', label='Banco', icon='bank' },
  { id='dispatch', label='Despacho', icon='dispatch', restrictedJob={ 'police', 'ambulance' } },
  { id='twitter', label='Red', icon='social' },
}

return GTNX_DATA.phoneApps
