GTNX_TAX_SRV = GTNX_TAX_SRV or {}
local Engine = GTNX_TAX_SRV.Engine
local Invoices = GTNX_TAX_SRV.Invoices
local Delinquency = GTNX_TAX_SRV.Delinquency

local function ownerIdFromSrc(src)
  return Engine.OwnerIdFromSrc(src)
end

-- Player API
exports('ListMyOpenInvoices', function(src)
  local oid = ownerIdFromSrc(src)
  return Engine.GetOpenInvoices(oid)
end)

exports('PayInvoice', function(src, invoiceId, method)
  local oid = ownerIdFromSrc(src)
  return Invoices.Pay(oid, invoiceId, method)
end)

exports('IsDelinquent', function(ownerId)
  return Delinquency.IsOwnerDelinquent(ownerId)
end)

exports('ForceOwnerCycle', function(ownerId)
  return Engine.EmitInvoicesForOwner(ownerId)
end)

exports('RunCycleNow', function()
  return Engine.EmitInvoicesForAllOwners()
end)
