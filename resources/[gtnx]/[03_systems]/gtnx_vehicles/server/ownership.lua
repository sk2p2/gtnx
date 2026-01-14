GTNX_VEH_SRV = GTNX_VEH_SRV or {}
local DB = GTNX_VEH_SRV.DB
local OwnerIdFromSrc = GTNX_VEH_SRV.OwnerIdFromSrc

GTNX_VEH_SRV.Ownership = GTNX_VEH_SRV.Ownership or {}
local O = GTNX_VEH_SRV.Ownership

local function audit(ev, payload)
  if GetResourceState('gtnx_audit') ~= 'started' or not exports.gtnx_audit then return end
  pcall(function() exports.gtnx_audit:Write(ev, payload) end)
end

local function isDelinquent(ownerId)
  if GetResourceState('gtnx_tax')=='started' and exports.gtnx_tax then
    local ok, d = pcall(function() return exports.gtnx_tax:IsDelinquent(ownerId) end)
    if ok and d == true then return true end
  end
  return false
end

function O.Transfer(actorSrc, plate, newOwnerId)
  plate = tostring(plate)
  newOwnerId = tostring(newOwnerId or '')
  if newOwnerId == '' then return false, 'bad_target' end

  local actorOid = OwnerIdFromSrc(actorSrc)

  local row = DB.Query('SELECT owner_id, impounded FROM gtnx_vehicles_registry WHERE plate=? LIMIT 1', { plate })[1]
  if not row then return false, 'not_found' end
  if row.owner_id ~= actorOid then return false, 'no_access' end
  if tonumber(row.impounded or 0) == 1 then return false, 'impounded' end

  if GTNX_VEH.cfg.delinquency.blockTransferIfDelinquent and isDelinquent(actorOid) then
    return false, 'delinquent_block'
  end

  DB.Execute([[
    UPDATE gtnx_vehicles_registry
    SET owner_id=?, stored=1, updated_at=UNIX_TIMESTAMP()
    WHERE plate=?
  ]], { newOwnerId, plate })

  -- reset keys: dueño nuevo + borrar llaves viejas
  DB.Execute('DELETE FROM gtnx_vehicles_keys WHERE plate=?', { plate })
  DB.Execute([[
    INSERT INTO gtnx_vehicles_keys (plate, owner_id, granted_by_owner_id, created_at)
    VALUES (?, ?, ?, UNIX_TIMESTAMP())
  ]], { plate, newOwnerId, newOwnerId })

  audit('vehicles.transfer', { plate=plate, from=actorOid, to=newOwnerId })
  return true
end
