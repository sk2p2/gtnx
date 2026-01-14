GTNX_CODES_SRV = GTNX_CODES_SRV or {}
local DB = GTNX_CODES_SRV.DB

GTNX_CODES_SRV.Redeem = GTNX_CODES_SRV.Redeem or {}
local Redeem = GTNX_CODES_SRV.Redeem

local attempts = {} -- ownerId -> {tsStart, count}

local function dbg(msg)
  if GTNX_CODES.cfg.debug then
    print(('[gtnx_codes][redeem] %s'):format(tostring(msg)))
  end
end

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

local function normCode(code)
  code = tostring(code or '')
  if GTNX_CODES.cfg.normalize.stripSpaces then
    code = code:gsub('%s+', '')
  end
  if GTNX_CODES.cfg.normalize.upper then
    code = code:upper()
  end
  local minLen = GTNX_CODES.cfg.normalize.minLen or 4
  local maxLen = GTNX_CODES.cfg.normalize.maxLen or 32
  if #code < minLen or #code > maxLen then return nil, 'bad_len' end
  local pat = GTNX_CODES.cfg.normalize.allowedPattern or '^[A-Z0-9%-%_]+$'
  if not code:match(pat) then return nil, 'bad_chars' end
  return code
end

local function rateLimit(ownerId)
  local now = DB.NowUnix()
  local rl = GTNX_CODES.cfg.rateLimit
  local w = tonumber(rl.windowSec) or 12
  local m = tonumber(rl.maxAttempts) or 4
  attempts[ownerId] = attempts[ownerId] or { tsStart = now, count = 0 }
  local a = attempts[ownerId]
  if (now - a.tsStart) > w then
    a.tsStart = now
    a.count = 0
  end
  a.count = a.count + 1
  if a.count > m then
    return false, 'rate_limited'
  end
  return true
end

local function hasAccounts()
  return GetResourceState('gtnx_accounts') == 'started' and exports.gtnx_accounts ~= nil
end
local function hasVip()
  return GetResourceState('gtnx_vip') == 'started' and exports.gtnx_vip ~= nil
end
local function hasInv()
  return GetResourceState('gtnx_inventory') == 'started' and exports.gtnx_inventory ~= nil
end

local function applyReward(src, ownerId, codeRow)
  local kind = tostring(codeRow.kind or 'money')
  local payload = codeRow.payload or {}

  if kind == 'money' then
    if not hasAccounts() then return false, 'no_accounts' end
    local amount = math.floor(math.abs(tonumber(payload.amount) or 0))
    if amount < 1 or amount > 100_000_000 then return false, 'bad_amount' end
    exports.gtnx_accounts:EnsureDefaults(ownerId)
    local bal, err = exports.gtnx_accounts:AddMoney(ownerId, GTNX_CODES.cfg.reward.moneyWallet, amount, 'code_redeem', {
      code = codeRow.code, code_id = codeRow.id
    })
    if not bal then return false, err or 'money_fail' end
    return true

  elseif kind == 'vip' then
    if not hasVip() then return false, 'no_vip' end
    local tier = tostring(payload.tier or GTNX_CODES.cfg.reward.defaultVipTier or 'bronze')
    local days = math.floor(math.abs(tonumber(payload.days) or 30))
    if days < 1 then days = 1 end
    if days > 365 then days = 365 end
    local ok, err = exports.gtnx_vip:Grant(ownerId, tier, days, {
      reason='code_redeem', code=codeRow.code, code_id=codeRow.id
    })
    if not ok then return false, err or 'vip_fail' end
    return true

  elseif kind == 'item' then
    if not hasInv() then return false, 'no_inventory' end
    local item = tostring(payload.item or ''):lower()
    local qty = math.floor(math.abs(tonumber(payload.qty) or 1))
    if item == '' or not item:match('^[%w%:%._%-]+$') then return false, 'bad_item' end
    if qty < 1 then qty = 1 end
    if qty > 1000 then qty = 1000 end
    local ok = pcall(function()
      exports.gtnx_inventory:GiveItem(src, item, qty, { source='code', code=codeRow.code, code_id=codeRow.id })
    end)
    if not ok then return false, 'give_item_fail' end
    return true

  elseif kind == 'bundle' then
    if not GTNX_CODES.cfg.bundles.enabled then return false, 'bundle_disabled' end
    local rewards = payload.rewards
    if type(rewards) ~= 'table' then return false, 'bad_bundle' end
    if #rewards > (GTNX_CODES.cfg.bundles.maxRewards or 10) then return false, 'bundle_too_big' end

    for _, r in ipairs(rewards) do
      local tmp = {
        id = codeRow.id, code = codeRow.code,
        kind = r.kind,
        payload = r.payload or r
      }
      local ok, err = applyReward(src, ownerId, tmp)
      if not ok then return false, ('bundle_fail:%s'):format(tostring(err)) end
    end
    return true
  end

  return false, 'unknown_kind'
end

function Redeem.Try(src, codeInput)
  local ownerId = getOwnerIdFromSrc(src)
  local okRL, errRL = rateLimit(ownerId)
  if not okRL then
    return false, errRL
  end

  local code, nerr = normCode(codeInput)
  if not code then return false, nerr end

  local now = DB.NowUnix()

  local out = { ok=false }

  local ok, err = pcall(function()
    DB.Transaction(function(tx)
      local rows = tx.Query([[
        SELECT id, code, kind, payload_json, enabled, max_uses, uses, expires_at, once_per_owner
        FROM gtnx_codes
        WHERE code=?
        LIMIT 1
        FOR UPDATE
      ]], { code })

      if not rows or #rows == 0 then error('code_not_found') end

      local r = rows[1]
      local enabled = tonumber(r.enabled) == 1
      if not enabled then error('code_disabled') end

      local expiresAt = tonumber(r.expires_at) or 0
      if expiresAt > 0 and now > expiresAt then error('code_expired') end

      local maxUses = tonumber(r.max_uses) or 1
      local uses = tonumber(r.uses) or 0
      if maxUses > 0 and uses >= maxUses then error('code_used_up') end

      local oncePer = tonumber(r.once_per_owner) == 1
      if oncePer then
        local v = tx.Scalar('SELECT 1 FROM gtnx_codes_redeems WHERE code_id=? AND owner_id=? LIMIT 1', { r.id, ownerId })
        if v ~= nil then error('already_redeemed') end
      end

      local payload = DB.jsonDecode(r.payload_json) or {}

      -- Apply reward (can fail -> rollback)
      local okReward, errReward = applyReward(src, ownerId, {
        id = tonumber(r.id),
        code = r.code,
        kind = r.kind,
        payload = payload
      })
      if not okReward then error(errReward or 'reward_fail') end

      -- Mark redeem
      tx.Execute([[
        INSERT INTO gtnx_codes_redeems (code_id, owner_id, redeemed_at, meta_json)
        VALUES (?, ?, UNIX_TIMESTAMP(), ?)
      ]], { r.id, ownerId, DB.jsonEncode({ src=src, name=GetPlayerName(src) }) })

      tx.Execute('UPDATE gtnx_codes SET uses=uses+1, updated_at=UNIX_TIMESTAMP() WHERE id=?', { r.id })

      out = {
        ok = true,
        code = r.code,
        kind = r.kind
      }
    end)
  end)

  if not ok then
    audit('codes.redeem.fail', { owner_id=ownerId, src=src, code=tostring(codeInput), err=tostring(err) })
    return false, tostring(err)
  end

  audit('codes.redeem.ok', { owner_id=ownerId, src=src, code=out.code, kind=out.kind })
  return true, out
end

-- NUI endpoint
RegisterNetEvent('gtnx:codes:redeem', function(reqId, codeInput)
  local src = source
  local ok, dataOrErr = Redeem.Try(src, codeInput)
  TriggerClientEvent('gtnx:codes:resp', src, reqId, ok==true, ok and dataOrErr or nil, ok and nil or dataOrErr)
end)

dbg('loaded')
