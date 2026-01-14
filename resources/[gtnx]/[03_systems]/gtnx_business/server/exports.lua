GTNX_BIZ_SRV = GTNX_BIZ_SRV or {}
local Registry = GTNX_BIZ_SRV.Registry
local Employees = GTNX_BIZ_SRV.Employees
local Stock = GTNX_BIZ_SRV.Stock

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

-- Exports
exports('ListBusinesses', function() return Registry.ListBusinesses() end)
exports('ListLocations', function() return Registry.ListLocations() end)
exports('GetBusiness', function(bizId) return Registry.GetBusiness(bizId) end)

exports('GetRole', function(bizId, ownerId) return Employees.GetRole(bizId, ownerId) end)
exports('CanManage', function(bizId, ownerId) return Employees.CanManage(bizId, ownerId) end)

exports('ListStock', function(bizId) return Stock.ListPublic(bizId) end)

-- Unified request/response for NUI
RegisterNetEvent('gtnx:biz:req', function(reqId, action, payload)
  local src = source
  action = tostring(action or '')
  payload = payload or {}

  local function resp(ok, data, err)
    TriggerClientEvent('gtnx:biz:resp', src, reqId, ok==true, data, err)
  end

  if action == 'locations' then
    resp(true, { locations = Registry.ListLocations() })
    return
  end

  if action == 'bossData' then
    local bizId = tonumber(payload.bizId)
    if not bizId then resp(false, nil, 'bad_biz') return end

    local ownerId = getOwnerIdFromSrc(src)
    local role = Employees.GetRole(bizId, ownerId)

    if not role and not hasCap(src, GTNX_BIZ.cfg.perms.forceBoss) then
      resp(false, nil, 'no_role')
      return
    end

    local biz = Registry.GetBusiness(bizId)
    if not biz then resp(false, nil, 'biz_not_found') return end

    local emps = Employees.List(bizId)
    local stock = Stock.ListPublic(bizId)

    resp(true, {
      biz = biz,
      role = role or 'staff',
      employees = emps,
      stock = stock
    })
    return
  end

  if action == 'hire' then
    local bizId = tonumber(payload.bizId)
    local targetOwnerId = tostring(payload.targetOwnerId or '')
    local role = tostring(payload.role or 'employee')
    local wage = tonumber(payload.wage or 0)
    if not bizId or targetOwnerId == '' then resp(false, nil, 'bad_args') return end
    local ok, err = Employees.Hire(src, bizId, targetOwnerId, role, wage)
    resp(ok, ok and {} or nil, err)
    return
  end

  if action == 'fire' then
    local bizId = tonumber(payload.bizId)
    local targetOwnerId = tostring(payload.targetOwnerId or '')
    if not bizId or targetOwnerId == '' then resp(false, nil, 'bad_args') return end
    local ok, err = Employees.Fire(src, bizId, targetOwnerId)
    resp(ok, ok and {} or nil, err)
    return
  end

  if action == 'setWage' then
    local bizId = tonumber(payload.bizId)
    local targetOwnerId = tostring(payload.targetOwnerId or '')
    local wage = tonumber(payload.wage or 0)
    if not bizId or targetOwnerId == '' then resp(false, nil, 'bad_args') return end
    local ok, err = Employees.SetWage(src, bizId, targetOwnerId, wage)
    resp(ok, ok and {} or nil, err)
    return
  end

  if action == 'stockUpsert' then
    local bizId = tonumber(payload.bizId)
    if not bizId then resp(false, nil, 'bad_biz') return end
    local ok, err = Stock.Upsert(src, bizId, payload.item, payload.label, payload.priceBuy, payload.priceSell, payload.stock)
    resp(ok, ok and {} or nil, err)
    return
  end

  if action == 'createInvoice' then
    local bizId = tonumber(payload.bizId)
    local targetOwnerId = tostring(payload.targetOwnerId or '')
    local amount = tonumber(payload.amount or 0)
    local reason = tostring(payload.reason or 'invoice')
    if not bizId or targetOwnerId == '' then resp(false, nil, 'bad_args') return end
    local id, err = GTNX_BIZ_SRV_CreateInvoice(src, bizId, targetOwnerId, amount, reason)
    resp(id ~= nil, id and { invoiceId=id } or nil, err)
    return
  end

  resp(false, nil, 'unknown_action')
end)

-- Staff command: create business fast
RegisterCommand('bizcreate', function(src, args)
  if src == 0 then return end
  if not hasCap(src, GTNX_BIZ.cfg.perms.manage) then
    TriggerClientEvent('gtnx:biz:toast', src, 'Sin permisos.', 'error')
    return
  end
  local code = args[1] or ('biz'..tostring(math.random(100,999)))
  local label = args[2] or 'Negocio'
  local kind = args[3] or 'shop'
  local withLoc = (args[4] == '1' or args[4] == 'true')

  local id, err = Registry.StaffCreate(src, code, label, kind, withLoc)
  if not id then
    TriggerClientEvent('gtnx:biz:toast', src, 'Error: '..tostring(err), 'error')
    return
  end
  TriggerClientEvent('gtnx:biz:toast', src, ('Creado biz #%d (%s)'):format(id, code), 'success')
end, false)
