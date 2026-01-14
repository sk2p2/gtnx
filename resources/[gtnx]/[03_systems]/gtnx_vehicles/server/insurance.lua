GTNX_VEH_SRV = GTNX_VEH_SRV or {}
local DB = GTNX_VEH_SRV.DB
local C = GTNX_VEH.cfg

GTNX_VEH_SRV.Insurance = GTNX_VEH_SRV.Insurance or {}
local Ins = GTNX_VEH_SRV.Insurance

function Ins.GetTier(plate)
  local row = DB.Query('SELECT tier, last_claim_at FROM gtnx_vehicles_insurance WHERE plate=? LIMIT 1', { tostring(plate) })[1]
  if not row then return C.insurance.defaultTier, nil end
  return tostring(row.tier or C.insurance.defaultTier), tonumber(row.last_claim_at)
end

function Ins.SetTier(plate, tier)
  tier = tostring(tier or C.insurance.defaultTier)
  if not (C.insurance.tiers and C.insurance.tiers[tier]) then return false, 'bad_tier' end

  DB.Execute([[
    INSERT INTO gtnx_vehicles_insurance (plate, tier, created_at)
    VALUES (?, ?, UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE tier=VALUES(tier)
  ]], { tostring(plate), tier })

  return true
end

function Ins.CanClaim(plate)
  local tier, lastClaim = Ins.GetTier(plate)
  local def = C.insurance.tiers[tier]
  if not def then return false, 'no_tier' end
  if not lastClaim then return true end
  local cd = (def.cooldownHours or 24) * 3600
  return (GTNX_VEH_SRV.DB.NowUnix() - lastClaim) >= cd
end

function Ins.MarkClaim(plate)
  DB.Execute([[
    INSERT INTO gtnx_vehicles_insurance (plate, tier, last_claim_at, created_at)
    VALUES (?, ?, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE last_claim_at=VALUES(last_claim_at)
  ]], { tostring(plate), C.insurance.defaultTier })
end
