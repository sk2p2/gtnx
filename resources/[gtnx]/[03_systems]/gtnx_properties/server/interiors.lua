GTNX_PROPERTIES_SRV = GTNX_PROPERTIES_SRV or {}
local DB = GTNX_PROPERTIES_SRV.DB
local Registry = GTNX_PROPERTIES_SRV.Registry
local Access = GTNX_PROPERTIES_SRV.Access

GTNX_PROPERTIES_SRV.Interiors = GTNX_PROPERTIES_SRV.Interiors or {}
local I = GTNX_PROPERTIES_SRV.Interiors

local function ownerId(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

local function bucketFor(propertyId)
  if not GTNX_PROPERTIES.cfg.routingBuckets.enable then return 0 end
  return (GTNX_PROPERTIES.cfg.routingBuckets.base or 7500) + tonumber(propertyId)
end

function I.Enter(src, propertyId)
  propertyId = tonumber(propertyId)
  if not propertyId then return false, 'bad_id' end
  local prop = Registry.Get(propertyId)
  if not prop or tonumber(prop.is_deleted)==1 then return false, 'not_found' end

  local ok = Access.HasAccess(propertyId, ownerId(src))
  if not ok then return false, 'no_access' end

  local interior = tostring(prop.interior or '')
  local def = GTNX_PROPERTIES.cfg.interiors[interior]
  if not def then return false, 'bad_interior' end

  local b = bucketFor(propertyId)
  SetPlayerRoutingBucket(src, b)

  TriggerClientEvent('gtnx:properties:enter', src, {
    property_id = propertyId,
    bucket = b,
    interior = interior,
    entry = def.entry,
    exit = def.exit,
    stash = def.stash,
    wardrobe = def.wardrobe,
    label = prop.label,
    ptype = prop.ptype,
  })

  return true
end

function I.Exit(src, propertyId)
  propertyId = tonumber(propertyId)
  if not propertyId then return false, 'bad_id' end
  local prop = Registry.Get(propertyId)
  if not prop then return false, 'not_found' end

  SetPlayerRoutingBucket(src, 0)

  TriggerClientEvent('gtnx:properties:exit', src, {
    property_id = propertyId,
    entrance = { x=prop.entrance_x, y=prop.entrance_y, z=prop.entrance_z, h=prop.entrance_h },
  })

  return true
end
