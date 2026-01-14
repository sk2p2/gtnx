GTNX_PROPERTIES_SRV = GTNX_PROPERTIES_SRV or {}
local Registry = GTNX_PROPERTIES_SRV.Registry
local Ownership = GTNX_PROPERTIES_SRV.Ownership
local Access = GTNX_PROPERTIES_SRV.Access
local Interiors = GTNX_PROPERTIES_SRV.Interiors
local Storage = GTNX_PROPERTIES_SRV.Storage
local Billing = GTNX_PROPERTIES_SRV.Billing
local Stats = GTNX_PROPERTIES_SRV.Stats
local DB = GTNX_PROPERTIES_SRV.DB

local function L(k) return (GTNX_PROPERTIES.L and GTNX_PROPERTIES.L[k]) or k end

local function isStaff(src)
  if GetResourceState('gtnx_power') == 'started' and exports.gtnx_power then
    local ok, has = pcall(function()
      return exports.gtnx_power:HasPermission(src, 'properties.staff')
    end)
    if ok and has == true then return true end
  end
  return IsPlayerAceAllowed(src, GTNX_PROPERTIES.cfg.permissions.aceStaff)
end

local function notify(src, msg, typ)
  TriggerClientEvent('gtnx:properties:notify', src, msg, typ or 'info')
end

-- Exports
exports('ListProperties', function(includeDeleted) return Registry.ListAll(includeDeleted==true) end)
exports('GetProperty', function(id) return Registry.Get(id) end)
exports('EnterProperty', function(src, id) return Interiors.Enter(src, id) end)
exports('ExitProperty', function(src, id) return Interiors.Exit(src, id) end)

-- Staff panel command
RegisterCommand(GTNX_PROPERTIES.cfg.commands.staffPanel or 'propstaff', function(src)
  if src == 0 then return end
  if not isStaff(src) then notify(src, L('staff_no_perm'), 'error'); return end
  TriggerClientEvent('gtnx:properties:staff:open', src, true)
end, false)

-- My properties
RegisterCommand(GTNX_PROPERTIES.cfg.commands.myProps or 'myprops', function(src)
  if src == 0 then return end
  local oid = nil
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:')==1 then oid=id break end
  end
  oid = oid or GetPlayerIdentifiers(src)[1]
  local mine = Ownership.ListMine(oid)
  TriggerClientEvent('gtnx:properties:myprops', src, mine)
end, false)

-- Server -> client initial property list (light)
local function buildClientList()
  local rows = Registry.ListAll(false)
  local out = {}
  for _, p in ipairs(rows) do
    out[#out+1] = {
      id = tonumber(p.id),
      label = p.label,
      ptype = p.ptype,
      interior = p.interior,
      price = tonumber(p.price) or 0,
      rent = tonumber(p.rent) or 0,
      entrance = { x=p.entrance_x, y=p.entrance_y, z=p.entrance_z, h=p.entrance_h },
    }
  end
  return out
end

AddEventHandler('playerJoining', function()
  local src = source
  TriggerClientEvent('gtnx:properties:setList', src, buildClientList())
end)

-- On resource start: broadcast list (for reconnects)
CreateThread(function()
  Wait(1500)
  TriggerClientEvent('gtnx:properties:setList', -1, buildClientList())
end)

-- STAFF NUI RPC
RegisterNetEvent('gtnx:properties:staff:req', function(body, reqId)
  local src = source
  if not isStaff(src) then TriggerClientEvent('gtnx:properties:staff:resp', src, reqId, false, nil, 'no_perm'); return end
  body = body or {}
  local op = tostring(body.op or '')
  local data = body.data or {}

  if op == 'list' then
    local rows = Registry.ListAll(true)
    local stats = Stats.GetAll()
    TriggerClientEvent('gtnx:properties:staff:resp', src, reqId, true, { rows=rows, stats=stats, interiors=GTNX_PROPERTIES.cfg.interiors, types=GTNX_PROPERTIES.cfg.types }, nil)
    return
  end

  if op == 'create' then
    local ok, res = Registry.Create(src, data)
    if ok then
      TriggerClientEvent('gtnx:properties:setList', -1, buildClientList())
      TriggerClientEvent('gtnx:properties:staff:resp', src, reqId, true, { id=res }, nil)
    else
      TriggerClientEvent('gtnx:properties:staff:resp', src, reqId, false, nil, res)
    end
    return
  end

  if op == 'update' then
    local ok, err = Registry.Update(src, data.id, data.fields)
    if ok then
      TriggerClientEvent('gtnx:properties:setList', -1, buildClientList())
      TriggerClientEvent('gtnx:properties:staff:resp', src, reqId, true, true, nil)
    else
      TriggerClientEvent('gtnx:properties:staff:resp', src, reqId, false, nil, err)
    end
    return
  end

  if op == 'delete' then
    local ok, err = Registry.Delete(src, data.id)
    if ok then
      TriggerClientEvent('gtnx:properties:setList', -1, buildClientList())
      TriggerClientEvent('gtnx:properties:staff:resp', src, reqId, true, true, nil)
    else
      TriggerClientEvent('gtnx:properties:staff:resp', src, reqId, false, nil, err)
    end
    return
  end

  TriggerClientEvent('gtnx:properties:staff:resp', src, reqId, false, nil, 'bad_op')
end)

-- PLAYER interactions
RegisterNetEvent('gtnx:properties:enter', function(propertyId)
  local src = source
  local ok, err = Interiors.Enter(src, propertyId)
  if ok then notify(src, L('entered'), 'success') else notify(src, err or 'fail', 'error') end
end)

RegisterNetEvent('gtnx:properties:exit', function(propertyId)
  local src = source
  local ok, err = Interiors.Exit(src, propertyId)
  if ok then notify(src, L('exited'), 'info') else notify(src, err or 'fail', 'error') end
end)

RegisterNetEvent('gtnx:properties:buy', function(propertyId)
  local src = source
  local ok, err = Ownership.Buy(src, propertyId)
  if ok then notify(src, L('owned'), 'success') else notify(src, err or 'fail', 'error') end
end)

RegisterNetEvent('gtnx:properties:rent', function(propertyId, days)
  local src = source
  local ok, err = Ownership.Rent(src, propertyId, days)
  if ok then notify(src, L('rented'), 'success') else notify(src, err or 'fail', 'error') end
end)

RegisterNetEvent('gtnx:properties:sell', function(propertyId)
  local src = source
  local ok, err = Ownership.Sell(src, propertyId)
  if ok then notify(src, 'Propiedad vendida.', 'success') else notify(src, err or 'fail', 'error') end
end)

RegisterNetEvent('gtnx:properties:keys:list', function(propertyId, reqId)
  local src = source
  local list = Access.List(tonumber(propertyId))
  TriggerClientEvent('gtnx:properties:keys:resp', src, reqId, true, list, nil)
end)

RegisterNetEvent('gtnx:properties:keys:grant', function(propertyId, targetOwnerId, level)
  local src = source
  local ok, err = Access.Grant(src, propertyId, targetOwnerId, level)
  if ok then notify(src, L('key_granted'), 'success') else notify(src, err or 'fail', 'error') end
end)

RegisterNetEvent('gtnx:properties:keys:revoke', function(propertyId, targetOwnerId)
  local src = source
  local ok, err = Access.Revoke(src, propertyId, targetOwnerId)
  if ok then notify(src, L('key_revoked'), 'success') else notify(src, err or 'fail', 'error') end
end)

RegisterNetEvent('gtnx:properties:storage:get', function(propertyId, reqId)
  local src = source
  local ok, data, err = Storage.Get(tonumber(propertyId), src)
  TriggerClientEvent('gtnx:properties:storage:resp', src, reqId, ok==true, data, err)
end)

RegisterNetEvent('gtnx:properties:storage:set', function(propertyId, items, reqId)
  local src = source
  local ok, err = Storage.Set(tonumber(propertyId), src, items)
  TriggerClientEvent('gtnx:properties:storage:resp', src, reqId, ok==true, ok and true or nil, err)
end)
