GTNX_ECO_SRV = GTNX_ECO_SRV or {}
local DB = GTNX_ECO_SRV.DB

GTNX_ECO_SRV.Paychecks = GTNX_ECO_SRV.Paychecks or {}
local Paychecks = GTNX_ECO_SRV.Paychecks

local lastHeartbeat = {} -- ownerId -> unix
local function getOwnerIdFromSrc(src)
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

local function getJobInfo(src)
  -- If gtnx_core exposes job info, use it; else fallback unemployed
  if GetResourceState('gtnx_core') == 'started' and exports.gtnx_core and exports.gtnx_core.GetJob then
    local ok, job = pcall(function() return exports.gtnx_core:GetJob(src) end)
    if ok and type(job) == 'table' then
      return tostring(job.name or 'unemployed'), tonumber(job.grade or 0) or 0
    end
  end
  return 'unemployed', 0
end

local function baseSalary(job)
  -- Prefer gtnx_data job table if exists
  if GetResourceState('gtnx_data') == 'started' and exports.gtnx_data and exports.gtnx_data.GetJobs then
    local ok, jobs = pcall(function() return exports.gtnx_data:GetJobs() end)
    if ok and type(jobs) == 'table' and jobs[job] and jobs[job].salary then
      return tonumber(jobs[job].salary) or 0
    end
  end
  return tonumber((GTNX_ECO.cfg.paychecks.jobBaseSalary or {})[job]) or 0
end

local function gradeMult(grade)
  return tonumber((GTNX_ECO.cfg.paychecks.gradeBonus or {})[grade]) or 1.0
end

local function applyTax(src, ownerId, amount)
  -- Optional: gtnx_tax hook
  if GetResourceState('gtnx_tax') == 'started' and exports.gtnx_tax and exports.gtnx_tax.WithholdIncome then
    local ok, net, withheld = pcall(function()
      return exports.gtnx_tax:WithholdIncome(ownerId, amount, { source='paycheck', src=src })
    end)
    if ok and tonumber(net) then
      return math.floor(net), math.floor(tonumber(withheld) or 0)
    end
  end
  return amount, 0
end

RegisterNetEvent('gtnx:economy:heartbeat', function()
  local src = source
  local ownerId = getOwnerIdFromSrc(src)
  lastHeartbeat[ownerId] = DB.NowUnix()
end)

function Paychecks.Give(src, reason)
  if not GTNX_ECO.cfg.paychecks.enabled then return false, 'disabled' end
  if not hasAccounts() then return false, 'no_accounts' end

  local ownerId = getOwnerIdFromSrc(src)
  local now = DB.NowUnix()

  if GTNX_ECO.cfg.paychecks.requireHeartbeat then
    local last = lastHeartbeat[ownerId] or 0
    if (now - last) > (GTNX_ECO.cfg.paychecks.heartbeatMaxAgeSec or 160) then
      return false, 'afk'
    end
  end

  local job, grade = getJobInfo(src)
  local base = baseSalary(job)
  local pay = math.floor(base * gradeMult(grade))

  local minPay = GTNX_ECO.cfg.paychecks.minPay or 0
  local maxPay = GTNX_ECO.cfg.paychecks.maxPay or 25000
  if pay < minPay then pay = minPay end
  if pay > maxPay then pay = maxPay end
  if pay <= 0 then return false, 'no_pay' end

  local net, withheld = applyTax(src, ownerId, pay)

  exports.gtnx_accounts:EnsureDefaults(ownerId)
  local ok, err = exports.gtnx_accounts:AddMoney(ownerId, GTNX_ECO.cfg.wallets.defaultPay, net, 'paycheck', {
    job=job, grade=grade, gross=pay, net=net, withheld=withheld, reason=reason or 'cycle'
  })
  if ok == false then return false, err or 'pay_fail' end

  DB.Execute([[
    INSERT INTO gtnx_economy_tx (owner_id, tx_type, amount, meta_json, created_at)
    VALUES (?, 'paycheck', ?, ?, UNIX_TIMESTAMP())
  ]], { ownerId, net, DB.jsonEncode({ job=job, grade=grade, gross=pay, net=net, withheld=withheld }) })

  audit('economy.paycheck', { src=src, owner_id=ownerId, job=job, grade=grade, net=net, withheld=withheld })
  return true, { net=net, gross=pay, withheld=withheld, job=job, grade=grade }
end

CreateThread(function()
  Wait(900)
  while true do
    local interval = (GTNX_ECO.cfg.paychecks.intervalMin or 25) * 60 * 1000
    Wait(interval)

    if GTNX_ECO.cfg.paychecks.enabled and hasAccounts() then
      for _, src in ipairs(GetPlayers()) do
        src = tonumber(src)
        if src then
          local ok, dataOrErr = Paychecks.Give(src, 'cycle')
          if ok then
            TriggerClientEvent('gtnx:economy:notify', src, ('Cobraste $%d de sueldo.'):format(dataOrErr.net), 'success')
          end
        end
      end
    end
  end
end)
