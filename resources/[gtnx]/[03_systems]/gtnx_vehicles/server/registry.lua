GTNX_VEH_SRV = GTNX_VEH_SRV or {}
local DB = GTNX_VEH_SRV.DB
local Cat = GTNX_VEH_SRV.Catalog
local C = GTNX_VEH.cfg

GTNX_VEH_SRV.Registry = GTNX_VEH_SRV.Registry or {}
local R = GTNX_VEH_SRV.Registry

local function audit(ev, payload)
  if GetResourceState('gtnx_audit') ~= 'started' or not exports.gtnx_audit then return end
  pcall(function() exports.gtnx_audit:Write(ev, payload) end)
end

local function metric(name, v)
  if GetResourceState('gtnx_metrics') ~= 'started' or not exports.gtnx_metrics then return end
  pcall(function() exports.gtnx_metrics:Inc('vehicles.'..name, v or 1) end)
end

local function ownerIdFromSrc(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

local function randChar()
  local chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
  local i = math.random(1, #chars)
  return chars:sub(i,i)
end

local function randDigit()
  return tostring(math.random(0,9))
end

local function genPlate()
  local fmt = C.plates.format or 'AAA111'
  local out = {}
  for i=1, #fmt do
    local ch = fmt:sub(i,i)
    if ch == 'A' then out[#out+1] = randChar()
    elseif ch == '1' then out[#out+1] = randDigit()
    else out[#out+1] = ch end
  end
  return table.concat(out)
end

local function plateExists(plate)
  local row = DB.Query('SELECT plate FROM gtnx_vehicles_registry WHERE plate=? LIMIT 1', { plate })[1]
  return row ~= nil
end

function R.GenerateUniquePlate()
  for _=1, (C.plates.retries or 30) do
    local p = genPlate()
    if not plateExists(p) then return p end
  end
  return ('TMP'..tostring(math.random(1000,9999)))
end

function R.Create(ownerId, model, props, garageId, valueOverride)
  model = tostring(model):lower()
  local plate = R.GenerateUniquePlate()
  local class = Cat.Class(model)
  local price = Cat.Price(model)
  local value = tonumber(valueOverride) or price

  DB.Execute([[
    INSERT INTO gtnx_vehicles_registry
      (owner_id, plate, model, class, value, props_json, stored, garage_id, impounded, created_at, updated_at)
    VALUES
      (?, ?, ?, ?, ?, ?, 1, ?, 0, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
  ]], {
    ownerId, plate, model, class, value,
    json.encode(props or {}),
    tostring(garageId or 'pillbox')
  })

  -- llave para dueño
  DB.Execute([[
    INSERT INTO gtnx_vehicles_keys (plate, owner_id, granted_by_owner_id, created_at)
    VALUES (?, ?, ?, UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE created_at=created_at
  ]], { plate, ownerId, ownerId })

  audit('vehicles.create', { owner_id=ownerId, plate=plate, model=model, class=class, value=value })
  metric('created', 1)
  return true, plate
end

function R.GetByPlate(plate)
  plate = tostring(plate or '')
  return DB.Query('SELECT * FROM gtnx_vehicles_registry WHERE plate=? LIMIT 1', { plate })[1]
end

function R.ListByOwner(ownerId)
  return DB.Query([[
    SELECT plate, model, class, value, stored, garage_id, impounded, impound_at, condition_pct, fuel_pct, updated_at
    FROM gtnx_vehicles_registry
    WHERE owner_id=?
    ORDER BY updated_at DESC
    LIMIT 500
  ]], { ownerId })
end

function R.SetStored(plate, stored, garageId)
  DB.Execute([[
    UPDATE gtnx_vehicles_registry
    SET stored=?, garage_id=?, updated_at=UNIX_TIMESTAMP()
    WHERE plate=?
  ]], { stored and 1 or 0, tostring(garageId or ''), tostring(plate) })
end

function R.SetProps(plate, props)
  DB.Execute([[
    UPDATE gtnx_vehicles_registry
    SET props_json=?, updated_at=UNIX_TIMESTAMP()
    WHERE plate=?
  ]], { json.encode(props or {}), tostring(plate) })
end

function R.SetImpound(plate, impounded)
  DB.Execute([[
    UPDATE gtnx_vehicles_registry
    SET impounded=?, impound_at=CASE WHEN ?=1 THEN UNIX_TIMESTAMP() ELSE NULL END, updated_at=UNIX_TIMESTAMP()
    WHERE plate=?
  ]], { impounded and 1 or 0, impounded and 1 or 0, tostring(plate) })
end

function R.SetCondition(plate, conditionPct, fuelPct)
  DB.Execute([[
    UPDATE gtnx_vehicles_registry
    SET condition_pct=?, fuel_pct=?, updated_at=UNIX_TIMESTAMP()
    WHERE plate=?
  ]], { tonumber(conditionPct) or 100, tonumber(fuelPct) or 100, tostring(plate) })
end

GTNX_VEH_SRV.OwnerIdFromSrc = ownerIdFromSrc
