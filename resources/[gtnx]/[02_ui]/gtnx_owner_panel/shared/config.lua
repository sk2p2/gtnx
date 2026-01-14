GTNX_OWNER = GTNX_OWNER or {}

GTNX_OWNER.cfg = {
  debug = (GetConvar('gtnx:ownerDebug', '0') == '1'),
  openKey = 'F11',

  perms = {
    owner = 'gtnx.owner'
  },

  -- convars para economía (setr => replicado)
  economyConvars = {
    priceMultiplier = 'gtnx:econ:priceMultiplier', -- default 1.0
    payoutMultiplier = 'gtnx:econ:payoutMultiplier', -- default 1.0
    taxMultiplier = 'gtnx:econ:taxMultiplier', -- default 1.0
  }
}
