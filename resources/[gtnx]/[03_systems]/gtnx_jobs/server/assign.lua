GTNX_JOBS_SRV = GTNX_JOBS_SRV or {}
local DB = GTNX_JOBS_SRV.DB
local R = GTNX_JOBS_SRV.Registry
local S = GTNX_JOBS_SRV.Stats

GTNX_JOBS_SRV.Assign = GTNX_JOBS_SRV.Assign or {}
local A = GTNX_JOBS_SRV.Assign

local rl = {}
local function rateLimit(src)
  local now = DB.NowUnix()
  local cfg = GTNX_JOBS.cfg.rateLimit
  local w = tonumber(cfg.windowSec) or 10
  local m = tonumber(cfg.maxReq) or 22
  rl[src] = rl[src] or {ts=now,c=0}
  local a = rl[src]
  if (now - a.ts) > w then a.ts=now a.c=0 end
  a.c=a.c+1
  return a.c <= m
end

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

function A.GetCurrent(src)
  local o = ownerId(src)
  local row = DB.Query('SELECT job_id, grade, is_clocked_in FROM gtnx_jobs_state WHERE owner_id=?', { o })[1]
  if not row then
    DB.Execute('INSERT INTO gtnx_jobs_state (owner_id, job_id, grade, is_clocked_in, updated_at) VALUES (?, NULL, 0, 0, UNIX_TIMESTAMP())', { o })
    return nil, 0, 0
  end
  return row.job_id, tonumber(row.grade) or 0, tonumber(row.is_clocked_in) or 0
end

function A.SetJob(src, jobId, grade)
  if not rateLimit(src) then return false, 'rate_limited' end
  jobId = tostring(jobId or '')
  local job = R.Get(jobId)
  if not job then return false, 'job_not_found' end

  grade = math.floor(tonumber(grade) or 0)
  grade = math.max(0, math.min(job.gradeMax or 3, grade))

  local o = ownerId(src)
  DB.Execute([[
    INSERT INTO gtnx_jobs_state (owner_id, job_id, grade, is_clocked_in, updated_at)
    VALUES (?, ?, ?, 0, UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE job_id=VALUES(job_id), grade=VALUES(grade), is_clocked_in=0, updated_at=UNIX_TIMESTAMP()
  ]], { o, jobId, grade })

  S.Ensure(o, jobId)
  audit('jobs.assign', { owner_id=o, jobId=jobId, grade=grade })
  return true
end

function A.Quit(src)
  if not rateLimit(src) then return false, 'rate_limited' end
  local o = ownerId(src)
  DB.Execute('UPDATE gtnx_jobs_state SET job_id=NULL, grade=0, is_clocked_in=0, updated_at=UNIX_TIMESTAMP() WHERE owner_id=?', { o })
  audit('jobs.quit', { owner_id=o })
  return true
end

RegisterNetEvent('gtnx:jobs:apply', function(jobId, reqId)
  local src = source
  local ok, err = A.SetJob(src, jobId, 0)
  TriggerClientEvent('gtnx:jobs:resp', src, reqId, ok==true, ok and true or nil, ok and nil or err)
end)

RegisterNetEvent('gtnx:jobs:quit', function(reqId)
  local src = source
  local ok, err = A.Quit(src)
  TriggerClientEvent('gtnx:jobs:resp', src, reqId, ok==true, ok and true or nil, ok and nil or err)
end)

RegisterNetEvent('gtnx:jobs:uiOpen', function()
  local src = source
  local jobs = GTNX_JOBS_SRV.Registry.GetAll()
  local jobId, grade, isIn = GTNX_JOBS_SRV.Assign.GetCurrent(src)
  local activeTask = GTNX_JOBS_SRV.Tasks.GetActive(src)

  local stats = nil
  if jobId then
    stats = GTNX_JOBS_SRV.Stats.GetMy(src, jobId)
  end

  TriggerClientEvent('gtnx:jobs:uiData', src, {
    title = GTNX_JOBS.cfg.ui.title,
    jobs = jobs,
    me = { jobId=jobId, grade=grade, isClockedIn=(isIn==1) },
    activeTask = activeTask,
    stats = stats,
  })
end)


AddEventHandler('playerDropped', function()
  rl[source]=nil
end)
