GTNX_ACCOUNTS_SRV = GTNX_ACCOUNTS_SRV or {}
local DB = GTNX_ACCOUNTS_SRV.DB
local Ledger = GTNX_ACCOUNTS_SRV.Ledger

GTNX_ACCOUNTS_SRV.Txn = GTNX_ACCOUNTS_SRV.Txn or {}
local Txn = GTNX_ACCOUNTS_SRV.Txn

local rate = {} -- src -> {windowStart,count}

local function dbg(msg)
  if GTNX_ACCOUNTS.cfg.debug then
    print(('[gtnx_accounts][txn] %s'):format(tostring(msg)))
  end
end

local function audit(event, payload)
  if not GTNX_ACCOUNTS.cfg.audit.enabled then return end
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function()
    exports.gtnx_audit:Write(event, payload)
  end)
end

local function clampAmount(a)
  a = tonumber(a) or 0
  local lim = GTNX_ACCOUNTS.cfg.limits.maxAbsAmount
  if a > lim then a = lim end
  if a < -lim then a = -lim end
  return a
end

local function isValidId(s)
  return type(s) == 'string' and #s >= 3 and #s <= 128
end

local function isValidWallet(s)
  if type(s) ~= 'string' then return false end
  if s == '' or #s > 48 then return false end
  return s:match('^[%w%:%._%-]+$') ~= nil
end

local function rateOk(src)
  if src <= 0 then return true end
  local now = os.time()
  local w = rate[src]
  if not w or (now - w.windowStart) >= 10 then
    rate[src] = { windowStart = now, count = 1 }
    return true
  end
  w.count = w.count + 1
  return w.count <= (GTNX_ACCOUNTS.cfg.rate.per10s or 10)
end

local function getOwnerIdFromSrc(src)
  -- Prefer license:, fallback to first identifier
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  local ids = GetPlayerIdentifiers(src)
  return ids[1]
end

-- ensures starting wallets if missing
function Txn.EnsureDefaults(ownerId)
  for w, v in pairs(GTNX_ACCOUNTS.cfg.starting) do
    Ledger.EnsureAccount(ownerId, w, v)
  end
end

-- Atomic delta on a wallet
-- returns (newBalance, err)
function Txn.Apply(ownerId, wallet, delta, reason, meta)
  if not isValidId(ownerId) then return nil, 'bad_owner' end
  if not isValidWallet(wallet) then return nil, 'bad_wallet' end

  delta = clampAmount(delta)
  if delta == 0 then return Ledger.GetBalance(ownerId, wallet) or 0 end

  local allowNeg = false
  if GTNX_ACCOUNTS.cfg.wallets[wallet] then
    allowNeg = GTNX_ACCOUNTS.cfg.wallets[wallet].allowNegative == true
  end

  local newBal

  DB.Transaction(function(tx)
    -- lock row
    local rows = tx.Query([[
      SELECT balance FROM gtnx_accounts
      WHERE owner_id=? AND wallet=?
      FOR UPDATE
    ]], { ownerId, wallet })

    if not rows or #rows == 0 then
      tx.Execute([[
        INSERT INTO gtnx_accounts (owner_id, wallet, balance, created_at, updated_at)
        VALUES (?, ?, 0, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
      ]], { ownerId, wallet })
      rows = { { balance = 0 } }
    end

    local bal = tonumber(rows[1].balance) or 0
    local nextBal = bal + delta

    if (not allowNeg) and nextBal < 0 then
      error('insufficient_funds')
    end

    tx.Execute([[
      UPDATE gtnx_accounts SET balance=?, updated_at=UNIX_TIMESTAMP()
      WHERE owner_id=? AND wallet=?
    ]], { nextBal, ownerId, wallet })

    Ledger._InsertRow(tx, ownerId, wallet, (delta >= 0 and 'in' or 'out'), math.abs(delta), nextBal, reason, meta)

    newBal = nextBal
  end)

  return newBal
end

-- Transfer between two accounts (owner/wallet -> owner/wallet)
-- returns true/false, err
function Txn.Transfer(fromOwner, fromWallet, toOwner, toWallet, amount, reason, meta)
  if not isValidId(fromOwner) or not isValidId(toOwner) then return false, 'bad_owner' end
  if not isValidWallet(fromWallet) or not isValidWallet(toWallet) then return false, 'bad_wallet' end

  amount = clampAmount(amount)
  amount = math.floor(math.abs(amount))
  if amount < (GTNX_ACCOUNTS.cfg.limits.minTransfer or 1) then
    return false, 'amount_too_small'
  end

  local fromAllowNeg = false
  if GTNX_ACCOUNTS.cfg.wallets[fromWallet] then
    fromAllowNeg = GTNX_ACCOUNTS.cfg.wallets[fromWallet].allowNegative == true
  end

  meta = meta or {}
  reason = tostring(reason or 'transfer')

  DB.Transaction(function(tx)
    -- lock both in stable order to avoid deadlocks
    local a1 = fromOwner .. '|' .. fromWallet
    local a2 = toOwner .. '|' .. toWallet
    local firstIsFrom = a1 <= a2

    local function lock(ownerId, wallet)
      local rows = tx.Query([[
        SELECT balance FROM gtnx_accounts
        WHERE owner_id=? AND wallet=?
        FOR UPDATE
      ]], { ownerId, wallet })
      if not rows or #rows == 0 then
        tx.Execute([[
          INSERT INTO gtnx_accounts (owner_id, wallet, balance, created_at, updated_at)
          VALUES (?, ?, 0, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
        ]], { ownerId, wallet })
        return 0
      end
      return tonumber(rows[1].balance) or 0
    end

    local fromBal, toBal
    if firstIsFrom then
      fromBal = lock(fromOwner, fromWallet)
      toBal = lock(toOwner, toWallet)
    else
      toBal = lock(toOwner, toWallet)
      fromBal = lock(fromOwner, fromWallet)
    end

    local nextFrom = fromBal - amount
    if (not fromAllowNeg) and nextFrom < 0 then
      error('insufficient_funds')
    end
    local nextTo = toBal + amount

    tx.Execute('UPDATE gtnx_accounts SET balance=?, updated_at=UNIX_TIMESTAMP() WHERE owner_id=? AND wallet=?', { nextFrom, fromOwner, fromWallet })
    tx.Execute('UPDATE gtnx_accounts SET balance=?, updated_at=UNIX_TIMESTAMP() WHERE owner_id=? AND wallet=?', { nextTo, toOwner, toWallet })

    Ledger._InsertRow(tx, fromOwner, fromWallet, 'out', amount, nextFrom, reason, {
      kind='transfer_out', to_owner=toOwner, to_wallet=toWallet, meta=meta
    })
    Ledger._InsertRow(tx, toOwner, toWallet, 'in', amount, nextTo, reason, {
      kind='transfer_in', from_owner=fromOwner, from_wallet=fromWallet, meta=meta
    })
  end)

  return true
end

-- Public helpers by src
function Txn.DepositCashToBank(src, amount)
  if not rateOk(src) then return false, 'rate_limited' end
  local owner = getOwnerIdFromSrc(src)
  Txn.EnsureDefaults(owner)
  amount = math.floor(math.abs(tonumber(amount) or 0))
  if amount < 1 then return false, 'bad_amount' end

  local ok, err = pcall(function()
    local ok2, e2 = Txn.Transfer(owner, 'cash', owner, 'bank', amount, 'atm_deposit', { src=src })
    if not ok2 then error(e2) end
  end)

  if not ok then
    return false, tostring(err)
  end

  audit('accounts.atm.deposit', { actor_src=src, owner_id=owner, amount=amount })
  TriggerClientEvent('gtnx:accounts:receipt', src, { kind='deposit', amount=amount })
  return true
end

function Txn.WithdrawBankToCash(src, amount)
  if not rateOk(src) then return false, 'rate_limited' end
  local owner = getOwnerIdFromSrc(src)
  Txn.EnsureDefaults(owner)
  amount = math.floor(math.abs(tonumber(amount) or 0))
  if amount < 1 then return false, 'bad_amount' end

  local ok, err = pcall(function()
    local ok2, e2 = Txn.Transfer(owner, 'bank', owner, 'cash', amount, 'atm_withdraw', { src=src })
    if not ok2 then error(e2) end
  end)

  if not ok then
    return false, tostring(err)
  end

  audit('accounts.atm.withdraw', { actor_src=src, owner_id=owner, amount=amount })
  TriggerClientEvent('gtnx:accounts:receipt', src, { kind='withdraw', amount=amount })
  return true
end

function Txn.TransferBankToOwner(src, toOwnerId, amount)
  if not rateOk(src) then return false, 'rate_limited' end
  local owner = getOwnerIdFromSrc(src)
  Txn.EnsureDefaults(owner)
  Txn.EnsureDefaults(toOwnerId)

  amount = math.floor(math.abs(tonumber(amount) or 0))
  if amount < 1 then return false, 'bad_amount' end
  if not isValidId(toOwnerId) then return false, 'bad_target' end
  if toOwnerId == owner then return false, 'same_target' end

  local ok, err = pcall(function()
    local ok2, e2 = Txn.Transfer(owner, 'bank', toOwnerId, 'bank', amount, 'player_transfer', { src=src })
    if not ok2 then error(e2) end
  end)

  if not ok then
    return false, tostring(err)
  end

  audit('accounts.transfer.player', { actor_src=src, from_owner=owner, to_owner=toOwnerId, amount=amount })
  TriggerClientEvent('gtnx:accounts:receipt', src, { kind='transfer_out', amount=amount })
  return true
end

-- ATM Events
RegisterNetEvent('gtnx:accounts:atmDeposit', function(amount)
  local src = source
  local ok, err = GTNX_ACCOUNTS_SRV.Txn.DepositCashToBank(src, amount)
  if not ok then
    TriggerClientEvent('gtnx:accounts:error', src, err)
  end
end)

RegisterNetEvent('gtnx:accounts:atmWithdraw', function(amount)
  local src = source
  local ok, err = GTNX_ACCOUNTS_SRV.Txn.WithdrawBankToCash(src, amount)
  if not ok then
    TriggerClientEvent('gtnx:accounts:error', src, err)
  end
end)

RegisterNetEvent('gtnx:accounts:atmTransfer', function(toOwnerId, amount)
  local src = source
  local ok, err = GTNX_ACCOUNTS_SRV.Txn.TransferBankToOwner(src, toOwnerId, amount)
  if not ok then
    TriggerClientEvent('gtnx:accounts:error', src, err)
  end
end)

-- Optional: sync balances on join (cash/bank)
AddEventHandler('playerJoining', function()
  local src = source
  local owner = nil
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then owner = id break end
  end
  if not owner then
    local ids = GetPlayerIdentifiers(src)
    owner = ids[1]
  end
  if not owner then return end

  GTNX_ACCOUNTS_SRV.Txn.EnsureDefaults(owner)
  local cash = GTNX_ACCOUNTS_SRV.Ledger.GetBalance(owner, 'cash') or 0
  local bank = GTNX_ACCOUNTS_SRV.Ledger.GetBalance(owner, 'bank') or 0
  TriggerClientEvent('gtnx:accounts:clientSync', src, { cash=cash, bank=bank })
end)

dbg('loaded')
