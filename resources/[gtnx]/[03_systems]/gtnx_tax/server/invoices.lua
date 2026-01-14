GTNX_TAX_SRV = GTNX_TAX_SRV or {}
local DB = GTNX_TAX_SRV.DB
local Treasury = GTNX_TAX_SRV.Treasury

GTNX_TAX_SRV.Invoices = GTNX_TAX_SRV.Invoices or {}
local I = GTNX_TAX_SRV.Invoices

local C = GTNX_TAX.cfg

local function metric(name, v)
  if GetResourceState('gtnx_metrics') ~= 'started' or not exports.gtnx_metrics then return end
  pcall(function() exports.gtnx_metrics:Inc('tax.'..name, v or 1) end)
end

local function audit(ev, payload)
  if GetResourceState('gtnx_audit') ~= 'started' or not exports.gtnx_audit then return end
  pcall(function() exports.gtnx_audit:Write(ev, payload) end)
end

function I.Create(ownerId, kind, refId, amount, breakdown, cycleKey, dueAt)
  amount = math.floor(tonumber(amount) or 0)
  if amount < (C.payment.minInvoice or 500) then return false, 'below_min' end

  local breakdownJson = json.encode(breakdown or {})
  DB.Execute([[
    INSERT INTO gtnx_tax_invoices
      (owner_id, kind, ref_id, amount, breakdown_json, status, cycle_key, due_at, created_at, updated_at)
    VALUES
      (?, ?, ?, ?, ?, 'open', ?, ?, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
  ]], { ownerId, tostring(kind), tostring(refId or ''), amount, breakdownJson, tostring(cycleKey or ''), tonumber(dueAt) })

  local id = DB.Scalar('SELECT LAST_INSERT_ID()', {})
  metric('invoice.create', 1)
  audit('tax.invoice.create', { id=id, owner_id=ownerId, kind=kind, ref_id=refId, amount=amount, due_at=dueAt })
  return true, tonumber(id)
end

function I.ListOpenByOwner(ownerId)
  return DB.Query([[
    SELECT id, kind, ref_id, amount, status, due_at, created_at
    FROM gtnx_tax_invoices
    WHERE owner_id=? AND status='open'
    ORDER BY due_at ASC
    LIMIT 200
  ]], { ownerId })
end

function I.Get(id)
  id = tonumber(id); if not id then return nil end
  return DB.Query('SELECT * FROM gtnx_tax_invoices WHERE id=? LIMIT 1', { id })[1]
end

function I.Pay(ownerId, invoiceId, method)
  invoiceId = tonumber(invoiceId); if not invoiceId then return false, 'bad_id' end
  method = tostring(method or 'cash')

  local inv = I.Get(invoiceId)
  if not inv then return false, 'not_found' end
  if inv.owner_id ~= ownerId then return false, 'no_access' end
  if inv.status ~= 'open' then return false, 'not_open' end

  -- Cobro: idealmente desde gtnx_accounts (bank). Si no, solo marca pagado.
  local paid = false
  if GetResourceState('gtnx_accounts') == 'started' and exports.gtnx_accounts then
    local ok, err = pcall(function()
      return exports.gtnx_accounts:DebitOwner(ownerId, inv.amount, { reason='tax', invoice=invoiceId, kind=inv.kind }, method)
    end)
    paid = ok and err ~= false
  else
    paid = true
  end

  if not paid then return false, 'payment_failed' end

  DB.Execute([[
    UPDATE gtnx_tax_invoices
    SET status='paid', paid_at=UNIX_TIMESTAMP(), updated_at=UNIX_TIMESTAMP()
    WHERE id=? AND status='open'
  ]], { invoiceId })

  DB.Execute([[
    INSERT INTO gtnx_tax_payments (invoice_id, owner_id, amount, method, created_at)
    VALUES (?, ?, ?, ?, UNIX_TIMESTAMP())
  ]], { invoiceId, ownerId, inv.amount, method })

  Treasury.Credit(inv.amount, { invoice=invoiceId, owner_id=ownerId, kind=inv.kind })

  metric('invoice.pay', 1)
  audit('tax.invoice.paid', { id=invoiceId, owner_id=ownerId, amount=inv.amount, method=method })
  return true
end

function I.MarkOverdue(id)
  DB.Execute([[
    UPDATE gtnx_tax_invoices
    SET status='overdue', updated_at=UNIX_TIMESTAMP()
    WHERE id=? AND status='open'
  ]], { tonumber(id) })
end
