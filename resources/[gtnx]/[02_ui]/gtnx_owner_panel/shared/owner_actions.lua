GTNX_OWNER = GTNX_OWNER or {}
GTNX_OWNER.actions = {
  -- Server
  ENSURE_RESOURCE  = 'server.ensure',
  STOP_RESOURCE    = 'server.stop',
  RESTART_RESOURCE = 'server.restart',
  REFRESH          = 'server.refresh',
  RESTART_SERVER   = 'server.restart_all',

  -- Economy
  SET_ECON         = 'economy.set',

  -- Powers / Staff
  SET_ROLE         = 'power.setRole',
  GRANT_CAP        = 'power.grant',
  REVOKE_CAP       = 'power.revoke',
}
