GTNX_OWNER_SRV = GTNX_OWNER_SRV or {}

local function getRoles()
  -- Leemos roles default desde gtnx_power shared si existe
  local roles = {}
  if GTNX_POWER and GTNX_POWER.DEFAULT_ROLES then
    for k, v in pairs(GTNX_POWER.DEFAULT_ROLES) do
      roles[#roles+1] = {
        role_id = k,
        level = v.level or 0,
        inherits = v.inherits or {},
        caps = v.caps or {},
      }
    end
  end
  table.sort(roles, function(a,b) return (a.level or 0) > (b.level or 0) end)
  return roles
end

function GTNX_OWNER_SRV.GetPowerOverview()
  return {
    roles = getRoles(),
    capsHint = (GTNX_POWER and GTNX_POWER.CAPS) or {}
  }
end
