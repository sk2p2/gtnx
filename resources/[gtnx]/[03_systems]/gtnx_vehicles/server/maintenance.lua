GTNX_VEH_SRV = GTNX_VEH_SRV or {}
local DB = GTNX_VEH_SRV.DB
local C = GTNX_VEH.cfg

GTNX_VEH_SRV.Maint = GTNX_VEH_SRV.Maint or {}
local M = GTNX_VEH_SRV.Maint

function M.Get(plate)
  local row = DB.Query('SELECT condition_pct, fuel_pct FROM gtnx_vehicles_registry WHERE plate=? LIMIT 1', { tostring(plate) })[1]
  return row and tonumber(row.condition_pct) or 100, row and tonumber(row.fuel_pct) or 100
end

function M.RepairCost(plate)
  local cond = M.Get(plate)
  local missing = math.max(0, 100 - (tonumber(cond) or 100))
  local cost = (C.maintenance.repair.baseCost or 1500) + math.floor(missing * (C.maintenance.repair.costPerMissing or 55))
  return cost
end

function M.Repair(ownerId, plate)
  local cost = M.RepairCost(plate)
  -- Cobro ideal con gtnx_accounts
  if GetResourceState('gtnx_accounts')=='started' and exports.gtnx_accounts then
    local ok, paid = pcall(function()
      return exports.gtnx_accounts:DebitOwner(ownerId, cost, { reason='vehicle_repair', plate=plate }, 'bank')
    end)
    if not (ok and paid ~= false) then return false, 'payment_failed' end
  end

  DB.Execute([[
    UPDATE gtnx_vehicles_registry
    SET condition_pct=100, updated_at=UNIX_TIMESTAMP()
    WHERE plate=?
  ]], { tostring(plate) })
  return true, cost
end
