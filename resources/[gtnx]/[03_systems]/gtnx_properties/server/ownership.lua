GTNX_PROPERTIES_SRV = GTNX_PROPERTIES_SRV or {}
local DB = GTNX_PROPERTIES_SRV.DB
local Registry = GTNX_PROPERTIES_SRV.Registry

GTNX_PROPERTIES_SRV.Ownership = GTNX_PROPERTIES_SRV.Ownership or {}
local O = GTNX_PROPERTIES_SRV.Ownership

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

function O.GetOwner(propertyId)
  local row = DB.Query('SELECT owner_id, status, bought_at, rent_until FROM gtnx_property_ownership WHERE property_id=? LIMIT 1', { propertyId })[1]
  return row
end

function O.ListMine(owner)
  return DB.Query([[
    SELECT p.*, o.status, o.bought_at, o.rent_until
    FROM gtnx_property_ownership o
    JOIN gtnx_properties p ON p.id=o.property_id
    WHERE o.owner_id=? AND p.is_deleted=0
    ORDER BY p.id DESC
  ]], { owner })
end

function O.Buy(src, propertyId)
  propertyId = tonumber(propertyId)
  if not propertyId then return false, 'bad_id' end
  local prop = Registry.Get(propertyId)
  if not prop or tonumber(prop.is_deleted)==1 then return false, 'not_found' end

  local existing = O.GetOwner(propertyId)
  if existing and existing.owner_id then return false, 'already_owned' end

  local oid = ownerId(src)

  -- TODO: cobrar con gtnx_accounts
  DB.Execute([[
    INSERT INTO gtnx_property_ownership (property_id, owner_id, status, bought_at, rent_until)
    VALUES (?, ?, 'owned', UNIX_TIMESTAMP(), NULL)
  ]], { propertyId, oid })

  audit('properties.buy', { owner_id=oid, property_id=propertyId, price=tonumber(prop.price) or 0 })
  return true
end

function O.Rent(src, propertyId, days)
  propertyId = tonumber(propertyId)
  days = tonumber(days) or 7
  if not propertyId then return false, 'bad_id' end
  local prop = Registry.Get(propertyId)
  if not prop or tonumber(prop.is_deleted)==1 then return false, 'not_found' end

  local existing = O.GetOwner(propertyId)
  if existing and existing.owner_id then return false, 'already_owned' end

  local oid = ownerId(src)
  local untilTs = DB.NowUnix() + (days * 86400)

  -- TODO: cobrar con gtnx_accounts
  DB.Execute([[
    INSERT INTO gtnx_property_ownership (property_id, owner_id, status, bought_at, rent_until)
    VALUES (?, ?, 'rented', UNIX_TIMESTAMP(), ?)
  ]], { propertyId, oid, untilTs })

  audit('properties.rent', { owner_id=oid, property_id=propertyId, rent=tonumber(prop.rent) or 0, days=days })
  return true
end

function O.Sell(src, propertyId)
  propertyId = tonumber(propertyId)
  if not propertyId then return false, 'bad_id' end

  local oid = ownerId(src)
  local row = DB.Query('SELECT owner_id FROM gtnx_property_ownership WHERE property_id=? LIMIT 1', { propertyId })[1]
  if not row or row.owner_id ~= oid then return false, 'not_owner' end

  DB.Execute('DELETE FROM gtnx_property_ownership WHERE property_id=?', { propertyId })
  DB.Execute('DELETE FROM gtnx_property_access WHERE property_id=?', { propertyId })
  audit('properties.sell', { owner_id=oid, property_id=propertyId })
  return true
end
