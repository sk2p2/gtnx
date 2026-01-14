GTNX_PROF = GTNX_PROF or {}

GTNX_PROF._timers = {}
GTNX_PROF._stats = {}

function GTNX_PROF.begin(name)
  GTNX_PROF._timers[name] = GetGameTimer()
end

function GTNX_PROF.finish(name)
  local start = GTNX_PROF._timers[name]
  if not start then return nil end
  local dt = GetGameTimer() - start
  GTNX_PROF._timers[name] = nil

  local s = GTNX_PROF._stats[name] or { count = 0, sum = 0, max = 0 }
  s.count = s.count + 1
  s.sum = s.sum + dt
  s.max = math.max(s.max, dt)
  GTNX_PROF._stats[name] = s
  return dt
end

function GTNX_PROF.snapshot()
  local out = {}
  for k, s in pairs(GTNX_PROF._stats) do
    out[#out+1] = {
      name = k,
      count = s.count,
      avgMs = (s.count > 0) and (s.sum / s.count) or 0,
      maxMs = s.max
    }
  end
  table.sort(out, function(a,b) return a.avgMs > b.avgMs end)
  return out
end

function GTNX_PROF.reset()
  GTNX_PROF._timers = {}
  GTNX_PROF._stats = {}
end
