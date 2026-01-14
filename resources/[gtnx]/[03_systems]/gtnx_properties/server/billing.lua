GTNX_PROPERTIES_SRV = GTNX_PROPERTIES_SRV or {}
local DB = GTNX_PROPERTIES_SRV.DB
local Ownership = GTNX_PROPERTIES_SRV.Ownership

GTNX_PROPERTIES_SRV.Billing = GTNX_PROPERTIES_SRV.Billing or {}
local B = GTNX_PROPERTIES_SRV.Billing

local function ownerId(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

function B.CreateInvoice(propertyId, owner, amount, reason, dueAt)
  amount = tonumber(amount) or 0
  reason = tostring(reason or 'Invoice'):sub(1, 80)
  dueAt = tonumber(dueAt) or (DB.NowUnix() + 7*86400)

  DB.Execute([[
    INSERT INTO gtnx_property_invoices (property_id, owner_id, amount, reason, status, due_at, created_at)
    VALUES (?, ?, ?, ?, 'open', ?, UNIX_TIMESTAMP())
  ]], { propertyId, owner, amount, reason, dueAt })

  return true
end

function B.ListMine(owner)
  return DB.Query([[
    SELECT id, property_id, amount, reason, status, due_at, created_at
    FROM gtnx_property_invoices
    WHERE owner_id=?
    ORDER BY id DESC
    LIMIT 100
  ]], { owner })
end

function B.Pay(src, invoiceId)
  invoiceId = tonumber(invoiceId)
  if not invoiceId then return false, 'bad_id' end
  local oid = ownerId(src)

  local inv = DB.Query('SELECT * FROM gtnx_property_invoices WHERE id=? LIMIT 1', { invoiceId })[1]
  if not inv or inv.owner_id ~= oid then return false, 'not_found' end
  if inv.status ~= 'open' then return false, 'not_open' end

  -- TODO: cobrar con gtnx_accounts
  DB.Execute('UPDATE gtnx_property_invoices SET status="paid", paid_at=UNIX_TIMESTAMP() WHERE id=?', { invoiceId })
  return true
end
