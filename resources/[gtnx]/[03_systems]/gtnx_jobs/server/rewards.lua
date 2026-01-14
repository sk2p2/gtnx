GTNX_JOBS_SRV = GTNX_JOBS_SRV or {}
local DB = GTNX_JOBS_SRV.DB
local S = GTNX_JOBS_SRV.Stats

GTNX_JOBS_SRV.Rewards = GTNX_JOBS_SRV.Rewards or {}
local W = GTNX_JOBS_SRV.Rewards

local function ownerId(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

local function hasAccounts()
  return GetResourceState('gtnx_accounts') == 'started' and exports.gtnx_accounts ~= nil
end
local function hasInv()
  return GetResourceState('gtnx_inventory') == 'started' and exports.gtnx_inventory ~= nil
end

function W.PayCash(src, jobId, amount, reason, meta)
  if not hasAccounts() then return false, 'no_accounts' end
  local o = ownerId(src)
  exports.gtnx_accounts:EnsureDefaults(o)
  exports.gtnx_accounts:AddMoney(o, 'cash', amount, reason or 'job_pay', meta or {})
  S.AddMoney(o, jobId, amount)
  audit('jobs.pay', { owner_id=o, jobId=jobId, amount=amount, reason=reason })
  return true
end

function W.GiveItem(src, item, qty, meta)
  if not hasInv() then return false, 'no_inventory' end
  return exports.gtnx_inventory:GiveItem(src, item, qty, meta or {})
end

function W.AddXP(src, jobId, xp)
  local o = ownerId(src)
  S.AddXP(o, jobId, xp)
end
