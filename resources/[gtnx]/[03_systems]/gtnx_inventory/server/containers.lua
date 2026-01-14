GTNX_INV_SRV = GTNX_INV_SRV or {}
local DB = GTNX_INV_SRV.DB

GTNX_INV_SRV.Containers = GTNX_INV_SRV.Containers or {}
local C = GTNX_INV_SRV.Containers

local openBySrc = {} -- src -> containerId

local function getOwnerId(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

local function newContainer(containerId, ownerId, opts)
  opts = opts or {}
  return {
    containerId = containerId,
    ownerId = ownerId,
    title = opts.title or 'Contenedor',
    size = opts.size or (GTNX_INV.cfg.containers.defaultSlots or 40),
    maxWeight = opts.maxWeight or (GTNX_INV.cfg.containers.defaultWeight or 60.0),
    slots = {},
    meta = opts.meta or {}
  }
end

local function loadContainer(containerId, ownerId, opts)
  local row = DB.Query('SELECT inv_json FROM gtnx_inv_container_state WHERE container_id=?', { containerId })[1]
  if not row or not row.inv_json then
    local c = newContainer(containerId, ownerId, opts)
    DB.Execute('INSERT INTO gtnx_inv_container_state (container_id, owner_id, inv_json, updated_at) VALUES (?, ?, ?, UNIX_TIMESTAMP())',
      { containerId, ownerId, DB.jsonEncode(c) })
    return c
  end
  local c = DB.jsonDecode(row.inv_json) or newContainer(containerId, ownerId, opts)
  c.containerId = containerId
  c.ownerId = c.ownerId or ownerId
  c.size = tonumber(c.size) or (GTNX_INV.cfg.containers.defaultSlots or 40)
  c.maxWeight = tonumber(c.maxWeight) or (GTNX_INV.cfg.containers.defaultWeight or 60.0)
  c.slots = c.slots or {}
  return c
end

local function saveContainer(containerId, c)
  DB.Execute('UPDATE gtnx_inv_container_state SET inv_json=?, updated_at=UNIX_TIMESTAMP() WHERE container_id=?',
    { DB.jsonEncode(c), containerId })
end

function C.Open(src, containerId, opts)
  containerId = tostring(containerId or '')
  if containerId == '' then return false, 'bad_container' end

  local ownerId = getOwnerId(src)
  local cont = loadContainer(containerId, ownerId, opts)

  openBySrc[src] = containerId
  TriggerClientEvent('gtnx:inv:containerState', src, cont)
  return true
end

function C.Close(src)
  openBySrc[src] = nil
  return true
end

function C.GetOpenId(src) return openBySrc[src] end

function C.MoveBetween(src, fromInv, toInv, fromSlot, toSlot, qty)
  return false, 'not_implemented'
end

AddEventHandler('playerDropped', function()
  openBySrc[source] = nil
end)

-- Net hooks
RegisterNetEvent('gtnx:inv:openContainer', function(containerId, opts)
  local src = source
  C.Open(src, containerId, opts or {})
end)

RegisterNetEvent('gtnx:inv:closeContainer', function()
  C.Close(source)
end)
