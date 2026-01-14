GTNX_PERMISSIONS = {}

-- Si existe gtnx_power, lo usamos como source of truth.
local function hasPowerResource()
  return GetResourceState('gtnx_power') == 'started'
end

local function aceAllowed(src, ace)
  return IsPlayerAceAllowed(src, ace)
end

-- Capabilities (string)
function GTNX_PERMISSIONS.Has(src, cap)
  if not src or src <= 0 then return true end -- consola / server

  cap = tostring(cap)

  -- 1) gtnx_power (si está)
  if hasPowerResource() and exports.gtnx_power and exports.gtnx_power.Has then
    local ok, res = pcall(function()
      return exports.gtnx_power:Has(src, cap)
    end)
    if ok and res ~= nil then
      return res == true
    end
  end

  -- 2) fallback ACE
  return aceAllowed(src, cap)
end

function GTNX_PERMISSIONS.Require(src, cap)
  if GTNX_PERMISSIONS.Has(src, cap) then return true end
  return false, GTNX_LOCALE.not_allowed
end
