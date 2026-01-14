GTNX_APTS_SRV = GTNX_APTS_SRV or {}
local DB = GTNX_APTS_SRV.DB

GTNX_APTS_SRV.Stats = GTNX_APTS_SRV.Stats or {}
local Stats = GTNX_APTS_SRV.Stats

function Stats.Overview()
  local total = tonumber(DB.Scalar('SELECT COUNT(*) FROM gtnx_apts_units', {})) or 0
  local enabled = tonumber(DB.Scalar('SELECT COUNT(*) FROM gtnx_apts_units WHERE enabled=1', {})) or 0
  local taken = tonumber(DB.Scalar('SELECT COUNT(*) FROM gtnx_apts_ownership', {})) or 0
  local owned = tonumber(DB.Scalar('SELECT COUNT(*) FROM gtnx_apts_ownership WHERE status="owned"', {})) or 0
  local rented = tonumber(DB.Scalar('SELECT COUNT(*) FROM gtnx_apts_ownership WHERE status="rented"', {})) or 0
  local overdue = tonumber(DB.Scalar('SELECT COUNT(*) FROM gtnx_apts_ownership WHERE status="overdue"', {})) or 0
  return {
    total=total, enabled=enabled, taken=taken, owned=owned, rented=rented, overdue=overdue
  }
end
