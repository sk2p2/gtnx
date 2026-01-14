GTNX_BM_SRV = GTNX_BM_SRV or {}
local DB = GTNX_BM_SRV.DB
local Risk = GTNX_BM_SRV.Risk

GTNX_BM_SRV.Market = GTNX_BM_SRV.Market or {}
local Market = GTNX_BM_SRV.Market

local rl = {} -- src -> {tsStart,count}

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

local function rateLimit(src)
  local now = DB.NowUnix()
  local cfg = GTNX_BM.cfg.rateLimit
  local w = tonumber(cfg.windowSec) or 10
  local m = tonumber(cfg.maxReq) or 16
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

local function hasPermRestricted(src)
  if src <= 0 then return true end
  if GetResourceState('gtnx_power') == 'started' and exports.gtnx_power and exports.gtnx_power.Has then
    local ok, allowed = pcall(function() return exports.gtnx_power:Has(src, GTNX_BM.cfg.perms.restricted) end)
    if ok then return allowed == true end
  end
  return IsPlayerAceAllowed(src, GTNX_BM.cfg.perms.restricted)
end

local function hasAccounts()
  return GetResourceState('gtnx_accounts') == 'started' and exports.gtnx_accounts ~= nil
end

local function hasInv()
  return GetResourceState('gtnx_inventory') == 'started' and exports.gtnx_inventory ~= nil
end

local function getCatalog()
  -- Optional future: gtnx_data could provide blackmarket catalog
  if GetResourceState('gtnx_data') == 'started' and exports.gtnx_data and exports.gtnx_data.GetBlackmarket then
    local ok, data = pcall(function() return exports.gtnx_data:GetBlackmarket() end)
    if ok and type(data) == 'table' then return data end
  end
  return GTNX_BM.cfg.catalog
end

local function getUnitPrice(itemDef)
  -- Prefer gtnx_economy pricing if exists
  local base = tonumber(itemDef.basePrice) or 0
  local mult = tonumber(GTNX_BM.cfg.market.priceMultiplier) or 1.0

  if GetResourceState('gtnx_economy') == 'started' and exports.gtnx_economy and exports.gtnx_economy.GetPrice then
    local ok, p = pcall(function() return exports.gtnx_economy:GetPrice(itemDef.item, 'blackmarket') end)
    if ok and tonumber(p) and tonumber(p) > 0 then
      return math.floor(tonumber(p) * mult)
    end
  end

  return math.floor(base * mult)
end

function Market.BuildPayload(src)
  local cat = getCatalog()
  local canR = hasPermRestricted(src)

  local itemsOut = {}
  for _, it in ipairs(cat.items or {}) do
    local item = tostring(it.item or ''):lower()
    if item ~= '' then
      if it.restricted and not canR then
        -- hide restricted
      else
        itemsOut[#itemsOut+1] = {
          item = item,
          label = it.label or item,
          category = it.category or 'misc',
          restricted = it.restricted == true,
          price = getUnitPrice(it),
        }
      end
    end
  end

  table.sort(itemsOut, function(a,b) return (a.category..a.label) < (b.category..b.label) end)

  return {
    title = GTNX_BM.cfg.ui.title or 'Black Market',
    categories = cat.categories or {},
    items = itemsOut,
    payment = { wallet = GTNX_BM.cfg.payments.dirtyWallet },
    heat = Risk.GetHeat(getOwnerIdFromSrc(src)),
  }
end

local function chargeDirty(ownerId, amount, meta)
  if not hasAccounts() then return false, 'no_accounts' end
  exports.gtnx_accounts:EnsureDefaults(ownerId)
  local ok, err = exports.gtnx_accounts:RemoveMoney(ownerId, GTNX_BM.cfg.payments.dirtyWallet, amount, 'blackmarket_buy', meta or {})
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

function Market.Purchase(src, cart)
  if not rateLimit(src) then return false, 'rate_limited' end
  if type(cart) ~= 'table' then return false, 'bad_cart' end
  if #cart > (GTNX_BM.cfg.market.maxCartItems or 18) then return false, 'cart_too_big' end

  local cat = getCatalog()
  local map = {}
  for _, it in ipairs(cat.items or {}) do
    local item = tostring(it.item or ''):lower()
    if item ~= '' then map[item] = it end
  end

  local ownerId = getOwnerIdFromSrc(src)
  local canR = hasPermRestricted(src)

  local total = 0
  local lines = {}

  for _, l in ipairs(cart) do
    local item = tostring(l.item or ''):lower()
    local qty = math.floor(math.abs(tonumber(l.qty) or 0))
    if item == '' or qty < 1 then return false, 'bad_line' end
    if qty > (GTNX_BM.cfg.market.maxQtyPerLine or 25) then return false, 'qty_too_high' end

    local def = map[item]
    if not def then return false, 'item_not_found' end
    if def.restricted and not canR then return false, 'restricted' end

    local unit = getUnitPrice(def)
    if unit <= 0 then return false, 'bad_price' end

    local lineTotal = unit * qty
    total = total + lineTotal
    if total > (GTNX_BM.cfg.market.maxTotal or 250000000) then return false, 'total_too_high' end

    lines[#lines+1] = { item=item, qty=qty, unit=unit, lineTotal=lineTotal }
  end

  if total <= 0 then return false, 'empty' end

  local okPay, errPay = chargeDirty(ownerId, total, { total=total, lines=lines })
  if not okPay then return false, errPay end

  for _, ln in ipairs(lines) do
    local okGive, errGive = giveItem(src, ln.item, ln.qty, { source='blackmarket', unit=ln.unit })
    if not okGive then
      -- best-effort refund dirty
      if hasAccounts() then
        pcall(function()
          exports.gtnx_accounts:AddMoney(ownerId, GTNX_BM.cfg.payments.dirtyWallet, ln.lineTotal, 'blackmarket_refund', { item=ln.item })
        end)
      end
      return false, errGive
    end
  end

  DB.Execute([[
    INSERT INTO gtnx_bm_tx (owner_id, tx_type, amount, meta_json, created_at)
    VALUES (?, 'buy', ?, ?, UNIX_TIMESTAMP())
  ]], { ownerId, total, DB.jsonEncode({ lines=lines }) })

  local alert, chance = Risk.Roll(src, 'buy', total, { total=total, lines=lines })
  audit('blackmarket.buy', { src=src, owner_id=ownerId, total=total, alert=alert, chance=chance })

  return true, { total=total, lines=lines, heat = Risk.GetHeat(ownerId), alert=alert, chance=chance }
end

-- Net
RegisterNetEvent('gtnx:blackmarket:open', function()
  local src = source
  local payload = Market.BuildPayload(src)
  TriggerClientEvent('gtnx:blackmarket:payload', src, payload)
end)

RegisterNetEvent('gtnx:blackmarket:buy', function(cart, reqId)
  local src = source
  local ok, dataOrErr = Market.Purchase(src, cart)
  TriggerClientEvent('gtnx:blackmarket:buyResp', src, reqId, ok==true, ok and dataOrErr or nil, ok and nil or dataOrErr)
end)
