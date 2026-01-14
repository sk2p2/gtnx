GTNX_TIME = GTNX_TIME or {}

function GTNX_TIME.nowMs()
  return GetGameTimer()
end

function GTNX_TIME.nowUnix()
  return os.time()
end

function GTNX_TIME.isoUtc()
  return os.date('!%Y-%m-%dT%H:%M:%SZ')
end

function GTNX_TIME.sleep(ms)
  Wait(ms)
end
