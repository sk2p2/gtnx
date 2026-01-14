GTNX_VEH_SRV = GTNX_VEH_SRV or {}
local DB = GTNX_VEH_SRV.DB
local R = GTNX_VEH_SRV.Registry
local C = GTNX_VEH.cfg

GTNX_VEH_SRV.Impound = GTNX_VEH_SRV.Impound or {}
local I = GTNX_VEH_SRV.Impound

function I.Fee(plate)
  local row = DB.Query('SELECT impound_at FROM gtnx_vehicles_registry WHERE plate=? LIMIT 1', { tostring(plate) })[1]
  if not row or not row.impound_at then return C.impound.feeBase end
  local days = math.max(0, math.floor((DB.NowUnix() - tonumber(row.impound_at)) / 86400))
  return (C.impound.feeBase or 2500) + (days * (C.impound.feePerDay or 900))
end

function I.Impound(plate, reason)
  R.SetImpound(plate, true)
  DB.Execute([[
    INSERT INTO gtnx_vehicles_impound (plate, reason, created_at)
    VALUES (?, ?, UNIX_TIMESTAMP())
  ]], { tostring(plate), tostring(reason or 'impounded') })
  return true
end

function I.Release(ownerId, plate)
  local fee = I.Fee(plate)

  if GetResourceState('gtnx_accounts')=='started' and exports.gtnx_accounts then
    local ok, paid = pcall(function()
      return exports.gtnx_accounts:DebitOwner(ownerId, fee, { reason='impound_release', plate=plate }, 'bank')
    end)
    if not (ok and paid ~= false) then return false, 'payment_failed' end
  end

  R.SetImpound(plate, false)
  return true, fee
end
