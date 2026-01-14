GTNX_APTS_SRV = GTNX_APTS_SRV or {}
local Catalog = GTNX_APTS_SRV.Catalog
local Access = GTNX_APTS_SRV.Access
local Stats = GTNX_APTS_SRV.Stats

exports('ListPublicFor', function(src)
  return Catalog.ListPublicFor(src)
end)

exports('GetUnit', function(unitId)
  return Catalog.GetUnit(unitId)
end)

exports('GetMyUnit', function(src)
  return Catalog.GetMyUnit(src)
end)

exports('CanAccess', function(ownerId, unitId)
  return Access.CanAccess(ownerId, unitId)
end)

exports('GrantKey', function(ownerId, unitId, targetOwnerId, role)
  return Access.Grant(ownerId, unitId, targetOwnerId, role)
end)

exports('RevokeKey', function(ownerId, unitId, targetOwnerId)
  return Access.Revoke(ownerId, unitId, targetOwnerId)
end)

exports('StatsOverview', function()
  return Stats.Overview()
end)

-- Unified server response event for NUI calls
RegisterNetEvent('gtnx:apts:req', function(reqId, action, payload)
  local src = source
  action = tostring(action or '')
  payload = payload or {}

  if action == 'catalog' then
    local list = Catalog.ListPublicFor(src)
    TriggerClientEvent('gtnx:apts:resp', src, reqId, true, { units=list })
    return
  end

  if action == 'myUnit' then
    local u = Catalog.GetMyUnit(src)
    TriggerClientEvent('gtnx:apts:resp', src, reqId, true, { unit=u })
    return
  end

  if action == 'stats' then
    local s = Stats.Overview()
    TriggerClientEvent('gtnx:apts:resp', src, reqId, true, { stats=s })
    return
  end

  TriggerClientEvent('gtnx:apts:resp', src, reqId, false, nil, 'unknown_action')
end)
