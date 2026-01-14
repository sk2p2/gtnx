GTNX_JOBS_SRV = GTNX_JOBS_SRV or {}
GTNX_JOBS_SRV.Registry = GTNX_JOBS_SRV.Registry or {}
local R = GTNX_JOBS_SRV.Registry

local function pullFromData()
  if not GTNX_JOBS.cfg.preferDataResource then return nil end
  if GetResourceState('gtnx_data') ~= 'started' then return nil end
  if not exports.gtnx_data or not exports.gtnx_data.GetJobs then return nil end
  local ok, jobs = pcall(function() return exports.gtnx_data:GetJobs() end)
  if ok and type(jobs) == 'table' then return jobs end
  return nil
end

local function normalize(list)
  local out = {}
  for _, j in ipairs(list or {}) do
    if j.id and j.label then
      out[j.id] = {
        id = tostring(j.id),
        label = tostring(j.label),
        desc = tostring(j.desc or ''),
        icon = tostring(j.icon or '💼'),
        gradeMax = tonumber(j.gradeMax) or 3,
        clockPoints = j.clockPoints or {},
        tasks = j.tasks or {},
      }
    end
  end
  return out
end

R.jobs = normalize(GTNX_JOBS.cfg.fallbackJobs)

CreateThread(function()
  local dataJobs = pullFromData()
  if dataJobs then
    -- si gtnx_data devuelve lista, normalizamos; si devuelve mapa, intentamos convertirlo
    if (#dataJobs > 0) then
      R.jobs = normalize(dataJobs)
    else
      local tmp = {}
      for k,v in pairs(dataJobs) do
        v.id = v.id or k
        tmp[#tmp+1] = v
      end
      R.jobs = normalize(tmp)
    end
  end
end)

function R.GetAll()
  return R.jobs
end

function R.Get(jobId)
  jobId = tostring(jobId or '')
  return R.jobs[jobId]
end
