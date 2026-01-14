GTNX_VEH_SRV = GTNX_VEH_SRV or {}
local DB = GTNX_VEH_SRV.DB
local R = GTNX_VEH_SRV.Registry
local K = GTNX_VEH_SRV.Keys
local OwnerIdFromSrc = GTNX_VEH_SRV.OwnerIdFromSrc
local C = GTNX_VEH.cfg

GTNX_VEH_SRV.Garages = GTNX_VEH_SRV.Garages or {}
local G = GTNX_VEH_SRV.Garages

local function isDelinquent(ownerId)
  if GetResourceState('gtnx_tax')=='started' and exports.gtnx_tax then
    local ok, d = pcall(function() return exports.gtnx_tax:IsDelinquent(ownerId) end)
    if ok and d == true then return true end
  end
  return false
end

local function audit(ev, payload)
  if GetResourceState('gtnx_audit') ~= 'started' or not exports.gtnx_audit then return end
  pcall(function() exports.gtnx_audit:Write(ev, payload) end)
end

local function notify(src, msg, typ)
  TriggerClientEvent('gtnx:veh:notify', src, msg, typ or 'info')
end

local function regSecure(name, handler)
  if GetResourceState('gtnx_security')=='started' and exports.gtnx_security then
    exports.gtnx_security:RegisterSecureNetEvent(name, handler, {
      rateLimit = { rate=6, burst=10 },
      strikesOnLimit = 1
    })
  else
    RegisterNetEvent(name)
    AddEventHandler(name, function(...) handler(source, ...) end)
  end
end

-- Player pide su lista de garage
regSecure('gtnx:vehicles:garage:list', function(src, garageId, reqId)
  local oid = OwnerIdFromSrc(src)
  local rows = DB.Query([[
    SELECT plate, model, class, value, stored, garage_id, impounded, condition_pct, fuel_pct
    FROM gtnx_vehicles_registry
    WHERE owner_id=? AND garage_id=?
    ORDER BY updated_at DESC
    LIMIT 200
  ]], { oid, tostring(garageId) })
  TriggerClientEvent('gtnx:vehicles:garage:list:resp', src, reqId, true, rows)
end)

-- Spawn request: server valida, devuelve props/model/plate para que client spawnee
regSecure('gtnx:vehicles:spawn:request', function(src, plate, garageId, reqId)
  local oid = OwnerIdFromSrc(src)
  plate = tostring(plate)

  local v = DB.Query('SELECT owner_id, model, props_json, stored, garage_id, impounded FROM gtnx_vehicles_registry WHERE plate=? LIMIT 1', { plate })[1]
  if not v then
    TriggerClientEvent('gtnx:vehicles:spawn:resp', src, reqId, false, 'not_found'); return
  end
  if v.owner_id ~= oid then
    TriggerClientEvent('gtnx:vehicles:spawn:resp', src, reqId, false, 'no_owner'); return
  end
  if tonumber(v.impounded or 0) == 1 then
    TriggerClientEvent('gtnx:vehicles:spawn:resp', src, reqId, false, 'impounded'); return
  end
  if tostring(v.garage_id) ~= tostring(garageId) then
    TriggerClientEvent('gtnx:vehicles:spawn:resp', src, reqId, false, 'wrong_garage'); return
  end
  if tonumber(v.stored or 0) ~= 1 then
    TriggerClientEvent('gtnx:vehicles:spawn:resp', src, reqId, false, 'not_stored'); return
  end

  if C.delinquency.blockSpawnIfDelinquent and isDelinquent(oid) then
    TriggerClientEvent('gtnx:vehicles:spawn:resp', src, reqId, false, 'delinquent_block'); return
  end

  local props = {}
  local ok, decoded = pcall(function() return json.decode(v.props_json or '{}') end)
  if ok and type(decoded)=='table' then props = decoded end

  -- marcar como "en calle"
  R.SetStored(plate, false, garageId)
  audit('vehicles.spawn', { owner_id=oid, plate=plate, garage=garageId })

  TriggerClientEvent('gtnx:vehicles:spawn:resp', src, reqId, true, {
    model = v.model,
    plate = plate,
    props = props,
  })
end)

-- Store: client manda plate + props actual, server valida key/owner y guarda
regSecure('gtnx:vehicles:store', function(src, plate, garageId, props, conditionPct, fuelPct)
  local oid = OwnerIdFromSrc(src)
  plate = tostring(plate)

  local v = DB.Query('SELECT owner_id FROM gtnx_vehicles_registry WHERE plate=? LIMIT 1', { plate })[1]
  if not v then notify(src, 'Vehículo no registrado.', 'error') return end
  if v.owner_id ~= oid then notify(src, 'No sos dueño.', 'error') return end

  R.SetProps(plate, props or {})
  R.SetCondition(plate, conditionPct or 100, fuelPct or 100)
  R.SetStored(plate, true, garageId)

  audit('vehicles.store', { owner_id=oid, plate=plate, garage=garageId })
  notify(src, 'Vehículo guardado.', 'success')
end)

-- Impound release (player) – lo ideal: UI en impound yard
regSecure('gtnx:vehicles:impound:release', function(src, plate, reqId)
  local oid = OwnerIdFromSrc(src)
  local I = GTNX_VEH_SRV.Impound
  local ok, feeOrErr = I.Release(oid, plate)
  if ok then
    TriggerClientEvent('gtnx:vehicles:impound:release:resp', src, reqId, true, feeOrErr)
  else
    TriggerClientEvent('gtnx:vehicles:impound:release:resp', src, reqId, false, feeOrErr)
  end
end)
