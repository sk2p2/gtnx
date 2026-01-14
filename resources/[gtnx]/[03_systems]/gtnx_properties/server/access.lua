GTNX_PROPERTIES_SRV = GTNX_PROPERTIES_SRV or {}
local DB = GTNX_PROPERTIES_SRV.DB
local Ownership = GTNX_PROPERTIES_SRV.Ownership

GTNX_PROPERTIES_SRV.Access = GTNX_PROPERTIES_SRV.Access or {}
local A = GTNX_PROPERTIES_SRV.Access

local function ownerId(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

local function audit(ev, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if exports.gtnx_audit and exports.gtnx_audit.Write then
    pcall(function() exports.gtnx_audit:Write(ev, payload) end)
  end
end

function A.HasAccess(propertyId, oid)
  -- owner?
  local own = DB.Query('SELECT owner_id FROM gtnx_property_ownership WHERE property_id=? LIMIT 1', { propertyId })[1]
  if own and own.owner_id == oid then return true, 'owner' end

  -- key?
  local k = DB.Query('SELECT access_level FROM gtnx_property_access WHERE property_id=? AND target_owner_id=? LIMIT 1', { propertyId, oid })[1]
  if k then return true, 'key' end

  return false, nil
end

function A.List(propertyId)
  return DB.Query('SELECT target_owner_id, access_level, granted_by, created_at FROM gtnx_property_access WHERE property_id=? ORDER BY created_at DESC', { propertyId })
end

function A.Grant(src, propertyId, targetOwnerId, level)
  propertyId = tonumber(propertyId); if not propertyId then return false, 'bad_id' end
  targetOwnerId = tostring(targetOwnerId or '')
  if targetOwnerId == '' then return false, 'bad_target' end
  level = tostring(level or 'key') -- key/admin
  local oid = ownerId(src)

  local own = Ownership.GetOwner(propertyId)
  if not own or own.owner_id ~= oid then return false, 'not_owner' end

  DB.Execute([[
    INSERT INTO gtnx_property_access (property_id, target_owner_id, access_level, granted_by, created_at)
    VALUES (?, ?, ?, ?, UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE access_level=VALUES(access_level), granted_by=VALUES(granted_by)
  ]], { propertyId, targetOwnerId, level, oid })

  audit('properties.access.grant', { by=oid, property_id=propertyId, target=targetOwnerId, level=level })
  return true
end

function A.Revoke(src, propertyId, targetOwnerId)
  propertyId = tonumber(propertyId); if not propertyId then return false, 'bad_id' end
  targetOwnerId = tostring(targetOwnerId or '')
  if targetOwnerId == '' then return false, 'bad_target' end
  local oid = ownerId(src)

  local own = Ownership.GetOwner(propertyId)
  if not own or own.owner_id ~= oid then return false, 'not_owner' end

  DB.Execute('DELETE FROM gtnx_property_access WHERE property_id=? AND target_owner_id=?', { propertyId, targetOwnerId })
  audit('properties.access.revoke', { by=oid, property_id=propertyId, target=targetOwnerId })
  return true
end
