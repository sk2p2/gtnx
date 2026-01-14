GTNX_JOBS_SRV = GTNX_JOBS_SRV or {}
local DB = GTNX_JOBS_SRV.DB
local R = GTNX_JOBS_SRV.Registry
local A = GTNX_JOBS_SRV.Assign
local S = GTNX_JOBS_SRV.Stats
local W = GTNX_JOBS_SRV.Rewards

GTNX_JOBS_SRV.Clock = GTNX_JOBS_SRV.Clock or {}
local C = GTNX_JOBS_SRV.Clock

local clockStart = {} -- ownerId -> unix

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

function C.ClockIn(src)
  local jobId, grade, isIn = A.GetCurrent(src)
  if not jobId then return false, 'no_job' end
  if isIn == 1 then return false, 'already_clocked' end

  local o = ownerId(src)
  DB.Execute('UPDATE gtnx_jobs_state SET is_clocked_in=1, updated_at=UNIX_TIMESTAMP() WHERE owner_id=?', { o })
  clockStart[o] = DB.NowUnix()
  audit('jobs.clockin', { owner_id=o, jobId=jobId })
  return true
end

function C.ClockOut(src)
  local jobId, grade, isIn = A.GetCurrent(src)
  if not jobId then return false, 'no_job' end
  if isIn ~= 1 then return false, 'not_clocked' end

  local o = ownerId(src)
  DB.Execute('UPDATE gtnx_jobs_state SET is_clocked_in=0, updated_at=UNIX_TIMESTAMP() WHERE owner_id=?', { o })

  local start = clockStart[o] or DB.NowUnix()
  local mins = math.max(0, math.floor((DB.NowUnix() - start) / 60))
  clockStart[o] = nil

  S.AddMinutes(o, jobId, mins)
  if GTNX_JOBS.cfg.xp.enabled and mins > 0 then
    S.AddXP(o, jobId, mins * (GTNX_JOBS.cfg.xp.perClockMinute or 1))
  end

  audit('jobs.clockout', { owner_id=o, jobId=jobId, minutes=mins })
  return true, { minutes=mins }
end

RegisterNetEvent('gtnx:jobs:clockIn', function(reqId)
  local src = source
  local ok, dataOrErr = C.ClockIn(src)
  TriggerClientEvent('gtnx:jobs:resp', src, reqId, ok==true, ok and (dataOrErr or true) or nil, ok and nil or dataOrErr)
end)

RegisterNetEvent('gtnx:jobs:clockOut', function(reqId)
  local src = source
  local ok, dataOrErr = C.ClockOut(src)
  TriggerClientEvent('gtnx:jobs:resp', src, reqId, ok==true, ok and dataOrErr or nil, ok and nil or dataOrErr)
end)

-- Payroll loop (solo si clocked-in)
CreateThread(function()
  Wait(2500)
  while true do
    Wait((GTNX_JOBS.cfg.payroll.baseIntervalMin or 25) * 60 * 1000)
    if not GTNX_JOBS.cfg.payroll.enabled then goto cont end

    local rows = DB.Query('SELECT owner_id, job_id, grade FROM gtnx_jobs_state WHERE is_clocked_in=1 AND job_id IS NOT NULL', {})
    for _, r in ipairs(rows) do
      local job = R.Get(r.job_id)
      if job then
        local base = 2200
        local grade = tonumber(r.grade) or 0
        local pay = base + (grade * 450)
        -- no src aquí; payroll lo hacemos como "deposito" por accounts (sin inv)
        if GetResourceState('gtnx_accounts') == 'started' and exports.gtnx_accounts then
          exports.gtnx_accounts:EnsureDefaults(r.owner_id)
          exports.gtnx_accounts:AddMoney(r.owner_id, 'cash', pay, 'payroll', { jobId=r.job_id, grade=grade })
          S.AddMoney(r.owner_id, r.job_id, pay)
          if GTNX_JOBS.cfg.xp.enabled then S.AddXP(r.owner_id, r.job_id, (GTNX_JOBS.cfg.xp.perTask or 10)) end
          audit('jobs.payroll', { owner_id=r.owner_id, jobId=r.job_id, amount=pay })
        end
      end
    end

    ::cont::
  end
end)
