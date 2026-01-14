GTNX_TAX_SRV = GTNX_TAX_SRV or {}
local DB = GTNX_TAX_SRV.DB
GTNX_TAX_SRV.VehicleTax = GTNX_TAX_SRV.VehicleTax or {}
local V = GTNX_TAX_SRV.VehicleTax

local C = GTNX_TAX.cfg

local function getRules()
  if GetResourceState('gtnx_data') == 'started' and exports.gtnx_data then
    local ok, rules = pcall(function() return exports.gtnx_data:GetTaxRules() end)
    if ok and rules and rules.vehicle then return rules.vehicle end
  end
  return C.rulesFallback.vehicle
end

-- Espera que gtnx_vehicles tenga una tabla con owner_id, plate, class, value (opcional)
function V.ListOwned(ownerId)
  if GetResourceState('gtnx_vehicles') == 'started' and exports.gtnx_vehicles then
    local ok, list = pcall(function() return exports.gtnx_vehicles:ListByOwner(ownerId) end)
    if ok and type(list) == 'table' then return list end
  end
  -- fallback DB (si aún no existe export)
  return DB.Query([[
    SELECT plate, class, value
    FROM gtnx_vehicles_registry
    WHERE owner_id=?
  ]], { ownerId })
end

function V.ComputeAnnualForVehicle(v)
  local rules = getRules()
  local value = tonumber(v.value) or 0
  local class = tostring(v.class or 'sedan'):lower()

  local base = tonumber(rules.baseAnnual) or 0
  local pct = tonumber(rules.pctOfValueAnnual) or 0
  local mult = 1.0
  if rules.classMultiplier and rules.classMultiplier[class] ~= nil then
    mult = tonumber(rules.classMultiplier[class]) or 1.0
  end

  local amt = (base + (value * pct)) * mult
  local minA = tonumber(rules.minAnnual) or 0
  if amt < minA then amt = minA end
  if mult == 0.0 then amt = 0 end

  return math.floor(amt), {
    base=base,
    value=value,
    pct=pct,
    class=class,
    mult=mult,
    annual=math.floor(amt),
  }
end

function V.ComputeAnnual(ownerId)
  local vehicles = V.ListOwned(ownerId)
  local total = 0
  local breakdown = { vehicles = {} }

  for _, veh in ipairs(vehicles or {}) do
    local annual, b = V.ComputeAnnualForVehicle(veh)
    total = total + annual
    breakdown.vehicles[#breakdown.vehicles+1] = {
      plate = veh.plate,
      class = veh.class,
      value = veh.value,
      annual = annual,
      meta = b
    }
  end

  breakdown.totalAnnual = total
  breakdown.count = #(vehicles or {})
  return total, breakdown
end
