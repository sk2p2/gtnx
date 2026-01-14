GTNX_PERMS = GTNX_PERMS or {}

-- Niveles genéricos
GTNX_PERMS.level = {
  USER  = 0,
  VIP   = 10,
  STAFF = 50,
  ADMIN = 80,
  OWNER = 100,
}

-- Permisos “string” (capabilities)
GTNX_PERMS.cap = {
  OWNER_PANEL = 'gtnx.owner',
  STAFF_PANEL = 'gtnx.staff',
  STAFF_SPECTATE = 'gtnx.staff.spectate',
  STAFF_NOCLIP   = 'gtnx.staff.noclip',
  STAFF_PUNISH   = 'gtnx.staff.punish',
  STAFF_VIEW_AUDIT = 'gtnx.staff.audit',
}
