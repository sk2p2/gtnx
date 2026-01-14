GTNX_ACCOUNTS_SRV = GTNX_ACCOUNTS_SRV or {}
local DB = GTNX_ACCOUNTS_SRV.DB

GTNX_ACCOUNTS_SRV.Ledger = GTNX_ACCOUNTS_SRV.Ledger or {}
local Ledger = GTNX_ACCOUNTS_SRV.Ledger

local function dbg(msg)
  if GTNX_ACCOUNTS.cfg.debug then
    print(('[gtnx_accounts][ledger] %s'):format(tostring(msg)))
  end
end

local function clampAmount(a)
  a = tonumber(a) or 0
  local lim = GTNX_ACCOUNTS.cfg.limits.maxAbsAmount
  if a > lim then a = lim end
  if a < -lim then a = -lim end
  return a
end

-- ownerId: string (license:/fivem:/discord:)
-- wallet: string (cash/bank/anything)
function Ledger.EnsureAccount(ownerId, wallet, initialBalance)
  initialBalance = clampAmount(initialBalance or 0)
  DB.Execute([[
    INSERT INTO gtnx_accounts (owner_id, wallet, balance, created_at, updated_at)
    VALUES (?, ?, ?, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE updated_at = UNIX_TIMESTAMP()
  ]], { ownerId, wallet, initialBalance })
end

function Ledger.GetBalance(ownerId, wallet)
  local bal = DB.Scalar('SELECT balance FROM gtnx_accounts WHERE owner_id=? AND wallet=? LIMIT 1', { ownerId, wallet })
  if bal == nil then return nil end
  return tonumber(bal) or 0
end

function Ledger.GetWallets(ownerId)
  local rows = DB.Query('SELECT wallet, balance FROM gtnx_accounts WHERE owner_id=?', { ownerId })
  local out = {}
  for _, r in ipairs(rows) do
    out[r.wallet] = tonumber(r.balance) or 0
  end
  return out
end

function Ledger.GetStatement(ownerId, wallet, limit)
  limit = tonumber(limit) or 50
  if limit < 1 then limit = 1 end
  if limit > 200 then limit = 200 end

  local rows = DB.Query([[
    SELECT id, owner_id, wallet, direction, amount, balance_after, reason, meta_json, created_at
    FROM gtnx_ledger
    WHERE owner_id=? AND wallet=?
    ORDER BY id DESC
    LIMIT ?
  ]], { ownerId, wallet, limit })

  for _, r in ipairs(rows) do
    r.amount = tonumber(r.amount) or 0
    r.balance_after = tonumber(r.balance_after) or 0
    r.meta = DB.jsonDecode(r.meta_json) or {}
    r.meta_json = nil
  end
  return rows
end

-- Internal insert ledger row
function Ledger._InsertRow(tx, ownerId, wallet, direction, amount, balanceAfter, reason, meta)
  meta = meta or {}
  reason = tostring(reason or 'txn')

  tx.Execute([[
    INSERT INTO gtnx_ledger (owner_id, wallet, direction, amount, balance_after, reason, meta_json, created_at)
    VALUES (?, ?, ?, ?, ?, ?, ?, UNIX_TIMESTAMP())
  ]], { ownerId, wallet, direction, amount, balanceAfter, reason, DB.jsonEncode(meta) })
end

dbg('loaded')
