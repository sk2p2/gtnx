GTNX_PHONE = GTNX_PHONE or {}

GTNX_PHONE.cfg = {
  debug = (GetConvar('gtnx:phoneDebug', '0') == '1'),

  commands = {
    phone = 'phone',
  },

  ui = {
    title = 'GTNX Phone',
  },

  numbers = {
    -- prefijo argentina estilo RP (no real)
    countryPrefix = '54',
    min = 1000000,
    max = 9999999,
  },

  rateLimit = {
    windowSec = 10,
    maxReq = 28,
  },

  sms = {
    maxLen = 240,
    maxPerThread = 200, -- solo para UI fetch, DB guarda todo
  },

  twatter = {
    maxLen = 200,
    feedLimit = 60,
  },

  ads = {
    maxLen = 220,
    listLimit = 60,
    ttlHours = 12, -- expiración
  },

  dispatch = {
    maxLen = 240,
    listLimit = 60,
  },

  preferUiKit = true,
}
