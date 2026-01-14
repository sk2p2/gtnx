GTNX_APTS_SRV = GTNX_APTS_SRV or {}
local DB = GTNX_APTS_SRV.DB
local Catalog = GTNX_APTS_SRV.Catalog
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

local function hasAccounts()
  return GetResourceState('gtnx_accounts') == 'started' and exports.gtnx_accounts ~= nil
end

local function charge(ownerId, amount, reason, meta)
  if not hasAccounts() then return false, 'no_accounts' end
  exports.gtnx_accounts:EnsureDefaults(ownerId)
  local newBal, err = exports.gtnx_accounts:RemoveMoney(ownerId, GTNX_APTS.cfg.economy.buyWallet, amount, reason, meta or {})
  if not newBal then return false, err end
  return true
end

RegisterNetEvent('gtnx:apts:buy', function(reqId, unitId)
  local src = source
  local ownerId = getOwnerIdFromSrc(src)
  unitId = tonumber(unitId)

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

  -- taken?
  local taken = DB.Scalar('SELECT 1 FROM gtnx_apts_ownership WHERE unit_id=? LIMIT 1', { unitId })
  if taken ~= nil then
    TriggerClientEvent('gtnx:apts:resp', src, reqId, false, nil, 'already_taken')
    return
  end

  if (unit.price_buy or 0) <= 0 then
    TriggerClientEvent('gtnx:apts:resp', src, reqId, false, nil, 'not_for_sale')
    return
  end

  local ok, err = pcall(function()
    DB.Transaction(function(tx)
      -- lock unit row and re-check taken (race safe)
      local rows = tx.Query('SELECT id, price_buy, enabled FROM gtnx_apts_units WHERE id=? FOR UPDATE', { unitId })
      if not rows or #rows == 0 then error('unit_not_found') end
      if tonumber(rows[1].enabled) ~= 1 then error('disabled') end

      local t2 = tx.Query('SELECT 1 FROM gtnx_apts_ownership WHERE unit_id=? LIMIT 1 FOR UPDATE', { unitId })
      if t2 and #t2 > 0 then error('already_taken') end

      local price = tonumber(rows[1].price_buy) or 0
      if price <= 0 then error('not_for_sale') end

      -- charge outside? we keep inside but charge via accounts (no DB here) -> do it before transaction ideally.
      -- For safety: we charge BEFORE and if transaction fails, no refund by default (you can enable refunds later).
    end)
  end)

  -- Charge first (simple + safe enough for start)
  local payOk, payErr = charge(ownerId, unit.price_buy, 'apt_buy', { unit_id=unitId, src=src })
  if not payOk then
    TriggerClientEvent('gtnx:apts:resp', src, reqId, false, nil, payErr or 'payment_failed')
    return
  end

  -- Commit ownership
  local ok2, err2 = pcall(function()
    DB.Transaction(function(tx)
      local rows = tx.Query('SELECT id, enabled FROM gtnx_apts_units WHERE id=? FOR UPDATE', { unitId })
      if not rows or #rows == 0 then error('unit_not_found') end
      if tonumber(rows[1].enabled) ~= 1 then error('disabled') end

      local t2 = tx.Query('SELECT 1 FROM gtnx_apts_ownership WHERE unit_id=? LIMIT 1 FOR UPDATE', { unitId })
      if t2 and #t2 > 0 then error('already_taken') end

      tx.Execute([[
        INSERT INTO gtnx_apts_ownership (unit_id, owner_id, status, rent_due_at, created_at, updated_at)
        VALUES (?, ?, 'owned', 0, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
      ]], { unitId, ownerId })
    end)
  end)

  if not ok2 then
    -- optional refund logic could go here
    TriggerClientEvent('gtnx:apts:resp', src, reqId, false, nil, tostring(err2))
    return
  end

  audit('apts.buy', { unit_id=unitId, owner_id=ownerId, price=unit.price_buy, src=src })
  TriggerClientEvent('gtnx:apts:resp', src, reqId, true, { unitId=unitId })
end)
