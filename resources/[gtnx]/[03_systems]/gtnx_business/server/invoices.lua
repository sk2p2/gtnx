GTNX_BIZ_SRV = GTNX_BIZ_SRV or {}
local DB = GTNX_BIZ_SRV.DB
local Employees = GTNX_BIZ_SRV.Employees

local function getOwnerIdFromSrc(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  local ids = GetPlayerIdentifiers(src)
  return ids[1]
end

local function hasAccounts()
  return GetResourceState('gtnx_accounts') == 'started' and exports.gtnx_accounts ~= nil
end

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

function GTNX_BIZ_SRV_CreateInvoice(actorSrc, bizId, targetOwnerId, amount, reason)
  if not hasAccounts() then return nil, 'no_accounts' end
  local actorOwner = getOwnerIdFromSrc(actorSrc)
  if not Employees.CanManage(bizId, actorOwner) then
    return nil, 'no_perms'
  end

  amount = math.floor(math.abs(tonumber(amount) or 0))
  if amount < 1 or amount > 100_000_000 then return nil, 'bad_amount' end
  reason = tostring(reason or 'invoice')

  local invoiceId = exports.gtnx_accounts:CreateInvoice(
    (GTNX_BIZ.cfg.economy.businessWalletPrefix or 'society:biz:') .. tostring(bizId), -- issuer_owner
    targetOwnerId,
    amount,
    'biz_invoice:' .. reason,
    { biz_id=bizId, reason=reason, actor_src=actorSrc, actor_owner=actorOwner },
    72
  )

  if not invoiceId then return nil, 'create_failed' end
  audit('biz.invoice.create', { biz_id=bizId, invoice_id=invoiceId, actor_src=actorSrc, target_owner=targetOwnerId, amount=amount, reason=reason })
  return invoiceId
end
