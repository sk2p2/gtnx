GTNX_STAFF = GTNX_STAFF or {}

-- Permisos finos (acciones)
GTNX_STAFF.PERM = {
  staff_mode     = { min='support' },
  noclip         = { min='mod' },
  spectate       = { min='mod' },
  goto           = { min='mod' },
  bring          = { min='admin' },
  freeze         = { min='mod' },
  warn           = { min='helper' },
  kick           = { min='admin' },
  jail           = { min='admin' },
  mute           = { min='helper' },
  notes_read     = { min='helper' },
  notes_write    = { min='helper' },
  set_rank       = { min='dg' }, -- subir/bajar rangos (alto)
}

-- helper
function GTNX_STAFF.MinRankKey(permKey)
  local p = GTNX_STAFF.PERM[permKey]
  return p and p.min or 'owner'
end
