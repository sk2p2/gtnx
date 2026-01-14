GTNX_APTS_SRV = GTNX_APTS_SRV or {}
local DB = GTNX_APTS_SRV.DB
local Catalog = GTNX_APTS_SRV.Catalog

local function getOwnerIdFromSrc(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  local ids = GetPlayerIdentifiers(src)
  return ids[1]
end

local function hasAccounts()
  return GetResourceState('gtnx_accounts') == 'started' and exports.gtnx_accounts ~= nil
end

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

local function charge(ownerId, amount, reason, meta)
  if not hasAccounts() then return false, 'no_accounts' end
  exports.gtnx_accounts:EnsureDefaults(ownerId)
  local newBal, err = exports.gtnx_accounts:RemoveMoney(ownerId, GTNX_APTS.cfg.economy.rentWallet, amount, reason, meta or {})
  if not newBal then return false, err end
  return true
end

RegisterNetEvent('gtnx:apts:rent', function(reqId, unitId)
  local src = source
  local ownerId = getOwnerIdFromSrc(src)
  unitId = tonumber(unitId)

  if not GTNX_APTS.cfg.rent.enabled then
    TriggerClientEvent('gtnx:apts:resp', src, reqId, false, nil, 'rent_disabled')
    return
  end

  if not unitId then
    TriggerClientEvent('gtnx:apts:resp', src, reqId, false, nil, 'bad_unit')
    return
  end

  local my = Catalog.GetMyUnit(src)
  if my then
    TriggerClientEvent('gtnx:apts:resp', src, reqId, false, nil, 'already_have_unit')
    return
  end

  local unit = Catalog.GetUnit(unitId)
  if not unit or not unit.enabled then
    TriggerClientEvent('gtnx:apts:resp', src, reqId, false, nil, 'unit_not_found')
    return
  end

  if (unit.price_rent or 0) <= 0 then
    TriggerClientEvent('gtnx:apts:resp', src, reqId, false, nil, 'not_for_rent')
    return
  end

  -- taken?
  local taken = DB.Scalar('SELECT 1 FROM gtnx_apts_ownership WHERE unit_id=? LIMIT 1', { unitId })
  if taken ~= nil then
    TriggerClientEvent('gtnx:apts:resp', src, reqId, false, nil, 'already_taken')
    return
  end

  -- charge first
  local payOk, payErr = charge(ownerId, unit.price_rent, 'apt_rent_first', { unit_id=unitId, src=src })
  if not payOk then
    TriggerClientEvent('gtnx:apts:resp', src, reqId, false, nil, payErr or 'payment_failed')
    return
  end

  local now = DB.NowUnix()
  local dueAt = now + math.floor((GTNX_APTS.cfg.rent.periodHours or 168) * 3600)

  local ok2, err2 = pcall(function()
    DB.Transaction(function(tx)
      local rows = tx.Query('SELECT id, enabled FROM gtnx_apts_units WHERE id=? FOR UPDATE', { unitId })
      if not rows or #rows == 0 then error('unit_not_found') end
      if tonumber(rows[1].enabled) ~= 1 then error('disabled') end

      local t2 = tx.Query('SELECT 1 FROM gtnx_apts_ownership WHERE unit_id=? LIMIT 1 FOR UPDATE', { unitId })
      if t2 and #t2 > 0 then error('already_taken') end

      tx.Execute([[
        INSERT INTO gtnx_apts_ownership (unit_id, owner_id, status, rent_due_at, created_at, updated_at)
        VALUES (?, ?, 'rented', ?, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
      ]], { unitId, ownerId, dueAt })
    end)
  end)

  if not ok2 then
    TriggerClientEvent('gtnx:apts:resp', src, reqId, false, nil, tostring(err2))
    return
  end

  audit('apts.rent.start', { unit_id=unitId, owner_id=ownerId, rent=unit.price_rent, due_at=dueAt, src=src })
  TriggerClientEvent('gtnx:apts:resp', src, reqId, true, { unitId=unitId, dueAt=dueAt })
end)

-- Rent cycle thread (auto-charge on due)
CreateThread(function()
  while true do
    Wait(60 * 1000) -- every minute
    if not GTNX_APTS.cfg.rent.enabled then goto cont end
    if not hasAccounts() then goto cont end

    local now = DB.NowUnix()
    local rows = DB.Query([[
      SELECT o.unit_id, o.owner_id, o.rent_due_at, u.price_rent
      FROM gtnx_apts_ownership o
      JOIN gtnx_apts_units u ON u.id=o.unit_id
      WHERE o.status='rented' AND o.rent_due_at > 0 AND o.rent_due_at <= ?
    ]], { now })

    for _, r in ipairs(rows) do
      local unitId = tonumber(r.unit_id)
      local ownerId = r.owner_id
      local rent = math.floor(math.abs(tonumber(r.price_rent) or 0))
      local dueAt = tonumber(r.rent_due_at) or 0

      if rent > 0 then
        local okPay = charge(ownerId, rent, 'apt_rent_cycle', { unit_id=unitId, due_at=dueAt })
        if okPay then
          local nextDue = now + math.floor((GTNX_APTS.cfg.rent.periodHours or 168) * 3600)
          DB.Execute('UPDATE gtnx_apts_ownership SET rent_due_at=?, updated_at=UNIX_TIMESTAMP() WHERE unit_id=?', { nextDue, unitId })
          audit('apts.rent.paid', { unit_id=unitId, owner_id=ownerId, amount=rent, next_due=nextDue })
        else
          -- overdue mark
          local grace = math.floor((GTNX_APTS.cfg.rent.graceHours or 12) * 3600)
          local overdueAt = dueAt + grace
          if now >= overdueAt then
            DB.Execute('UPDATE gtnx_apts_ownership SET status="overdue", updated_at=UNIX_TIMESTAMP() WHERE unit_id=? AND status="rented"', { unitId })
            audit('apts.rent.overdue', { unit_id=unitId, owner_id=ownerId, amount=rent })
          end
        end
      end
    end

    ::cont::
  end
end)
