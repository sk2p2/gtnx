GTNX_CHAT = GTNX_CHAT or {}

GTNX_CHAT.cfg = {
  debug = (GetConvar('gtnx:chatDebug', '0') == '1'),

  maxMessageLen = tonumber(GetConvar('gtnx:chatMaxLen', '160')) or 160,

  -- anti flood
  rate = {
    per10s = tonumber(GetConvar('gtnx:chatPer10s', '12')) or 12, -- msgs per 10s
    burst = tonumber(GetConvar('gtnx:chatBurst', '6')) or 6,
  },

  -- proximidad IC
  proximity = {
    normal = tonumber(GetConvar('gtnx:chatDistNormal', '18.0')) or 18.0,
    low    = tonumber(GetConvar('gtnx:chatDistLow', '6.0')) or 6.0,
    shout  = tonumber(GetConvar('gtnx:chatDistShout', '45.0')) or 45.0,
  },

  -- UI
  ui = {
    maxLines = tonumber(GetConvar('gtnx:chatUiMaxLines', '140')) or 140,
    fadeMs   = tonumber(GetConvar('gtnx:chatUiFadeMs', '9000')) or 9000,
    sound    = (GetConvar('gtnx:chatSound', '1') == '1'),
  },

  -- permisos
  perms = {
    staff = 'gtnx.staff',
  },

  -- audit opcional
  audit = {
    enabled = (GetConvar('gtnx:chatAudit', '1') == '1'),
    staffEvent = 'chat.staff_message',
  }
}
