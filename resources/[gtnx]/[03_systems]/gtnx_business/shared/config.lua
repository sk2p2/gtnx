GTNX_BIZ = GTNX_BIZ or {}

GTNX_BIZ.cfg = {
  debug = (GetConvar('gtnx:bizDebug', '0') == '1'),

  interactKey = 38, -- E

  economy = {
    playerWallet = 'bank',
    businessWalletPrefix = 'society:biz:', -- wallet real del negocio
  },

  perms = {
    manage = 'gtnx.business.manage',      -- crear/editar negocios (staff)
    forceBoss = 'gtnx.business.forceBoss' -- abrir boss sin rol (staff)
  },

  payroll = {
    enabled = true,
    periodMinutes = 60,   -- cada 60 min paga sueldos
    maxPaysPerCycle = 250 -- safety
  },

  storefront = {
    drawDist = 20.0,
    interactDist = 1.6,
  },

  taxes = {
    enabled = true,
    recordSales = true,
  }
}
