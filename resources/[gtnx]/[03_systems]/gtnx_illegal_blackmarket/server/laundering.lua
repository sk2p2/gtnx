GTNX_BM_SRV = GTNX_BM_SRV or {}
local DB = GTNX_BM_SRV.DB
local Risk = GTNX_BM_SRV.Risk

GTNX_BM_SRV.Launder = GTNX_BM_SRV.Launder or {}
local Launder = GTNX_BM_SRV.Launder

local cooldown = {} -- ownerId -> unix

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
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

local function inCooldown(ownerId)
  local now = DB.NowUnix()
  local cd = tonumber(GTNX_BM.cfg.laundering.cooldownSec) or 120
  local last = cooldown[ownerId] or 0
  return (now - last) < cd
end

local function setCooldown(ownerId)
  cooldown[ownerId] = DB.NowUnix()
end

local function randf(a,b)
  a = tonumber(a) or 0
  b = tonumber(b) or 0
  if b < a then a,b=b,a end
  return a + (math.random() * (b-a))
end

function Launder.Start(src, amount)
  if not GTNX_BM.cfg.laundering.enabled then return false, 'disabled' end
  if not hasAccounts() then return false, 'no_accounts' end

  local ownerId = getOwnerIdFromSrc(src)
  if inCooldown(ownerId) then return false, 'cooldown' end

  amount = math.floor(math.abs(tonumber(amount) or 0))
  local minA = GTNX_BM.cfg.laundering.minAmount or 5000
  local maxA = GTNX_BM.cfg.laundering.maxAmount or 2500000
  if amount < minA then return false, 'too_small' end
  if amount > maxA then return false, 'too_big' end

  exports.gtnx_accounts:EnsureDefaults(ownerId)
  local okPay, errPay = exports.gtnx_accounts:RemoveMoney(ownerId, GTNX_BM.cfg.payments.dirtyWallet, amount, 'launder_start', { amount=amount })
  if okPay == false then return false, errPay or 'no_money' end

  setCooldown(ownerId)

  local feePct = randf(GTNX_BM.cfg.laundering.feeMin or 0.08, GTNX_BM.cfg.laundering.feeMax or 0.18)
  local fee = math.floor(amount * feePct)
  local net = math.max(0, amount - fee)

  local delay = math.random(GTNX_BM.cfg.laundering.timeMinSec or 35, GTNX_BM.cfg.laundering.timeMaxSec or 95)

  local alert, chance = Risk.Roll(src, 'launder', amount, { amount=amount, fee=fee, net=net })
  audit('blackmarket.launder.start', { src=src, owner_id=ownerId, amount=amount, fee=fee, net=net, delay=delay, alert=alert, chance=chance })

  DB.Execute([[
    INSERT INTO gtnx_bm_tx (owner_id, tx_type, amount, meta_json, created_at)
    VALUES (?, 'launder_start', ?, ?, UNIX_TIMESTAMP())
  ]], { ownerId, amount, DB.jsonEncode({ fee=fee, net=net, delay=delay, alert=alert, chance=chance }) })

  CreateThread(function()
    Wait(delay * 1000)

    -- If player left, still process to owner (accounts)
    local failChance = 0.0
    failChance = failChance + (GTNX_BM.cfg.risk.baseLaunderChance or 0.04)
    failChance = failChance + ((amount / 100000.0) * (GTNX_BM.cfg.laundering.riskPer100k or 0.018))
    if failChance > 0.60 then failChance = 0.60 end

    local failed = (math.random() < failChance)

    if failed then
      DB.Execute([[
        INSERT INTO gtnx_bm_tx (owner_id, tx_type, amount, meta_json, created_at)
        VALUES (?, 'launder_fail', ?, ?, UNIX_TIMESTAMP())
      ]], { ownerId, amount, DB.jsonEncode({ reason='confiscated_in_game', failChance=failChance }) })

      audit('blackmarket.launder.fail', { owner_id=ownerId, amount=amount, failChance=failChance })

      if not GTNX_BM.cfg.laundering.confiscateOnFail then
        pcall(function()
          exports.gtnx_accounts:AddMoney(ownerId, GTNX_BM.cfg.payments.dirtyWallet, amount, 'launder_refund', { amount=amount })
        end)
      end

      if GetPlayerName(src) then
        TriggerClientEvent('gtnx:blackmarket:notify', src, 'Lavado falló (RP).', 'error')
      end
      return
    end

    -- Success
    pcall(function()
      exports.gtnx_accounts:AddMoney(ownerId, GTNX_BM.cfg.payments.cleanWallet, net, 'launder_success', { gross=amount, fee=fee, net=net })
    end)

    DB.Execute([[
      INSERT INTO gtnx_bm_tx (owner_id, tx_type, amount, meta_json, created_at)
      VALUES (?, 'launder_success', ?, ?, UNIX_TIMESTAMP())
    ]], { ownerId, net, DB.jsonEncode({ gross=amount, fee=fee, net=net, failChance=failChance }) })

    audit('blackmarket.launder.success', { owner_id=ownerId, gross=amount, fee=fee, net=net, failChance=failChance })

    if GetPlayerName(src) then
      TriggerClientEvent('gtnx:blackmarket:notify', src, ('Lavado completado: +$%d (banco)'):format(net), 'success')
    end
  end)

  return true, { amount=amount, fee=fee, net=net, seconds=delay, alert=alert, chance=chance }
end

RegisterNetEvent('gtnx:blackmarket:launder', function(amount, reqId)
  local src = source
  local ok, dataOrErr = Launder.Start(src, amount)
  TriggerClientEvent('gtnx:blackmarket:launderResp', src, reqId, ok==true, ok and dataOrErr or nil, ok and nil or dataOrErr)
end)
