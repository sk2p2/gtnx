GTNX_APTS_SRV = GTNX_APTS_SRV or {}
local DB = GTNX_APTS_SRV.DB

GTNX_APTS_SRV.Access = GTNX_APTS_SRV.Access or {}
local Access = GTNX_APTS_SRV.Access

local function getOwnerIdFromSrc(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  local ids = GetPlayerIdentifiers(src)
  return ids[1]
end

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

function Access.IsOwner(ownerId, unitId)
  local v = DB.Scalar('SELECT 1 FROM gtnx_apts_ownership WHERE unit_id=? AND owner_id=? LIMIT 1', { unitId, ownerId })
  return v ~= nil
end

function Access.CanAccess(ownerId, unitId)
  -- owner
  if Access.IsOwner(ownerId, unitId) then return true end
  -- guest keys
  local v = DB.Scalar([[
    SELECT 1 FROM gtnx_apts_access
    WHERE unit_id=? AND granted_owner_id=? AND revoked_at IS NULL
    LIMIT 1
  ]], { unitId, ownerId })
  return v ~= nil
end

function Access.ListKeys(unitId)
  local rows = DB.Query([[
    SELECT granted_owner_id, role, created_at
    FROM gtnx_apts_access
    WHERE unit_id=? AND revoked_at IS NULL
    ORDER BY created_at DESC
  ]], { unitId })
  return rows or {}
end

function Access.Grant(ownerId, unitId, targetOwnerId, role)
  role = tostring(role or 'guest')
  if not Access.IsOwner(ownerId, unitId) then return false, 'not_owner' end
  if ownerId == targetOwnerId then return false, 'same_target' end

  DB.Execute([[
    INSERT INTO gtnx_apts_access (unit_id, owner_id, granted_owner_id, role, created_at)
    VALUES (?, ?, ?, ?, UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE role=VALUES(role), revoked_at=NULL
  ]], { unitId, ownerId, targetOwnerId, role })

  audit('apts.key.grant', { unit_id=unitId, owner_id=ownerId, target_owner_id=targetOwnerId, role=role })
  return true
end

function Access.Revoke(ownerId, unitId, targetOwnerId)
  if not Access.IsOwner(ownerId, unitId) then return false, 'not_owner' end
  DB.Execute([[
    UPDATE gtnx_apts_access
    SET revoked_at=UNIX_TIMESTAMP()
    WHERE unit_id=? AND owner_id=? AND granted_owner_id=? AND revoked_at IS NULL
  ]], { unitId, ownerId, targetOwnerId })

  audit('apts.key.revoke', { unit_id=unitId, owner_id=ownerId, target_owner_id=targetOwnerId })
  return true
end

-- Server event endpoints for UI
RegisterNetEvent('gtnx:apts:keysList', function(reqId, unitId)
  local src = source
  local ownerId = getOwnerIdFromSrc(src)
  unitId = tonumber(unitId)
  if not unitId then
    TriggerClientEvent('gtnx:apts:resp', src, reqId, false, nil, 'bad_unit')
    return
  end
  if not Access.IsOwner(ownerId, unitId) then
    TriggerClientEvent('gtnx:apts:resp', src, reqId, false, nil, 'not_owner')
    return
  end
  local keys = Access.ListKeys(unitId)
  TriggerClientEvent('gtnx:apts:resp', src, reqId, true, { keys=keys })
end)

RegisterNetEvent('gtnx:apts:keyGrant', function(reqId, unitId, targetOwnerId, role)
  local src = source
  local ownerId = getOwnerIdFromSrc(src)
  unitId = tonumber(unitId)
  targetOwnerId = tostring(targetOwnerId or '')
  if not unitId or targetOwnerId == '' then
    TriggerClientEvent('gtnx:apts:resp', src, reqId, false, nil, 'bad_args')
    return
  end
  local ok, err = Access.Grant(ownerId, unitId, targetOwnerId, role)
  TriggerClientEvent('gtnx:apts:resp', src, reqId, ok, ok and {} or nil, err)
end)

RegisterNetEvent('gtnx:apts:keyRevoke', function(reqId, unitId, targetOwnerId)
  local src = source
  local ownerId = getOwnerIdFromSrc(src)
  unitId = tonumber(unitId)
  targetOwnerId = tostring(targetOwnerId or '')
  if not unitId or targetOwnerId == '' then
    TriggerClientEvent('gtnx:apts:resp', src, reqId, false, nil, 'bad_args')
    return
  end
  local ok, err = Access.Revoke(ownerId, unitId, targetOwnerId)
  TriggerClientEvent('gtnx:apts:resp', src, reqId, ok, ok and {} or nil, err)
end)
