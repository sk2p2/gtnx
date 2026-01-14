GTNX_APTS_SRV = GTNX_APTS_SRV or {}
local DB = GTNX_APTS_SRV.DB

GTNX_APTS_SRV.Catalog = GTNX_APTS_SRV.Catalog or {}
local Catalog = GTNX_APTS_SRV.Catalog

local function dbg(msg)
  if GTNX_APTS.cfg.debug then
    print(('[gtnx_apartments][catalog] %s'):format(tostring(msg)))
  end
end

local function getOwnerIdFromSrc(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  local ids = GetPlayerIdentifiers(src)
  return ids[1]
end

local function interiorLabel(interiorId)
  for _, it in ipairs(GTNX_APTS.cfg.interiors) do
    if it.id == interiorId then return it.label end
  end
  return interiorId
end

function Catalog.GetUnit(unitId)
  unitId = tonumber(unitId)
  if not unitId then return nil end
  local rows = DB.Query('SELECT * FROM gtnx_apts_units WHERE id=? LIMIT 1', { unitId })
  if not rows or #rows == 0 then return nil end
  local r = rows[1]
  r.entry = DB.jsonDecode(r.entry_json) or {}
  r.entry_json = nil
  r.meta = DB.jsonDecode(r.meta_json) or {}
  r.meta_json = nil
  r.interior_label = interiorLabel(r.interior_id)
  r.price_buy = tonumber(r.price_buy) or 0
  r.price_rent = tonumber(r.price_rent) or 0
  r.storage_slots = tonumber(r.storage_slots) or GTNX_APTS.cfg.storage.defaultSlots
  r.storage_weight = tonumber(r.storage_weight) or GTNX_APTS.cfg.storage.defaultWeight
  r.enabled = tonumber(r.enabled) == 1
  return r
end

function Catalog.ListPublicFor(src)
  local ownerId = getOwnerIdFromSrc(src)
  local rows = DB.Query([[
    SELECT u.id, u.building, u.unit_label, u.interior_id, u.price_buy, u.price_rent, u.enabled,
           u.entry_json,
           o.owner_id as owner_id, o.status as status, o.rent_due_at as rent_due_at
    FROM gtnx_apts_units u
    LEFT JOIN gtnx_apts_ownership o ON o.unit_id = u.id
    WHERE u.enabled = 1
    ORDER BY u.building ASC, u.id ASC
  ]], {})

  local out = {}
  for _, r in ipairs(rows) do
    local ownedByMe = (r.owner_id ~= nil and r.owner_id == ownerId)
    out[#out+1] = {
      id = tonumber(r.id),
      building = r.building,
      unitLabel = r.unit_label,
      interiorId = r.interior_id,
      interiorLabel = interiorLabel(r.interior_id),
      priceBuy = tonumber(r.price_buy) or 0,
      priceRent = tonumber(r.price_rent) or 0,
      enabled = tonumber(r.enabled) == 1,
      entry = DB.jsonDecode(r.entry_json) or {},
      -- ownership snapshot
      taken = (r.owner_id ~= nil),
      status = r.status, -- owned|rented
      rentDueAt = tonumber(r.rent_due_at) or 0,
      mine = ownedByMe,
    }
  end
  return out
end

function Catalog.GetMyUnit(src)
  local ownerId = getOwnerIdFromSrc(src)
  local rows = DB.Query([[
    SELECT u.*, o.status, o.rent_due_at
    FROM gtnx_apts_units u
    JOIN gtnx_apts_ownership o ON o.unit_id=u.id
    WHERE o.owner_id=?
    LIMIT 1
  ]], { ownerId })

  if not rows or #rows == 0 then return nil end
  local r = rows[1]
  r.entry = DB.jsonDecode(r.entry_json) or {}
  r.entry_json = nil
  r.meta = DB.jsonDecode(r.meta_json) or {}
  r.meta_json = nil
  r.price_buy = tonumber(r.price_buy) or 0
  r.price_rent = tonumber(r.price_rent) or 0
  r.rent_due_at = tonumber(r.rent_due_at) or 0
  r.status = r.status
  r.interior_label = interiorLabel(r.interior_id)
  return r
end

-- Staff create unit at coords (simple)
function Catalog.StaffCreateUnit(src, building, unitLabel, interiorId, priceBuy, priceRent)
  building = tostring(building or 'Tower A')
  unitLabel = tostring(unitLabel or 'Unit')
  interiorId = tostring(interiorId or GTNX_APTS.cfg.interiors[1].id)
  priceBuy = math.floor(math.abs(tonumber(priceBuy) or 0))
  priceRent = math.floor(math.abs(tonumber(priceRent) or 0))

  local ped = GetPlayerPed(src)
  if ped == 0 then return nil, 'no_ped' end
  local c = GetEntityCoords(ped)
  local h = GetEntityHeading(ped)

  local entry = { x=c.x, y=c.y, z=c.z, h=h }
  DB.Execute([[
    INSERT INTO gtnx_apts_units
      (building, unit_label, interior_id, price_buy, price_rent, enabled, entry_json, meta_json, created_at, updated_at, storage_slots, storage_weight)
    VALUES (?, ?, ?, ?, ?, 1, ?, ?, UNIX_TIMESTAMP(), UNIX_TIMESTAMP(), ?, ?)
  ]], {
    building, unitLabel, interiorId, priceBuy, priceRent,
    DB.jsonEncode(entry), DB.jsonEncode({ created_by_src=src, created_by_name=GetPlayerName(src) }),
    GTNX_APTS.cfg.storage.defaultSlots, GTNX_APTS.cfg.storage.defaultWeight
  })

  local id = DB.Scalar('SELECT LAST_INSERT_ID()', {})
  id = tonumber(id)
  return id
end

-- enter / bucket control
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

RegisterNetEvent('gtnx:apts:setBucket', function(unitId)
  local src = source
  unitId = tonumber(unitId) or 0
  if unitId <= 0 then return end
  local bucket = (GTNX_APTS.cfg.instance.baseBucket or 12000) + unitId
  SetPlayerRoutingBucket(src, bucket)
end)

RegisterNetEvent('gtnx:apts:clearBucket', function()
  local src = source
  SetPlayerRoutingBucket(src, 0)
end)

RegisterNetEvent('gtnx:apts:enter', function(unitId)
  local src = source
  unitId = tonumber(unitId)
  if not unitId then
    TriggerClientEvent('gtnx:apts:toast', src, 'Unidad inválida.', 'error')
    return
  end

  local ownerId = getOwnerIdFromSrc(src)
  local unit = GTNX_APTS_SRV.Catalog.GetUnit(unitId)
  if not unit or not unit.enabled then
    TriggerClientEvent('gtnx:apts:toast', src, 'Unidad no disponible.', 'error')
    return
  end

  -- Ownership status (lock if overdue)
  local o = GTNX_APTS_SRV.DB.Query('SELECT owner_id, status FROM gtnx_apts_ownership WHERE unit_id=? LIMIT 1', { unitId })
  if o and #o > 0 then
    local status = o[1].status
    if status == 'overdue' and GTNX_APTS.cfg.rent.lockWhenOverdue then
      -- only owner can enter if overdue? (policy) -> block
      TriggerClientEvent('gtnx:apts:toast', src, 'Alquiler vencido. Acceso bloqueado.', 'error')
      return
    end
  end

  -- Access check: free units allow preview? -> only allow enter if owned/rented by you or key
  local taken = GTNX_APTS_SRV.DB.Scalar('SELECT 1 FROM gtnx_apts_ownership WHERE unit_id=? LIMIT 1', { unitId }) ~= nil
  if taken then
    local can = GTNX_APTS_SRV.Access.CanAccess(ownerId, unitId)
    if not can and not hasCap(src, GTNX_APTS.cfg.perms.forceEnter) then
      TriggerClientEvent('gtnx:apts:toast', src, 'No tenés acceso a este depto.', 'error')
      return
    end
  else
    TriggerClientEvent('gtnx:apts:toast', src, 'Depto libre: compralo o alquilalo desde el catálogo.', 'warn')
    return
  end

  -- send unit snapshot to client
  TriggerClientEvent('gtnx:apts:enterClient', src, {
    id = unit.id,
    building = unit.building,
    unitLabel = unit.unit_label,
    interiorId = unit.interior_id
  })
end)

-- Staff command: create unit quickly
RegisterCommand('aptcreate', function(src, args)
  if src == 0 then return end
  if not hasCap(src, GTNX_APTS.cfg.perms.manage) then
    TriggerClientEvent('gtnx:apts:toast', src, 'Sin permisos.', 'error')
    return
  end

  local building = args[1] or 'TowerA'
  local unitLabel = args[2] or ('Unit' .. tostring(math.random(100,999)))
  local interiorId = args[3] or (GTNX_APTS.cfg.interiors[1] and GTNX_APTS.cfg.interiors[1].id or 'apt_low_1')
  local buy = tonumber(args[4] or 3000000) or 3000000
  local rent = tonumber(args[5] or 25000) or 25000

  local id, err = GTNX_APTS_SRV.Catalog.StaffCreateUnit(src, building, unitLabel, interiorId, buy, rent)
  if not id then
    TriggerClientEvent('gtnx:apts:toast', src, 'Error creando: '..tostring(err), 'error')
    return
  end
  TriggerClientEvent('gtnx:apts:toast', src, ('Creado apt #%d (%s %s)'):format(id, building, unitLabel), 'success')
end, false)


dbg('loaded')
