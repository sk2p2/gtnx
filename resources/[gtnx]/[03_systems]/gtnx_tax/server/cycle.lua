GTNX_TAX_SRV = GTNX_TAX_SRV or {}
local Engine = GTNX_TAX_SRV.Engine
local Delinquency = GTNX_TAX_SRV.Delinquency
local DB = GTNX_TAX_SRV.DB

local C = GTNX_TAX.cfg

local function shouldRunNow()
  local row = DB.Query("SELECT HOUR(NOW()) as h, MINUTE(NOW()) as m", {})[1]
  local h = tonumber(row and row.h) or tonumber(os.date('%H'))
  local m = tonumber(row and row.m) or tonumber(os.date('%M'))
  return h == (C.cycle.hour or 5) and m == (C.cycle.minute or 10)
end

local function alreadyRanToday()
  local key = Engine.BuildCycleKey()
  local row = DB.Query('SELECT ran_at FROM gtnx_tax_cycle_runs WHERE cycle_key=? LIMIT 1', { key })[1]
  return row ~= nil
end

local function markRan()
  local key = Engine.BuildCycleKey()
  DB.Execute([[
    INSERT INTO gtnx_tax_cycle_runs (cycle_key, ran_at) VALUES (?, UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE ran_at=VALUES(ran_at)
  ]], { key })
end

CreateThread(function()
  Wait(5000)
  while true do
    Wait(15000)
    if shouldRunNow() and not alreadyRanToday() then
      Engine.EmitInvoicesForAllOwners()
      Delinquency.ProcessOverdue()
      markRan()
    end
  end
end)

-- comando manual (staff)
RegisterCommand('taxcycle', function(src)
  if src ~= 0 then
    local allowed = IsPlayerAceAllowed(src, C.security.staffAce) or (GetResourceState('gtnx_staff')=='started' and exports.gtnx_staff and exports.gtnx_staff:HasPerm(src,'staff_mode'))
    if not allowed then return end
  end
  Engine.EmitInvoicesForAllOwners()
  Delinquency.ProcessOverdue()
  markRan()
end, false)
