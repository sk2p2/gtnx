GTNX_VIP = GTNX_VIP or {}

GTNX_VIP.cfg = {
  debug = (GetConvar('gtnx:vipDebug','0') == '1'),

  commands = {
    vip = 'vip',         -- abre menú
  },

  security = {
    staffAce = 'gtnx.vip.staff',
  },

  durations = {
    -- defaults (en días)
    silver = 30,
    gold = 30,
    diamond = 30,
  },

  limits = {
    maxGrantDays = 365,
  },

  ui = {
    useUiKitIfPresent = true,
  }
}
