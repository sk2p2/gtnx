GTNX_APTS_SRV = GTNX_APTS_SRV or {}
local DB = GTNX_APTS_SRV.DB
local Access = GTNX_APTS_SRV.Access

local function getOwnerIdFromSrc(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  local ids = GetPlayerIdentifiers(src)
  return ids[1]
end

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

-- Storage open: if you have gtnx_inventory later, you replace this flow
RegisterNetEvent('gtnx:apts:storageOpen', function(reqId, unitId)
  local src = source
  local ownerId = getOwnerIdFromSrc(src)
  unitId = tonumber(unitId)
  if not unitId then
    TriggerClientEvent('gtnx:apts:resp', src, reqId, false, nil, 'bad_unit')
    return
  end
  if not Access.CanAccess(ownerId, unitId) then
    TriggerClientEvent('gtnx:apts:resp', src, reqId, false, nil, 'no_access')
    return
  end

  -- If inventory exists, open container
  if GetResourceState('gtnx_inventory') == 'started' and exports.gtnx_inventory and exports.gtnx_inventory.OpenContainer then
    local containerId = ('apt:%d'):format(unitId)
    exports.gtnx_inventory:OpenContainer(src, containerId, {
      label = ('Apt Storage #%d'):format(unitId),
      slots = GTNX_APTS.cfg.storage.defaultSlots,
      weight = GTNX_APTS.cfg.storage.defaultWeight
    })
    audit('apts.storage.open', { unit_id=unitId, actor_src=src, owner_id=ownerId })
    TriggerClientEvent('gtnx:apts:resp', src, reqId, true, { opened=true })
    return
  end

  -- Fallback: no inventory yet
  TriggerClientEvent('gtnx:apts:resp', src, reqId, false, nil, 'inventory_missing')
end)
