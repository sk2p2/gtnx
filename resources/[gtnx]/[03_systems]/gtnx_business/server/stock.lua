GTNX_BIZ_SRV = GTNX_BIZ_SRV or {}
local DB = GTNX_BIZ_SRV.DB
local Registry = GTNX_BIZ_SRV.Registry
local Employees = GTNX_BIZ_SRV.Employees

GTNX_BIZ_SRV.Stock = GTNX_BIZ_SRV.Stock or {}
local Stock = GTNX_BIZ_SRV.Stock

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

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

local function bizWallet(bizId)
  return (GTNX_BIZ.cfg.economy.businessWalletPrefix or 'society:biz:') .. tostring(bizId)
end

-- Returns items list (public)
function Stock.ListPublic(bizId)
  local rows = DB.Query([[
    SELECT item, label, price_buy, price_sell, stock, flags_json, updated_at
    FROM gtnx_biz_stock
    WHERE biz_id=?
    ORDER BY item ASC
  ]], { bizId })

  local out = {}
  for _, r in ipairs(rows) do
    out[#out+1] = {
      item = r.item,
      label = r.label,
      priceBuy = tonumber(r.price_buy) or 0,
      priceSell = tonumber(r.price_sell) or 0,
      stock = tonumber(r.stock) or 0,
      flags = DB.jsonDecode(r.flags_json) or {},
      updated_at = tonumber(r.updated_at) or 0
    }
  end
  return out
end

-- Manager adjust/create item
function Stock.Upsert(actorSrc, bizId, item, label, priceBuy, priceSell, stock)
  local actorOwner = getOwnerIdFromSrc(actorSrc)
  if not Employees.CanManage(bizId, actorOwner) then
    return false, 'no_perms'
  end

  item = tostring(item or ''):lower()
  label = tostring(label or item)
  priceBuy = math.floor(math.abs(tonumber(priceBuy) or 0))
  priceSell = math.floor(math.abs(tonumber(priceSell) or 0))
  stock = math.floor(math.abs(tonumber(stock) or 0))
  if item == '' or #item > 48 or not item:match('^[%w%:%._%-]+$') then return false, 'bad_item' end
  if stock > 2_000_000 then stock = 2_000_000 end

  DB.Execute([[
    INSERT INTO gtnx_biz_stock (biz_id, item, label, price_buy, price_sell, stock, flags_json, created_at, updated_at)
    VALUES (?, ?, ?, ?, ?, ?, ?, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE
      label=VALUES(label),
      price_buy=VALUES(price_buy),
      price_sell=VALUES(price_sell),
      stock=VALUES(stock),
      updated_at=UNIX_TIMESTAMP()
  ]], { bizId, item, label, priceBuy, priceSell, stock, DB.jsonEncode({}) })

  audit('biz.stock.upsert', { biz_id=bizId, actor_src=actorSrc, actor_owner=actorOwner, item=item, stock=stock, price_buy=priceBuy, price_sell=priceSell })
  return true
end

-- Purchase from business
-- If gtnx_inventory exists, it will GiveItem; else no-op but still charges/records (you can change policy)
function Stock.Buy(src, bizId, item, qty)
  if not hasAccounts() then return false, 'no_accounts' end
  local ownerId = getOwnerIdFromSrc(src)
  qty = math.floor(math.abs(tonumber(qty) or 0))
  if qty < 1 or qty > 500 then return false, 'bad_qty' end

  local biz = Registry.GetBusiness(bizId)
  if not biz or not biz.enabled then return false, 'biz_not_found' end

  local ok, err = pcall(function()
    DB.Transaction(function(tx)
      local rows = tx.Query([[
        SELECT item, label, price_buy, stock
        FROM gtnx_biz_stock
        WHERE biz_id=? AND item=?
        FOR UPDATE
      ]], { bizId, item })

      if not rows or #rows == 0 then error('no_item') end

      local r = rows[1]
      local price = math.floor(math.abs(tonumber(r.price_buy) or 0))
      local stock = tonumber(r.stock) or 0
      if price <= 0 then error('not_for_sale') end
      if stock < qty then error('no_stock') end

      local total = price * qty
      if total <= 0 or total > 100_000_000 then error('bad_total') end

      -- charge player
      exports.gtnx_accounts:EnsureDefaults(ownerId)
      local newBal, e1 = exports.gtnx_accounts:RemoveMoney(ownerId, GTNX_BIZ.cfg.economy.playerWallet, total, 'biz_buy', {
        biz_id=bizId, item=item, qty=qty, unit_price=price
      })
      if not newBal then error(e1 or 'pay_fail') end

      -- credit business
      local okT, e2 = exports.gtnx_accounts:Transfer(ownerId, GTNX_BIZ.cfg.economy.playerWallet, ownerId, bizWallet(bizId), total, 'biz_income', {
        biz_id=bizId, item=item, qty=qty
      })
      if not okT then error(e2 or 'credit_fail') end

      -- reduce stock
      tx.Execute('UPDATE gtnx_biz_stock SET stock=stock-?, updated_at=UNIX_TIMESTAMP() WHERE biz_id=? AND item=?', { qty, bizId, item })

      -- sales record
      if GTNX_BIZ.cfg.taxes.enabled and GTNX_BIZ.cfg.taxes.recordSales then
        tx.Execute([[
          INSERT INTO gtnx_biz_sales (biz_id, amount, created_at)
          VALUES (?, ?, UNIX_TIMESTAMP())
        ]], { bizId, total })
      end
    end)
  end)

  if not ok then
    return false, tostring(err)
  end

  -- deliver item (optional)
  if GetResourceState('gtnx_inventory') == 'started' and exports.gtnx_inventory and exports.gtnx_inventory.GiveItem then
    pcall(function()
      exports.gtnx_inventory:GiveItem(src, item, qty, { source='business', biz_id=bizId })
    end)
  end

  audit('biz.buy', { biz_id=bizId, actor_src=src, owner_id=ownerId, item=item, qty=qty })
  return true
end
