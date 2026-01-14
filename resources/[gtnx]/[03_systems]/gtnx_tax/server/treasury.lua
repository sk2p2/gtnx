GTNX_TAX_SRV = GTNX_TAX_SRV or {}
local DB = GTNX_TAX_SRV.DB
GTNX_TAX_SRV.Treasury = GTNX_TAX_SRV.Treasury or {}
local T = GTNX_TAX_SRV.Treasury

local C = GTNX_TAX.cfg

local function audit(ev, payload)
  if GetResourceState('gtnx_audit') ~= 'started' or not exports.gtnx_audit then return end
  pcall(function() exports.gtnx_audit:Write(ev, payload) end)
end

function T.EnsureAccount()
  if GetResourceState('gtnx_accounts') ~= 'started' or not exports.gtnx_accounts then
    return false, 'gtnx_accounts_missing'
  end
  local ok, res = pcall(function()
    return exports.gtnx_accounts:EnsureAccount(C.treasury.accountName, C.treasury.label)
  end)
  if not ok then return false, 'ensure_failed' end
  return true, res
end

function T.Credit(amount, meta)
  if amount <= 0 then return true end
  local okA = T.EnsureAccount()
  if not okA then return false end

  local ok, err = pcall(function()
    exports.gtnx_accounts:Credit(C.treasury.accountName, amount, meta or { reason='tax' })
  end)
  if ok then
    audit('tax.treasury.credit', { amount=amount, meta=meta })
  end
  return ok, err
end
