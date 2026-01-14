GTNX_VEH_SRV = GTNX_VEH_SRV or {}
local DB = GTNX_VEH_SRV.DB
local OwnerIdFromSrc = GTNX_VEH_SRV.OwnerIdFromSrc

GTNX_VEH_SRV.Keys = GTNX_VEH_SRV.Keys or {}
local K = GTNX_VEH_SRV.Keys

local function isStaff(src)
  if GetResourceState('gtnx_staff')=='started' and exports.gtnx_staff then
    local ok, has = pcall(function() return exports.gtnx_staff:HasPerm(src,'staff_mode') end)
    if ok and has then return true end
  end
  return IsPlayerAceAllowed(src, GTNX_VEH.cfg.security.staffAce)
end

function K.HasKey(ownerId, plate)
  local row = DB.Query('SELECT 1 FROM gtnx_vehicles_keys WHERE plate=? AND owner_id=? LIMIT 1', { tostring(plate), tostring(ownerId) })[1]
  return row ~= nil
end

function K.Grant(actorSrc, plate, targetOwnerId)
  local actorOid = OwnerIdFromSrc(actorSrc)
  local v = DB.Query('SELECT owner_id FROM gtnx_vehicles_registry WHERE plate=? LIMIT 1', { tostring(plate) })[1]
  if not v then return false, 'not_found' end
  if v.owner_id ~= actorOid and not isStaff(actorSrc) then return false, 'no_access' end

  DB.Execute([[
    INSERT INTO gtnx_vehicles_keys (plate, owner_id, granted_by_owner_id, created_at)
    VALUES (?, ?, ?, UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE granted_by_owner_id=VALUES(granted_by_owner_id)
  ]], { tostring(plate), tostring(targetOwnerId), tostring(actorOid) })

  return true
end

function K.Revoke(actorSrc, plate, targetOwnerId)
  local actorOid = OwnerIdFromSrc(actorSrc)
  local v = DB.Query('SELECT owner_id FROM gtnx_vehicles_registry WHERE plate=? LIMIT 1', { tostring(plate) })[1]
  if not v then return false, 'not_found' end
  if v.owner_id ~= actorOid and not isStaff(actorSrc) then return false, 'no_access' end

  DB.Execute('DELETE FROM gtnx_vehicles_keys WHERE plate=? AND owner_id=?', { tostring(plate), tostring(targetOwnerId) })
  return true
end

function K.ListKeys(plate)
  return DB.Query('SELECT owner_id, granted_by_owner_id, created_at FROM gtnx_vehicles_keys WHERE plate=? ORDER BY created_at DESC', { tostring(plate) })
end
