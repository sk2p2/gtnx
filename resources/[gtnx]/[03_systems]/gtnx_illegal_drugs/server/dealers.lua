GTNX_DRUGS_SRV = GTNX_DRUGS_SRV or {}
local DB = GTNX_DRUGS_SRV.DB

GTNX_DRUGS_SRV.Dealers = GTNX_DRUGS_SRV.Dealers or {}
local Dealers = GTNX_DRUGS_SRV.Dealers

local function hasAccounts()
  return GetResourceState('gtnx_accounts') == 'started' and exports.gtnx_accounts ~= nil
end
local function hasInv()
  return GetResourceState('gtnx_inventory') == 'started' and exports.gtnx_inventory ~= nil
end

local function getOwnerIdFromSrc(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

local function walletName(currency)
  if currency == 'dirty' then return GTNX_DRUGS.cfg.payments.dirtyWallet end
  return GTNX_DRUGS.cfg.payments.cashWallet
end

function Dealers.Payload()
  return GTNX_DRUGS.cfg.dealers or {}
end

function Dealers.Buy(src, dealerId, item, qty)
  if not (GTNX_DRUGS.cfg.dealers and GTNX_DRUGS.cfg.dealers.enabled) then return false, 'disabled' end
  if not hasAccounts() then return false, 'no_accounts' end
  if not hasInv() then return false, 'no_inventory' end

  dealerId = tostring(dealerId or '')
  item = tostring(item or ''):lower()
  qty = math.floor(math.abs(tonumber(qty) or 0))
  if dealerId == '' or item == '' or qty < 1 or qty > 50 then return false, 'bad_params' end

  local def
  for _, d in ipairs(GTNX_DRUGS.cfg.dealers.npcs or {}) do
    if d.id == dealerId then def = d break end
  end
  if not def then return false, 'dealer_not_found' end

  local stock
  for _, s in ipairs(def.stock or {}) do
    if tostring(s.item or ''):lower() == item then stock = s break end
  end
  if not stock then return false, 'item_not_sold' end

  local unit = math.floor(tonumber(stock.price) or 0)
  if unit <= 0 then return false, 'bad_price' end
  local total = unit * qty
  if total > 250000000 then return false, 'too_high' end

  local ownerId = getOwnerIdFromSrc(src)
  local wallet = walletName(stock.currency)

  exports.gtnx_accounts:EnsureDefaults(ownerId)
  local okPay, errPay = exports.gtnx_accounts:RemoveMoney(ownerId, wallet, total, 'dealer_buy', {
    dealerId=dealerId, item=item, qty=qty, unit=unit, total=total
  })
  if okPay == false then return false, errPay or 'no_money' end

  pcall(function()
    exports.gtnx_inventory:GiveItem(src, item, qty, { source='dealer', dealerId=dealerId, unit=unit })
  end)

  DB.Execute([[
    INSERT INTO gtnx_drugs_tx (owner_id, tx_type, amount, meta_json, created_at)
    VALUES (?, 'dealer_buy', ?, ?, UNIX_TIMESTAMP())
  ]], { ownerId, total, DB.jsonEncode({ dealerId=dealerId, item=item, qty=qty, unit=unit, wallet=wallet }) })

  audit('drugs.dealer.buy', { src=src, owner_id=ownerId, dealerId=dealerId, item=item, qty=qty, total=total })

  return true, { total=total }
end

RegisterNetEvent('gtnx:drugs:dealerBuy', function(dealerId, item, qty, reqId)
  local src = source
  local ok, dataOrErr = Dealers.Buy(src, dealerId, item, qty)
  TriggerClientEvent('gtnx:drugs:dealerBuyResp', src, reqId, ok==true, ok and dataOrErr or nil, ok and nil or dataOrErr)
end)
