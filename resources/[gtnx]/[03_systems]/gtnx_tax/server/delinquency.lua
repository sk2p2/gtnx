GTNX_TAX_SRV = GTNX_TAX_SRV or {}
local DB = GTNX_TAX_SRV.DB
local Invoices = GTNX_TAX_SRV.Invoices

GTNX_TAX_SRV.Delinquency = GTNX_TAX_SRV.Delinquency or {}
local D = GTNX_TAX_SRV.Delinquency

local C = GTNX_TAX.cfg

local function metric(name, v)
  if GetResourceState('gtnx_metrics') ~= 'started' or not exports.gtnx_metrics then return end
  pcall(function() exports.gtnx_metrics:Inc('tax.'..name, v or 1) end)
end

local function audit(ev, payload)
  if GetResourceState('gtnx_audit') ~= 'started' or not exports.gtnx_audit then return end
  pcall(function() exports.gtnx_audit:Write(ev, payload) end)
end

local function daysOverdue(dueAt)
  local now = DB.NowUnix()
  local diff = now - tonumber(dueAt or 0)
  if diff <= 0 then return 0 end
  return math.floor(diff / 86400)
end

function D.ProcessOverdue()
  if not C.delinquency.enable then return true, 0 end

  local now = DB.NowUnix()
  local grace = (C.payment.graceDays or 0) * 86400

  local rows = DB.Query([[
    SELECT id, owner_id, amount, due_at, status
    FROM gtnx_tax_invoices
    WHERE status='open' AND due_at < (? - ?)
    ORDER BY due_at ASC
    LIMIT 50000
  ]], { now, grace })

  local changed = 0

  for _, inv in ipairs(rows or {}) do
    local overdueDays = daysOverdue(inv.due_at) - (C.payment.graceDays or 0)
    if overdueDays < 1 then overdueDays = 1 end

    -- marcar overdue
    Invoices.MarkOverdue(inv.id)

    -- calcular monto con interés + penalidad
    local base = tonumber(inv.amount) or 0
    local mult = 1.0 + (overdueDays * (C.delinquency.dailyInterestRate or 0.0))
    local withInterest = math.floor(base * mult)
    local withFlat = withInterest + (overdueDays * (C.delinquency.dailyPenaltyFlat or 0))

    -- cap
    local cap = math.floor(base * (C.delinquency.maxMultiplier or 2.5))
    if withFlat > cap then withFlat = cap end

    DB.Execute([[
      INSERT INTO gtnx_tax_delinquency (invoice_id, owner_id, overdue_days, updated_amount, updated_at)
      VALUES (?, ?, ?, ?, UNIX_TIMESTAMP())
      ON DUPLICATE KEY UPDATE overdue_days=VALUES(overdue_days), updated_amount=VALUES(updated_amount), updated_at=UNIX_TIMESTAMP()
    ]], { inv.id, inv.owner_id, overdueDays, withFlat })

    changed = changed + 1
  end

  metric('delinquency.processed', changed)
  audit('tax.delinquency.process', { changed=changed })
  return true, changed
end

function D.GetUpdatedAmount(invoiceId)
  local row = DB.Query('SELECT updated_amount FROM gtnx_tax_delinquency WHERE invoice_id=? LIMIT 1', { tonumber(invoiceId) })[1]
  return row and tonumber(row.updated_amount) or nil
end

function D.IsOwnerDelinquent(ownerId)
  local row = DB.Query([[
    SELECT COUNT(*) as c
    FROM gtnx_tax_invoices i
    JOIN gtnx_tax_delinquency d ON d.invoice_id=i.id
    WHERE i.owner_id=? AND i.status IN ('open','overdue') AND d.overdue_days >= 1
  ]], { ownerId })[1]
  return (row and tonumber(row.c) or 0) > 0
end
