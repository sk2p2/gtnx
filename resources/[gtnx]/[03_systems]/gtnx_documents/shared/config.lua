GTNX_DOCS = GTNX_DOCS or {}

GTNX_DOCS.cfg = {
  debug = (GetConvar('gtnx:docsDebug', '0') == '1'),

  command = {
    openMyDocs = 'docs',
    showId = 'showid',
    showLic = 'showlic',
  },

  show = {
    maxDistance = 3.0,
    tokenTtlSec = 12,          -- token expira rápido
    cooldownSec = 2,           -- anti-spam
  },

  rateLimit = {
    windowSec = 10,
    maxRequests = 12,
  },

  perms = {
    manageIdentity = 'gtnx.docs.identity.manage',  -- staff
    manageLicenses = 'gtnx.docs.licenses.manage',  -- staff/police
    manageRecords  = 'gtnx.docs.records.manage',   -- staff/police
    viewRecords    = 'gtnx.docs.records.view',     -- police/ems (si no, solo ve los propios)
  },

  licenseKinds = {
    driver = { label = 'Licencia de Conducir', defaultExpiresDays = 365, pointsMax = 20 },
    weapon = { label = 'Portación de Arma',    defaultExpiresDays = 180, pointsMax = 0  },
    fishing= { label = 'Pesca',               defaultExpiresDays = 365, pointsMax = 0  },
    hunting= { label = 'Caza',                defaultExpiresDays = 365, pointsMax = 0  },
    medical= { label = 'Certificado Médico',  defaultExpiresDays = 90,  pointsMax = 0  },
  },

  records = {
    maxPerOwner = 200,    -- safety
    maxTextLen = 2000,
  },
}
