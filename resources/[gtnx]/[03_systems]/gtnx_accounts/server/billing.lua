GTNX_ACCOUNTS_SRV = GTNX_ACCOUNTS_SRV or {}
local DB = GTNX_ACCOUNTS_SRV.DB
local Txn = GTNX_ACCOUNTS_SRV.Txn

GTNX_ACCOUNTS_SRV.Billing = GTNX_ACCOUNTS_SRV.Billing or {}
local Billing = GTNX_ACCOUNTS_SRV.Billing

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
  if a < 0 then a = 0 end
  return math.floor(a)
end

local function isValidId(s)
  return type(s) == 'string' and #s >= 3 and #s <= 128
end

function Billing.CreateInvoice(issuerOwner, targetOwner, amount, reason, meta, dueHours)
  if not isValidId(issuerOwner) or not isValidId(targetOwner) then return nil, 'bad_owner' end
  amount = clampAmount(amount)
  if amount < 1 then return nil, 'bad_amount' end

  dueHours = tonumber(dueHours) or GTNX_ACCOUNTS.cfg.invoice.dueHoursDefault
  if dueHours < 1 then dueHours = 1 end
  if dueHours > (24*30) then dueHours = (24*30) end -- max 30d

  meta = meta or {}
  reason = tostring(reason or 'invoice')

  local now = DB.NowUnix()
  local dueAt = now + math.floor(dueHours * 3600)

  DB.Execute([[
    INSERT INTO gtnx_invoices (issuer_owner, target_owner, amount, reason, meta_json, status, due_at, created_at, updated_at)
    VALUES (?, ?, ?, ?, ?, 'open', ?, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
  ]], { issuerOwner, targetOwner, amount, reason, DB.jsonEncode(meta), dueAt })

  local id = DB.Scalar('SELECT LAST_INSERT_ID()', {})
  id = tonumber(id)

  audit('accounts.invoice.create', { invoice_id=id, issuer=issuerOwner, target=targetOwner, amount=amount, reason=reason })
  return id
end

function Billing.GetInvoice(id)
  id = tonumber(id)
  if not id then return nil end
  local rows = DB.Query('SELECT * FROM gtnx_invoices WHERE id=? LIMIT 1', { id })
  if not rows or #rows == 0 then return nil end
  local r = rows[1]
  r.amount = tonumber(r.amount) or 0
  r.due_at = tonumber(r.due_at) or 0
  r.meta = DB.jsonDecode(r.meta_json) or {}
  r.meta_json = nil
  return r
end

function Billing.ListInvoices(ownerId, status, limit)
  limit = tonumber(limit) or 50
  if limit < 1 then limit = 1 end
  if limit > 200 then limit = 200 end

  local where = 'target_owner=?'
  local params = { ownerId }

  if status and status ~= '' then
    where = where .. ' AND status=?'
    params[#params+1] = status
  end
  params[#params+1] = limit

  local rows = DB.Query(([[
    SELECT id, issuer_owner, target_owner, amount, reason, status, due_at, created_at, updated_at
    FROM gtnx_invoices
    WHERE %s
    ORDER BY id DESC
    LIMIT ?
  ]]):format(where), params)

  for _, r in ipairs(rows) do
    r.amount = tonumber(r.amount) or 0
    r.due_at = tonumber(r.due_at) or 0
  end
  return rows
end

function Billing.CancelInvoice(id, issuerOwner)
  id = tonumber(id)
  if not id then return false, 'bad_id' end

  local inv = Billing.GetInvoice(id)
  if not inv then return false, 'not_found' end
  if inv.issuer_owner ~= issuerOwner then return false, 'not_issuer' end
  if inv.status ~= 'open' then return false, 'not_open' end

  DB.Execute('UPDATE gtnx_invoices SET status="cancelled", updated_at=UNIX_TIMESTAMP() WHERE id=?', { id })
  audit('accounts.invoice.cancel', { invoice_id=id, issuer=issuerOwner })
  return true
end

function Billing.PayInvoice(id, payerOwner, payWallet)
  id = tonumber(id)
  if not id then return false, 'bad_id' end
  if not isValidId(payerOwner) then return false, 'bad_owner' end
  payWallet = tostring(payWallet or 'bank')

  local inv = Billing.GetInvoice(id)
  if not inv then return false, 'not_found' end
  if inv.target_owner ~= payerOwner then return false, 'not_target' end
  if inv.status ~= 'open' then return false, 'not_open' end

  Txn.EnsureDefaults(inv.issuer_owner)
  Txn.EnsureDefaults(inv.target_owner)

  local now = DB.NowUnix()
  local overdue = (inv.due_at or 0) > 0 and now > inv.due_at

  -- Paga a issuer en bank, debita payer en payWallet
  local ok, err = pcall(function()
    local ok2, e2 = Txn.Transfer(inv.target_owner, payWallet, inv.issuer_owner, 'bank', inv.amount, 'invoice_pay', {
      invoice_id = id,
      issuer_owner = inv.issuer_owner,
      target_owner = inv.target_owner,
      overdue = overdue
    })
    if not ok2 then error(e2) end

    DB.Execute([[
      UPDATE gtnx_invoices
      SET status='paid', paid_at=UNIX_TIMESTAMP(), updated_at=UNIX_TIMESTAMP()
      WHERE id=? AND status='open'
    ]], { id })
  end)

  if not ok then
    return false, tostring(err)
  end

  audit('accounts.invoice.paid', { invoice_id=id, payer=payerOwner, amount=inv.amount, wallet=payWallet, overdue=overdue })
  return true
end
