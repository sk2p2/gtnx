GTNX_TAX_SRV = GTNX_TAX_SRV or {}
local DB = GTNX_TAX_SRV.DB
GTNX_TAX_SRV.PropertyTax = GTNX_TAX_SRV.PropertyTax or {}
local P = GTNX_TAX_SRV.PropertyTax

local C = GTNX_TAX.cfg

local function getRules()
  if GetResourceState('gtnx_data') == 'started' and exports.gtnx_data then
    local ok, rules = pcall(function() return exports.gtnx_data:GetTaxRules() end)
    if ok and rules and rules.property then return rules.property end
  end
  return C.rulesFallback.property
end

function P.ListOwned(ownerId)
  if GetResourceState('gtnx_properties') == 'started' and exports.gtnx_properties then
    local ok, list = pcall(function() return exports.gtnx_properties:ListByOwner(ownerId) end)
    if ok and type(list) == 'table' then return list end
  end
  -- fallback DB
  return DB.Query([[
    SELECT property_id as id, type, value
    FROM gtnx_properties_ownership
    WHERE owner_id=?
  ]], { ownerId })
end

function P.ComputeAnnualForProperty(p)
  local rules = getRules()
  local value = tonumber(p.value) or 0
  local typ = tostring(p.type or 'house'):lower()

  local base = tonumber(rules.baseAnnual) or 0
  local pct = tonumber(rules.pctOfValueAnnual) or 0
  local mult = 1.0
  if rules.typeMultiplier and rules.typeMultiplier[typ] ~= nil then
    mult = tonumber(rules.typeMultiplier[typ]) or 1.0
  end

  local amt = (base + (value * pct)) * mult
  local minA = tonumber(rules.minAnnual) or 0
  if amt < minA then amt = minA end
  if mult == 0.0 then amt = 0 end

  return math.floor(amt), {
    base=base,
    value=value,
    pct=pct,
    type=typ,
    mult=mult,
    annual=math.floor(amt),
  }
end

function P.ComputeAnnual(ownerId)
  local props = P.ListOwned(ownerId)
  local total = 0
  local breakdown = { properties = {} }

  for _, pr in ipairs(props or {}) do
    local annual, b = P.ComputeAnnualForProperty(pr)
    total = total + annual
    breakdown.properties[#breakdown.properties+1] = {
      id = pr.id or pr.property_id,
      type = pr.type,
      value = pr.value,
      annual = annual,
      meta = b
    }
  end

  breakdown.totalAnnual = total
  breakdown.count = #(props or {})
  return total, breakdown
end
