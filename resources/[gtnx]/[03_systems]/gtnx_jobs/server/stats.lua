GTNX_JOBS_SRV = GTNX_JOBS_SRV or {}
local DB = GTNX_JOBS_SRV.DB

GTNX_JOBS_SRV.Stats = GTNX_JOBS_SRV.Stats or {}
local S = GTNX_JOBS_SRV.Stats

local function ownerId(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

function S.Ensure(owner, jobId)
  DB.Execute([[
    INSERT INTO gtnx_jobs_stats (owner_id, job_id, xp, tasks_done, minutes_clocked, money_earned, updated_at)
    VALUES (?, ?, 0, 0, 0, 0, UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE updated_at=UNIX_TIMESTAMP()
  ]], { owner, jobId })
end

function S.AddXP(owner, jobId, xp)
  xp = math.floor(tonumber(xp) or 0)
  if xp <= 0 then return end
  S.Ensure(owner, jobId)
  DB.Execute('UPDATE gtnx_jobs_stats SET xp = xp + ?, updated_at=UNIX_TIMESTAMP() WHERE owner_id=? AND job_id=?',
    { xp, owner, jobId })
end

function S.AddTaskDone(owner, jobId)
  S.Ensure(owner, jobId)
  DB.Execute('UPDATE gtnx_jobs_stats SET tasks_done = tasks_done + 1, updated_at=UNIX_TIMESTAMP() WHERE owner_id=? AND job_id=?',
    { owner, jobId })
end

function S.AddMinutes(owner, jobId, minutes)
  minutes = math.floor(tonumber(minutes) or 0)
  if minutes <= 0 then return end
  S.Ensure(owner, jobId)
  DB.Execute('UPDATE gtnx_jobs_stats SET minutes_clocked = minutes_clocked + ?, updated_at=UNIX_TIMESTAMP() WHERE owner_id=? AND job_id=?',
    { minutes, owner, jobId })
end

function S.AddMoney(owner, jobId, amount)
  amount = math.floor(tonumber(amount) or 0)
  if amount <= 0 then return end
  S.Ensure(owner, jobId)
  DB.Execute('UPDATE gtnx_jobs_stats SET money_earned = money_earned + ?, updated_at=UNIX_TIMESTAMP() WHERE owner_id=? AND job_id=?',
    { amount, owner, jobId })
end

function S.GetMy(src, jobId)
  local o = ownerId(src)
  local rows = DB.Query('SELECT * FROM gtnx_jobs_stats WHERE owner_id=? AND job_id=?', { o, jobId })
  return rows[1]
end

function S.Top(jobId, limit)
  limit = math.max(1, math.min(50, tonumber(limit) or 10))
  return DB.Query('SELECT owner_id, xp, tasks_done, minutes_clocked, money_earned FROM gtnx_jobs_stats WHERE job_id=? ORDER BY xp DESC LIMIT '..limit,
    { jobId })
end

exports('GetStats', function(src, jobId) return S.GetMy(src, jobId) end)
exports('GetTop', function(jobId, limit) return S.Top(jobId, limit) end)
