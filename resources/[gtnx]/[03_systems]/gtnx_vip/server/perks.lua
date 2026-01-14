GTNX_VIP_SRV = GTNX_VIP_SRV or {}
local VIP = GTNX_VIP_SRV.VIP

GTNX_VIP_SRV.Perks = GTNX_VIP_SRV.Perks or {}
local P = GTNX_VIP_SRV.Perks

local function tier(src)
  local v = VIP.Get(src)
  return v and v.tier or 'none'
end

function P.GetTier(src) return tier(src) end

function P.GetPerks(src)
  local t = tier(src)
  return (GTNX_VIP.GetTierDef(t).perks) or {}
end

function P.GetPerk(src, key, default)
  local perks = P.GetPerks(src)
  if perks[key] == nil then return default end
  return perks[key]
end

-- ejemplo: bonus sueldo (si tu gtnx_jobs lo usa)
function P.JobBonusPct(src)
  return tonumber(P.GetPerk(src, 'jobBonusPct', 0)) or 0
end
