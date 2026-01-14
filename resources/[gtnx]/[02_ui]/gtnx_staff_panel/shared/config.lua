GTNX_STAFFP = GTNX_STAFFP or {}

GTNX_STAFFP.cfg = {
  debug = (GetConvar('gtnx:staffPanelDebug', '0') == '1'),

  openKey = 'F10',

  perms = {
    panel = 'gtnx.staff.panel',   -- abrir panel
    tools = 'gtnx.staff.tools',   -- usar acciones (kick/freeze/spectate/etc.)
  },

  spectate = {
    restoreOffset = vector3(0.0, 0.0, 0.8),
  }
}
