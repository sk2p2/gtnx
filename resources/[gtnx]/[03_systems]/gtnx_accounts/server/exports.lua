GTNX_ACCOUNTS_SRV = GTNX_ACCOUNTS_SRV or {}
local Ledger = GTNX_ACCOUNTS_SRV.Ledger
local Txn = GTNX_ACCOUNTS_SRV.Txn
local Billing = GTNX_ACCOUNTS_SRV.Billing

-- Ledger / balances
exports('EnsureAccount', function(ownerId, wallet, initialBalance)
  return Ledger.EnsureAccount(ownerId, wallet, initialBalance)
end)

exports('EnsureDefaults', function(ownerId)
  return Txn.EnsureDefaults(ownerId)
end)

exports('GetBalance', function(ownerId, wallet)
  return Ledger.GetBalance(ownerId, wallet)
end)

exports('GetWallets', function(ownerId)
  return Ledger.GetWallets(ownerId)
end)

exports('GetStatement', function(ownerId, wallet, limit)
  return Ledger.GetStatement(ownerId, wallet, limit)
end)

-- Money ops
exports('AddMoney', function(ownerId, wallet, amount, reason, meta)
  return Txn.Apply(ownerId, wallet, math.abs(tonumber(amount) or 0), reason or 'add', meta or {})
end)

exports('RemoveMoney', function(ownerId, wallet, amount, reason, meta)
  return Txn.Apply(ownerId, wallet, -math.abs(tonumber(amount) or 0), reason or 'remove', meta or {})
end)

exports('Transfer', function(fromOwner, fromWallet, toOwner, toWallet, amount, reason, meta)
  return Txn.Transfer(fromOwner, fromWallet, toOwner, toWallet, amount, reason or 'transfer', meta or {})
end)

-- ATM helpers by src
exports('ATM_Deposit', function(src, amount)
  return Txn.DepositCashToBank(src, amount)
end)

exports('ATM_Withdraw', function(src, amount)
  return Txn.WithdrawBankToCash(src, amount)
end)

exports('ATM_TransferToOwner', function(src, toOwnerId, amount)
  return Txn.TransferBankToOwner(src, toOwnerId, amount)
end)

-- Billing
exports('CreateInvoice', function(issuerOwner, targetOwner, amount, reason, meta, dueHours)
  return Billing.CreateInvoice(issuerOwner, targetOwner, amount, reason, meta, dueHours)
end)

exports('ListInvoices', function(ownerId, status, limit)
  return Billing.ListInvoices(ownerId, status, limit)
end)

exports('GetInvoice', function(id)
  return Billing.GetInvoice(id)
end)

exports('PayInvoice', function(id, payerOwner, payWallet)
  return Billing.PayInvoice(id, payerOwner, payWallet)
end)

exports('CancelInvoice', function(id, issuerOwner)
  return Billing.CancelInvoice(id, issuerOwner)
end)
