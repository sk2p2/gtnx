GTNX_JOBS_SRV = GTNX_JOBS_SRV or {}
local R = GTNX_JOBS_SRV.Registry
local A = GTNX_JOBS_SRV.Assign
local T = GTNX_JOBS_SRV.Tasks

exports('GetJobs', function()
  return R.GetAll()
end)

exports('GetJob', function(jobId)
  return R.Get(jobId)
end)

exports('GetPlayerJob', function(src)
  local jobId, grade, isIn = A.GetCurrent(src)
  return { jobId=jobId, grade=grade, isClockedIn=(isIn==1) }
end)

exports('AssignJob', function(src, jobId, grade)
  return A.SetJob(src, jobId, grade or 0)
end)

exports('QuitJob', function(src)
  return A.Quit(src)
end)

exports('GetActiveTask', function(src)
  return T.GetActive(src)
end)
