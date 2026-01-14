GTNX_PROPERTIES_SRV = GTNX_PROPERTIES_SRV or {}
local DB = GTNX_PROPERTIES_SRV.DB
local Stats = GTNX_PROPERTIES_SRV.Stats

GTNX_PROPERTIES_SRV.Registry = GTNX_PROPERTIES_SRV.Registry or {}
local R = GTNX_PROPERTIES_SRV.Registry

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

local function cleanStr(s, max)
  s = tostring(s or ''):gsub('[\r\n\t]', ' ')
  s = s:gsub('%s+', ' '):sub(1, max or 64)
  return s
end

local function clampNum(n, min, max)
  n = tonumber(n) or 0
  if min and n < min then n = min end
  if max and n > max then n = max end
  return n
end

local function hasInterior(key)
  return GTNX_PROPERTIES.cfg.interiors[key] ~= nil
end

function R.ListAll(includeDeleted)
  if includeDeleted then
    return DB.Query('SELECT * FROM gtnx_properties ORDER BY id DESC', {})
  end
  return DB.Query('SELECT * FROM gtnx_properties WHERE is_deleted=0 ORDER BY id DESC', {})
end

function R.Get(id)
  id = tonumber(id)
  if not id then return nil end
  return DB.Query('SELECT * FROM gtnx_properties WHERE id=? LIMIT 1', { id })[1]
end

function R.Create(src, body)
  body = body or {}
  local createdBy = ownerId(src)

  local label = cleanStr(body.label, 48)
  local ptype = cleanStr(body.ptype, 16)
  local interior = cleanStr(body.interior, 32)

  if label == '' then return false, 'bad_label' end
  if GTNX_PROPERTIES.cfg.types[ptype] == nil then return false, 'bad_type' end
  if not hasInterior(interior) then return false, 'bad_interior' end

  local price = clampNum(body.price, 0, 1000000000)
  local rent = clampNum(body.rent, 0, 1000000000)

  local e = body.entrance or {}
  local ex, ey, ez, eh = tonumber(e.x), tonumber(e.y), tonumber(e.z), tonumber(e.h or 0.0)
  if not ex or not ey or not ez then return false, 'bad_entrance' end

  local meta = body.meta or {}
  meta.createdNote = cleanStr(meta.createdNote, 120)

  DB.Execute([[
    INSERT INTO gtnx_properties
      (label, ptype, interior, price, rent, entrance_x, entrance_y, entrance_z, entrance_h, metadata_json,
       created_by, created_at, updated_at, is_deleted)
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, UNIX_TIMESTAMP(), UNIX_TIMESTAMP(), 0)
  ]], {
    label, ptype, interior, price, rent, ex, ey, ez, eh, DB.jsonEncode(meta), createdBy
  })

  local newId = DB.Scalar('SELECT LAST_INSERT_ID()', {})
  Stats.Inc('properties_created')
  audit('properties.create', { by=createdBy, property_id=newId, label=label, ptype=ptype })
  return true, tonumber(newId)
end

function R.Update(src, id, fields)
  id = tonumber(id); if not id then return false, 'bad_id' end
  fields = fields or {}

  local prop = R.Get(id)
  if not prop then return false, 'not_found' end
  if tonumber(prop.is_deleted) == 1 then return false, 'deleted' end

  local label = fields.label ~= nil and cleanStr(fields.label, 48) or nil
  local ptype = fields.ptype ~= nil and cleanStr(fields.ptype, 16) or nil
  local interior = fields.interior ~= nil and cleanStr(fields.interior, 32) or nil
  if ptype and GTNX_PROPERTIES.cfg.types[ptype] == nil then return false, 'bad_type' end
  if interior and not hasInterior(interior) then return false, 'bad_interior' end

  local price = fields.price ~= nil and clampNum(fields.price, 0, 1000000000) or nil
  local rent = fields.rent ~= nil and clampNum(fields.rent, 0, 1000000000) or nil

  local ex,ey,ez,eh = nil,nil,nil,nil
  if fields.entrance ~= nil then
    local e = fields.entrance or {}
    ex, ey, ez, eh = tonumber(e.x), tonumber(e.y), tonumber(e.z), tonumber(e.h or 0.0)
    if not ex or not ey or not ez then return false, 'bad_entrance' end
  end

  local meta = nil
  if fields.meta ~= nil then
    local old = DB.jsonDecode(prop.metadata_json) or {}
    local m = fields.meta or {}
    for k,v in pairs(m) do old[k] = v end
    meta = DB.jsonEncode(old)
  end

  DB.Execute([[
    UPDATE gtnx_properties
    SET label=COALESCE(?, label),
        ptype=COALESCE(?, ptype),
        interior=COALESCE(?, interior),
        price=COALESCE(?, price),
        rent=COALESCE(?, rent),
        entrance_x=COALESCE(?, entrance_x),
        entrance_y=COALESCE(?, entrance_y),
        entrance_z=COALESCE(?, entrance_z),
        entrance_h=COALESCE(?, entrance_h),
        metadata_json=COALESCE(?, metadata_json),
        updated_at=UNIX_TIMESTAMP()
    WHERE id=?
  ]], { label, ptype, interior, price, rent, ex, ey, ez, eh, meta, id })

  audit('properties.update', { by=ownerId(src), property_id=id, fields=fields })
  return true
end

function R.Delete(src, id)
  id = tonumber(id); if not id then return false, 'bad_id' end
  local prop = R.Get(id)
  if not prop then return false, 'not_found' end
  if tonumber(prop.is_deleted) == 1 then return true end

  DB.Execute('UPDATE gtnx_properties SET is_deleted=1, updated_at=UNIX_TIMESTAMP() WHERE id=?', { id })
  Stats.Inc('properties_deleted')
  audit('properties.delete', { by=ownerId(src), property_id=id })
  return true
end
