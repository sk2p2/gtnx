GTNX_JOBS_SRV = GTNX_JOBS_SRV or {}
local DB = GTNX_JOBS_SRV.DB
local R = GTNX_JOBS_SRV.Registry
local A = GTNX_JOBS_SRV.Assign
local S = GTNX_JOBS_SRV.Stats
local W = GTNX_JOBS_SRV.Rewards

GTNX_JOBS_SRV.Tasks = GTNX_JOBS_SRV.Tasks or {}
local T = GTNX_JOBS_SRV.Tasks

local active = {}    -- ownerId -> taskState
local cooldown = {}  -- ownerId -> unix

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

local function randPick(list)
  if not list or #list == 0 then return nil end
  return list[math.random(1, #list)]
end

local function inCooldown(o)
  local now = DB.NowUnix()
  local cd = GTNX_JOBS.cfg.tasks.cooldownSec or 60
  return (now - (cooldown[o] or 0)) < cd
end

local function setCooldown(o) cooldown[o] = DB.NowUnix() end

function T.GetActive(src)
  local o = ownerId(src)
  return active[o]
end

function T.Start(src)
  if not GTNX_JOBS.cfg.tasks.enabled then return false, 'disabled' end
  local jobId, grade, isIn = A.GetCurrent(src)
  if not jobId then return false, 'no_job' end
  if isIn ~= 1 then return false, 'not_clocked' end

  local o = ownerId(src)
  if active[o] then return false, 'already_active' end
  if inCooldown(o) then return false, 'cooldown' end

  local job = R.Get(jobId)
  if not job or not job.tasks or #job.tasks == 0 then return false, 'no_tasks' end

  local def = randPick(job.tasks)
  if not def then return false, 'no_tasks' end

  local state = {
    jobId = jobId,
    taskId = def.id,
    type = def.type,
    label = def.label,
    startedAt = DB.NowUnix(),
    step = 1,
    steps = {},
    pay = 0,
    meta = {},
  }

  if def.type == 'delivery' then
    local p = randPick(def.points or {})
    state.steps = { { coords=p, label='Entrega', kind='reach' } }
    state.pay = math.floor(tonumber(def.basePay) or 2000)

  elseif def.type == 'collection' then
    local stops = def.stops or {}
    state.steps = {}
    for i=1,#stops do
      state.steps[#state.steps+1] = { coords=stops[i], label=('Parada %d'):format(i), kind='reach' }
    end
    state.pay = math.floor(tonumber(def.basePay) or 2500)

  elseif def.type == 'service' then
    local p = randPick(def.points or {})
    state.steps = { { coords=p, label='Servicio', kind='reach' } }
    state.pay = math.floor(tonumber(def.basePay) or 3200)

  else
    return false, 'bad_task_type'
  end

  state.expiresAt = state.startedAt + (GTNX_JOBS.cfg.tasks.stepTimeoutSec or 900)

  active[o] = state
  setCooldown(o)

  DB.Execute('INSERT INTO gtnx_jobs_tasklog (owner_id, job_id, task_id, status, meta_json, created_at) VALUES (?, ?, ?, ?, ?, UNIX_TIMESTAMP())',
    { o, jobId, def.id, 'start', DB.jsonEncode(state) })
  audit('jobs.task.start', { owner_id=o, jobId=jobId, taskId=def.id, type=def.type })

  return true, state
end

function T.ValidateStep(src, clientCoords)
  local o = ownerId(src)
  local st = active[o]
  if not st then return false, 'no_active' end

  local now = DB.NowUnix()
  if now > (st.expiresAt or 0) then
    active[o] = nil
    return false, 'expired'
  end

  local step = st.steps[st.step]
  if not step then return false, 'bad_step' end

  clientCoords = clientCoords or {}
  local cx, cy, cz = tonumber(clientCoords.x), tonumber(clientCoords.y), tonumber(clientCoords.z)
  if not cx or not cy or not cz then return false, 'bad_coords' end

  local dx = cx - step.coords.x
  local dy = cy - step.coords.y
  local dz = cz - step.coords.z
  local dist = math.sqrt(dx*dx + dy*dy + dz*dz)

  if dist > (GTNX_JOBS.cfg.tasks.maxDistanceToValidate or 8.0) then
    return false, 'too_far'
  end

  st.step = st.step + 1

  if st.step > #st.steps then
    -- FINISH
    local jobId = st.jobId
    local pay = st.pay or 0

    -- payout
    W.PayCash(src, jobId, pay, 'job_task', { taskId=st.taskId, type=st.type })

    -- xp
    if GTNX_JOBS.cfg.xp.enabled then
      W.AddXP(src, jobId, GTNX_JOBS.cfg.xp.perTask or 10)
    end

    S.AddTaskDone(o, jobId)

    DB.Execute('INSERT INTO gtnx_jobs_tasklog (owner_id, job_id, task_id, status, meta_json, created_at) VALUES (?, ?, ?, ?, ?, UNIX_TIMESTAMP())',
      { o, jobId, st.taskId, 'finish', DB.jsonEncode({ pay=pay }) })
    audit('jobs.task.finish', { owner_id=o, jobId=jobId, taskId=st.taskId, pay=pay })

    active[o] = nil
    return true, { finished=true, pay=pay }
  end

  return true, { finished=false, step=st.step, next=st.steps[st.step] }
end

RegisterNetEvent('gtnx:jobs:taskStart', function(reqId)
  local src = source
  local ok, dataOrErr = T.Start(src)
  TriggerClientEvent('gtnx:jobs:taskStartResp', src, reqId, ok==true, ok and dataOrErr or nil, ok and nil or dataOrErr)
end)

RegisterNetEvent('gtnx:jobs:taskValidate', function(coords, reqId)
  local src = source
  local ok, dataOrErr = T.ValidateStep(src, coords)
  TriggerClientEvent('gtnx:jobs:taskValidateResp', src, reqId, ok==true, ok and dataOrErr or nil, ok and nil or dataOrErr)
end)
