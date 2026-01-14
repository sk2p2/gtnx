GTNX_TAX_SRV = GTNX_TAX_SRV or {}
local DB = GTNX_TAX_SRV.DB
local Invoices = GTNX_TAX_SRV.Invoices
local VehicleTax = GTNX_TAX_SRV.VehicleTax
local PropertyTax = GTNX_TAX_SRV.PropertyTax

GTNX_TAX_SRV.Engine = GTNX_TAX_SRV.Engine or {}
local E = GTNX_TAX_SRV.Engine

local C = GTNX_TAX.cfg

local function metric(name, v)
  if GetResourceState('gtnx_metrics') ~= 'started' or not exports.gtnx_metrics then return end
  pcall(function() exports.gtnx_metrics:Inc('tax.'..name, v or 1) end)
end

local function audit(ev, payload)
  if GetResourceState('gtnx_audit') ~= 'started' or not exports.gtnx_audit then return end
  pcall(function() exports.gtnx_audit:Write(ev, payload) end)
end

local function ownerIdFromSrc(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

local function isExempt(ownerId, kind)
  local ex = C.exemptions
  if ex.ownerId and ex.ownerId[ownerId] and ex.ownerId[ownerId][kind] == true then return true end

  -- por roles (si existe gtnx_power y devuelve role/job)
  if ex.roles and GetResourceState('gtnx_power') == 'started' and exports.gtnx_power then
    local ok, role = pcall(function() return exports.gtnx_power:GetRoleByOwnerId(ownerId) end)
    if ok and role and ex.roles[role] and ex.roles[role][kind] == true then return true end
  end

  return false
end

local function cycleProrationFactor()
  if C.cycle.mode == 'weekly' then
    return 1.0 / 52.0
  end
  return 1.0 / 365.0
end

local function dueAtFromNow()
  local now = DB.NowUnix()
  local due = now + ((C.payment.dueDays or 7) * 86400)
  return due
end

function E.BuildCycleKey()
  local ymd = DB.TodayYMD()
  if C.cycle.mode == 'weekly' then
    local row = DB.Query("SELECT YEARWEEK(NOW(), 1) as yw", {})[1]
    return ('week:%s'):format(row and row.yw or ymd)
  end
  return ('day:%s'):format(ymd)
end

function E.ComputeOwnerAnnual(ownerId)
  local vehicleAnnual, vbd = 0, { vehicles={}, totalAnnual=0 }
  local propAnnual, pbd = 0, { properties={}, totalAnnual=0 }

  if not isExempt(ownerId, 'vehicle') then
    vehicleAnnual, vbd = VehicleTax.ComputeAnnual(ownerId)
  end
  if not isExempt(ownerId, 'property') then
    propAnnual, pbd = PropertyTax.ComputeAnnual(ownerId)
  end

  return {
    owner_id = ownerId,
    vehicle = { annual = vehicleAnnual, breakdown = vbd },
    property = { annual = propAnnual, breakdown = pbd },
    totalAnnual = vehicleAnnual + propAnnual
  }
end

function E.EmitInvoicesForOwner(ownerId)
  local cycleKey = E.BuildCycleKey()

  -- evitar duplicados de ciclo (1 por dueño por ciclo por tipo)
  local existing = DB.Query([[
    SELECT kind, COUNT(*) as c
    FROM gtnx_tax_invoices
    WHERE owner_id=? AND cycle_key=? AND status IN ('open','overdue','paid')
    GROUP BY kind
  ]], { ownerId, cycleKey })

  local hasKind = {}
  for _, r in ipairs(existing or {}) do hasKind[r.kind] = tonumber(r.c) or 0 end

  local fact = cycleProrationFactor()
  local dueAt = dueAtFromNow()

  local annual = E.ComputeOwnerAnnual(ownerId)

  local created = 0

  -- VEHICLE
  if (annual.vehicle.annual or 0) > 0 and (hasKind['vehicle'] or 0) == 0 then
    local amt = math.floor((annual.vehicle.annual * fact) + 0.5)
    local ok = Invoices.Create(ownerId, 'vehicle', cycleKey, amt, annual.vehicle.breakdown, cycleKey, dueAt)
    if ok then created = created + 1 end
  end

  -- PROPERTY
  if (annual.property.annual or 0) > 0 and (hasKind['property'] or 0) == 0 then
    local amt = math.floor((annual.property.annual * fact) + 0.5)
    local ok = Invoices.Create(ownerId, 'property', cycleKey, amt, annual.property.breakdown, cycleKey, dueAt)
    if ok then created = created + 1 end
  end

  metric('cycle.owner_processed', 1)
  audit('tax.cycle.owner', { owner_id=ownerId, cycle=cycleKey, created=created })
  return true, created
end

function E.EmitInvoicesForAllOwners()
  -- ideal: tabla de owners del framework de characters. fallback: owners que tengan assets.
  local owners = {}

  -- desde vehículos
  local v = DB.Query('SELECT DISTINCT owner_id FROM gtnx_vehicles_registry LIMIT 200000', {})
  for _, r in ipairs(v or {}) do owners[r.owner_id] = true end

  -- desde propiedades
  local p = DB.Query('SELECT DISTINCT owner_id FROM gtnx_properties_ownership LIMIT 200000', {})
  for _, r in ipairs(p or {}) do owners[r.owner_id] = true end

  local n = 0
  for oid in pairs(owners) do
    E.EmitInvoicesForOwner(oid)
    n = n + 1
  end

  metric('cycle.run', 1)
  audit('tax.cycle.run', { owners=n, cycle=E.BuildCycleKey() })
  return true, n
end

-- API para UI: listar deuda
function E.GetOpenInvoices(ownerId)
  return Invoices.ListOpenByOwner(ownerId)
end

function E.OwnerIdFromSrc(src) return ownerIdFromSrc(src) end
