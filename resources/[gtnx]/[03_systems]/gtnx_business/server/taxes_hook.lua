GTNX_BIZ_SRV = GTNX_BIZ_SRV or {}
local DB = GTNX_BIZ_SRV.DB

GTNX_BIZ_SRV.Taxes = GTNX_BIZ_SRV.Taxes or {}
local Taxes = GTNX_BIZ_SRV.Taxes

-- Returns taxable base for a business within last N hours
function Taxes.GetSalesSum(bizId, hours)
  if not GTNX_BIZ.cfg.taxes.enabled then return 0 end
  bizId = tonumber(bizId)
  if not bizId then return 0 end
  hours = tonumber(hours) or 24
  if hours < 1 then hours = 1 end
  if hours > 24*30 then hours = 24*30 end

  local since = DB.NowUnix() - (hours * 3600)
  local v = DB.Scalar('SELECT COALESCE(SUM(amount),0) FROM gtnx_biz_sales WHERE biz_id=? AND created_at >= ?', { bizId, since })
  return tonumber(v) or 0
end
