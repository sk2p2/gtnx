GTNX_BIZ_SRV = GTNX_BIZ_SRV or {}
local DB = GTNX_BIZ_SRV.DB

GTNX_BIZ_SRV.Registry = GTNX_BIZ_SRV.Registry or {}
local Registry = GTNX_BIZ_SRV.Registry

local cache = { list = {}, ts = 0, ttl = 15000 } -- 15s
local locationsCache = { list = {}, ts = 0, ttl = 15000 }

local function dbg(msg)
  if GTNX_BIZ.cfg.debug then
    print(('[gtnx_business][registry] %s'):format(tostring(msg)))
  end
end

local function getOwnerIdFromSrc(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  local ids = GetPlayerIdentifiers(src)
  return ids[1]
end

local function hasCap(src, cap)
  if src <= 0 then return true end
  if GetResourceState('gtnx_power') == 'started' and exports.gtnx_power and exports.gtnx_power.Has then
    local ok, allowed = pcall(function() return exports.gtnx_power:Has(src, cap) end)
    if ok then return allowed == true end
  end
  return IsPlayerAceAllowed(src, cap)
end

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

local function bizWallet(bizId)
  return (GTNX_BIZ.cfg.economy.businessWalletPrefix or 'society:biz:') .. tostring(bizId)
end

function Registry.Invalidate()
  cache.ts = 0
  locationsCache.ts = 0
end

function Registry.ListBusinesses()
  local now = GetGameTimer()
  if (now - cache.ts) < cache.ttl and cache.list then
    return cache.list
  end

  local rows = DB.Query([[
    SELECT id, code, label, kind, enabled, meta_json, created_at, updated_at
    FROM gtnx_biz
    ORDER BY id ASC
  ]], {})

  local out = {}
  for _, r in ipairs(rows) do
    out[#out+1] = {
      id = tonumber(r.id),
      code = r.code,
      label = r.label,
      kind = r.kind,
      enabled = tonumber(r.enabled) == 1,
      meta = DB.jsonDecode(r.meta_json) or {},
      wallet = bizWallet(r.id),
      created_at = tonumber(r.created_at) or 0,
      updated_at = tonumber(r.updated_at) or 0,
    }
  end

  cache.list = out
  cache.ts = now
  return out
end

function Registry.ListLocations()
  local now = GetGameTimer()
  if (now - locationsCache.ts) < locationsCache.ttl and locationsCache.list then
    return locationsCache.list
  end

  local rows = DB.Query([[
    SELECT l.id, l.biz_id, l.label, l.x, l.y, l.z, l.h, l.radius, l.flags_json,
           b.code as biz_code, b.label as biz_label, b.kind as biz_kind, b.enabled as biz_enabled
    FROM gtnx_biz_locations l
    JOIN gtnx_biz b ON b.id = l.biz_id
    WHERE b.enabled = 1
    ORDER BY l.biz_id ASC, l.id ASC
  ]], {})

  local out = {}
  for _, r in ipairs(rows) do
    out[#out+1] = {
      id = tonumber(r.id),
      bizId = tonumber(r.biz_id),
      label = r.label,
      x = tonumber(r.x), y = tonumber(r.y), z = tonumber(r.z),
      h = tonumber(r.h) or 0.0,
      radius = tonumber(r.radius) or 1.6,
      flags = DB.jsonDecode(r.flags_json) or {},
      biz = {
        code = r.biz_code,
        label = r.biz_label,
        kind = r.biz_kind,
        enabled = tonumber(r.biz_enabled) == 1
      }
    }
  end

  locationsCache.list = out
  locationsCache.ts = now
  return out
end

function Registry.GetBusiness(bizId)
  bizId = tonumber(bizId)
  if not bizId then return nil end
  local rows = DB.Query('SELECT * FROM gtnx_biz WHERE id=? LIMIT 1', { bizId })
  if not rows or #rows == 0 then return nil end
  local r = rows[1]
  return {
    id = tonumber(r.id),
    code = r.code,
    label = r.label,
    kind = r.kind,
    enabled = tonumber(r.enabled) == 1,
    meta = DB.jsonDecode(r.meta_json) or {},
    wallet = bizWallet(r.id),
    created_at = tonumber(r.created_at) or 0,
    updated_at = tonumber(r.updated_at) or 0,
  }
end

-- Staff create business + optional location at staff position
function Registry.StaffCreate(src, code, label, kind, createLocation)
  if not hasCap(src, GTNX_BIZ.cfg.perms.manage) then
    return nil, 'no_perms'
  end

  code = tostring(code or ''):lower()
  label = tostring(label or 'Business')
  kind = tostring(kind or 'shop')

  if code == '' or #code > 24 or not code:match('^[%w_%-]+$') then
    return nil, 'bad_code'
  end

  local exists = DB.Scalar('SELECT 1 FROM gtnx_biz WHERE code=? LIMIT 1', { code })
  if exists ~= nil then return nil, 'code_taken' end

  DB.Execute([[
    INSERT INTO gtnx_biz (code, label, kind, enabled, meta_json, created_at, updated_at)
    VALUES (?, ?, ?, 1, ?, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
  ]], { code, label, kind, DB.jsonEncode({ created_by_src=src, created_by_name=GetPlayerName(src) }) })

  local bizId = tonumber(DB.Scalar('SELECT LAST_INSERT_ID()', {}))
  if not bizId then return nil, 'create_failed' end

  -- Make creator owner
  local ownerId = getOwnerIdFromSrc(src)
  DB.Execute([[
    INSERT INTO gtnx_biz_employees (biz_id, owner_id, role, wage, hired_at, updated_at)
    VALUES (?, ?, 'owner', 0, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE role='owner', updated_at=UNIX_TIMESTAMP()
  ]], { bizId, ownerId })

  if createLocation then
    local ped = GetPlayerPed(src)
    if ped ~= 0 then
      local c = GetEntityCoords(ped)
      local h = GetEntityHeading(ped)
      DB.Execute([[
        INSERT INTO gtnx_biz_locations (biz_id, label, x, y, z, h, radius, flags_json, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
      ]], { bizId, (label .. ' - Store'), c.x, c.y, c.z, h, 1.6, DB.jsonEncode({ storefront=true, boss=false }) })
    end
  end

  audit('biz.create', { biz_id=bizId, code=code, label=label, kind=kind, actor_src=src, owner_id=ownerId })
  Registry.Invalidate()
  return bizId
end

dbg('loaded')
