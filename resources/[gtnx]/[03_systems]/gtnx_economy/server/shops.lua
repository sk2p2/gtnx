GTNX_ECO_SRV = GTNX_ECO_SRV or {}
local DB = GTNX_ECO_SRV.DB
local Pricing = GTNX_ECO_SRV.Pricing

GTNX_ECO_SRV.Shops = GTNX_ECO_SRV.Shops or {}
local Shops = GTNX_ECO_SRV.Shops

local rl = {} -- src -> {tsStart,count}

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

local function rateLimit(src)
  local now = DB.NowUnix()
  local cfg = GTNX_ECO.cfg.rateLimit
  local w = tonumber(cfg.windowSec) or 10
  local m = tonumber(cfg.maxReq) or 18
  rl[src] = rl[src] or {tsStart=now,count=0}
  local a = rl[src]
  if (now - a.tsStart) > w then a.tsStart=now a.count=0 end
  a.count = a.count + 1
  return a.count <= m
end

local function getOwnerIdFromSrc(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

local function hasAccounts()
  return GetResourceState('gtnx_accounts') == 'started' and exports.gtnx_accounts ~= nil
end

local function hasInv()
  return GetResourceState('gtnx_inventory') == 'started' and exports.gtnx_inventory ~= nil
end

local function getCatalog()
  -- If gtnx_data provides shops/prices, prefer it
  if GetResourceState('gtnx_data') == 'started' and exports.gtnx_data and exports.gtnx_data.GetShops then
    local ok, data = pcall(function() return exports.gtnx_data:GetShops() end)
    if ok and type(data) == 'table' then return data end
  end
  return GTNX_ECO.cfg.shops.catalog or {}
end

function Shops.OpenPayload(src, storeId)
  local cat = getCatalog()
  local store = cat[storeId]
  if not store then return nil, 'store_not_found' end

  local items = {}
  for _, it in ipairs(store.items or {}) do
    local item = tostring(it.item or ''):lower()
    if item ~= '' then
      local price = Pricing.GetFinalPrice(item, storeId)
      if price <= 0 then price = tonumber(it.price) or 0 end
      items[#items+1] = {
        item = item,
        label = it.label or item,
        price = price
      }
    end
  end

  return {
    storeId = storeId,
    label = store.label or storeId,
    payWallet = store.payWallet or GTNX_ECO.cfg.wallets.defaultCharge,
    items = items,
    pricing = { multiplier = Pricing.GetMultiplier() }
  }
end

local function charge(ownerId, wallet, amount, meta)
  if not hasAccounts() then return false, 'no_accounts' end
  exports.gtnx_accounts:EnsureDefaults(ownerId)
  local ok, err = exports.gtnx_accounts:RemoveMoney(ownerId, wallet, amount, 'shop_purchase', meta or {})
  if ok == false then return false, err or 'no_money' end
  return true
end

local function giveItem(src, item, qty, meta)
  if not hasInv() then return false, 'no_inventory' end
  local ok = pcall(function()
    exports.gtnx_inventory:GiveItem(src, item, qty, meta or {})
  end)
  if not ok then return false, 'give_fail' end
  return true
end

function Shops.Purchase(src, storeId, cart)
  if not rateLimit(src) then return false, 'rate_limited' end

  storeId = tostring(storeId or '')
  if storeId == '' then return false, 'bad_store' end
  if type(cart) ~= 'table' then return false, 'bad_cart' end
  if #cart > (GTNX_ECO.cfg.shops.maxCartItems or 24) then return false, 'cart_too_big' end

  local cat = getCatalog()
  local store = cat[storeId]
  if not store then return false, 'store_not_found' end

  local ownerId = getOwnerIdFromSrc(src)
  local wallet = store.payWallet or GTNX_ECO.cfg.wallets.defaultCharge

  -- Build a quick map of allowed items
  local allowed = {}
  for _, it in ipairs(store.items or {}) do
    local item = tostring(it.item or ''):lower()
    if item ~= '' then allowed[item] = true end
  end

  local total = 0
  local lines = {}
  for _, line in ipairs(cart) do
    local item = tostring(line.item or ''):lower()
    local qty = math.floor(math.abs(tonumber(line.qty) or 0))
    if item == '' or qty < 1 then return false, 'bad_line' end
    if qty > (GTNX_ECO.cfg.shops.maxQtyPerLine or 250) then return false, 'qty_too_high' end
    if not allowed[item] then return false, 'item_not_allowed' end

    local unit = Pricing.GetFinalPrice(item, storeId)
    if unit <= 0 then return false, 'bad_price' end
    local lineTotal = unit * qty
    total = total + lineTotal
    if total > 500000000 then return false, 'total_too_high' end

    lines[#lines+1] = { item=item, qty=qty, unit=unit, lineTotal=lineTotal }
  end

  if total <= 0 then return false, 'empty' end

  -- Charge first, then give items (server authoritative)
  local okPay, errPay = charge(ownerId, wallet, total, { store=storeId, total=total, lines=lines })
  if not okPay then return false, errPay end

  for _, l in ipairs(lines) do
    local okGive, errGive = giveItem(src, l.item, l.qty, { source='shop', store=storeId, unit=l.unit })
    if not okGive then
      -- best effort rollback: refund
      if hasAccounts() then
        pcall(function()
          exports.gtnx_accounts:AddMoney(ownerId, wallet, l.lineTotal, 'shop_refund', { store=storeId, item=l.item })
        end)
      end
      return false, errGive
    end
  end

  DB.Execute([[
    INSERT INTO gtnx_economy_tx (owner_id, tx_type, amount, meta_json, created_at)
    VALUES (?, 'shop', ?, ?, UNIX_TIMESTAMP())
  ]], { ownerId, total, DB.jsonEncode({ store=storeId, wallet=wallet, lines=lines }) })

  audit('economy.shop.buy', { src=src, owner_id=ownerId, store=storeId, total=total, wallet=wallet })
  return true, { total=total, wallet=wallet, lines=lines }
end

-- Net endpoints
RegisterNetEvent('gtnx:economy:openShop', function(storeId)
  local src = source
  local payload, err = Shops.OpenPayload(src, storeId)
  if not payload then
    TriggerClientEvent('gtnx:economy:notify', src, 'Error: '..tostring(err), 'error')
    return
  end
  TriggerClientEvent('gtnx:economy:shopPayload', src, payload)
end)

RegisterNetEvent('gtnx:economy:buy', function(storeId, cart, reqId)
  local src = source
  local ok, dataOrErr = Shops.Purchase(src, storeId, cart)
  TriggerClientEvent('gtnx:economy:buyResp', src, reqId, ok==true, ok and dataOrErr or nil, ok and nil or dataOrErr)
end)
