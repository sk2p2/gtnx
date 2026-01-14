GTNX_PROPERTIES_SRV = GTNX_PROPERTIES_SRV or {}
local DB = GTNX_PROPERTIES_SRV.DB
local Access = GTNX_PROPERTIES_SRV.Access

GTNX_PROPERTIES_SRV.Storage = GTNX_PROPERTIES_SRV.Storage or {}
local S = GTNX_PROPERTIES_SRV.Storage

local function ownerId(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

local function clampJsonSize(str)
  str = tostring(str or '{}')
  if #str > (GTNX_PROPERTIES.cfg.storage.maxJsonBytes or 60000) then
    return nil
  end
  return str
end

function S.Get(propertyId, src)
  local oid = ownerId(src)
  local ok = Access.HasAccess(propertyId, oid)
  if not ok then return false, nil, 'no_access' end

  local row = DB.Query('SELECT items_json, updated_at FROM gtnx_property_storage WHERE property_id=? LIMIT 1', { propertyId })[1]
  if not row then return true, { items = {}, updated_at = 0 } end
  local items = DB.jsonDecode(row.items_json) or {}
  return true, { items = items, updated_at = tonumber(row.updated_at) or 0 }
end

function S.Set(propertyId, src, items)
  local oid = ownerId(src)
  local ok = Access.HasAccess(propertyId, oid)
  if not ok then return false, 'no_access' end

  local j = DB.jsonEncode(items or {})
  j = clampJsonSize(j)
  if not j then return false, 'too_large' end

  DB.Execute([[
    INSERT INTO gtnx_property_storage (property_id, items_json, updated_at)
    VALUES (?, ?, UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE items_json=VALUES(items_json), updated_at=UNIX_TIMESTAMP()
  ]], { propertyId, j })

  return true
end
