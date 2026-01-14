local Collector = {
  cfg = {
    flushEveryMs = tonumber(GetConvar('gtnx:metricsFlushMs', '15000')) or 15000,
    maxQueue = tonumber(GetConvar('gtnx:metricsMaxQueue', '4000')) or 4000,
    maxHistSamples = tonumber(GetConvar('gtnx:metricsHistSamples', '250')) or 250,
    minFlushBatch = tonumber(GetConvar('gtnx:metricsMinFlushBatch', '20')) or 20,
    debug = (GetConvar('gtnx:metricsDebug', '0') == '1'),
  },

  -- in-memory store
  counters = {},  -- key -> {name, tags, value}
  gauges   = {},  -- key -> {name, tags, value}
  hists    = {},  -- key -> {name, tags, samples = {..}, sum, count, min, max}

  -- queue for DB
  flushQueue = {}, -- { ts, kind, name, tags_json, value, extra_json }
  flushing = false,

  -- cheap per-src spam guard
  srcBuckets = {},
}

local function log(msg)
  if Collector.cfg.debug then
    print('[gtnx_metrics] ' .. msg)
  end
end

local function nowMs() return GetGameTimer() end

local function safeJsonEncode(t)
  local ok, s = pcall(json.encode, t or {})
  if not ok then return '{}' end
  return s
end

local function bucketAllow(src, key, per10s)
  if not src or src <= 0 then return true end
  per10s = per10s or 50
  local cap = per10s
  local refillPerMs = per10s / 10000.0

  Collector.srcBuckets[src] = Collector.srcBuckets[src] or {}
  local b = Collector.srcBuckets[src][key] or { tokens = cap, last = nowMs() }
  Collector.srcBuckets[src][key] = b

  local t = nowMs()
  local dt = t - (b.last or t)
  if dt > 0 then
    b.tokens = math.min(cap, b.tokens + dt * refillPerMs)
    b.last = t
  end

  if b.tokens < 1 then return false end
  b.tokens = b.tokens - 1
  return true
end

AddEventHandler('playerDropped', function()
  Collector.srcBuckets[source] = nil
end)

local function clampQueue()
  if #Collector.flushQueue <= Collector.cfg.maxQueue then return end
  -- drop oldest
  local drop = #Collector.flushQueue - Collector.cfg.maxQueue
  for _=1, drop do
    table.remove(Collector.flushQueue, 1)
  end
end

local function queuePoint(kind, name, tags, value, extra)
  Collector.flushQueue[#Collector.flushQueue+1] = {
    kind = kind,
    name = name,
    tags = tags or {},
    value = value,
    extra = extra or {},
  }
  clampQueue()
end

local function ensureSchema()
  exports.oxmysql:execute([[
    CREATE TABLE IF NOT EXISTS gtnx_metrics_points (
      id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
      ts DATETIME(3) NOT NULL,
      kind VARCHAR(16) NOT NULL,
      name VARCHAR(96) NOT NULL,
      tags JSON NOT NULL,
      value DOUBLE NOT NULL,
      extra JSON NOT NULL,
      PRIMARY KEY (id),
      INDEX idx_ts (ts),
      INDEX idx_name (name),
      INDEX idx_kind (kind)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
  ]])
end

local function oxExecuteAsync(sql, params)
  local p = promise.new()
  exports.oxmysql:execute(sql, params or {}, function(res) p:resolve(res) end)
  return Citizen.Await(p)
end

local function percentile(sorted, p)
  if #sorted == 0 then return nil end
  local idx = math.floor((p/100) * (#sorted - 1) + 1)
  idx = math.max(1, math.min(#sorted, idx))
  return sorted[idx]
end

local function histSnapshot(h)
  local s = {}
  for i=1, #h.samples do s[i] = h.samples[i] end
  table.sort(s)

  return {
    count = h.count,
    sum = h.sum,
    min = h.min,
    max = h.max,
    p50 = percentile(s, 50),
    p95 = percentile(s, 95),
    p99 = percentile(s, 99),
    avg = (h.count > 0) and (h.sum / h.count) or nil,
  }
end

-- ===== Public API =====

function GTNX_METRICS_INC(name, by, tags, src)
  if src and not bucketAllow(src, 'metrics', 60) then return end

  by = tonumber(by) or 1
  local k = GTNX_METRICS.key(name, tags)

  local c = Collector.counters[k]
  if not c then
    c = { name = name, tags = tags or {}, value = 0 }
    Collector.counters[k] = c
  end
  c.value = (c.value or 0) + by
end

function GTNX_METRICS_GAUGE(name, value, tags, src)
  if src and not bucketAllow(src, 'metrics', 60) then return end

  value = tonumber(value) or 0
  local k = GTNX_METRICS.key(name, tags)

  local g = Collector.gauges[k]
  if not g then
    g = { name = name, tags = tags or {}, value = value }
    Collector.gauges[k] = g
  else
    g.value = value
  end
end

function GTNX_METRICS_OBSERVE(name, value, tags, src)
  if src and not bucketAllow(src, 'metrics', 60) then return end

  value = tonumber(value)
  if not value then return end

  local k = GTNX_METRICS.key(name, tags)
  local h = Collector.hists[k]
  if not h then
    h = { name = name, tags = tags or {}, samples = {}, sum = 0, count = 0, min = nil, max = nil }
    Collector.hists[k] = h
  end

  h.sum = h.sum + value
  h.count = h.count + 1
  h.min = (h.min == nil) and value or math.min(h.min, value)
  h.max = (h.max == nil) and value or math.max(h.max, value)

  h.samples[#h.samples+1] = value
  if #h.samples > Collector.cfg.maxHistSamples then
    table.remove(h.samples, 1) -- ring-ish
  end
end

-- ===== Snapshot =====
function GTNX_METRICS_SNAPSHOT()
  local out = { counters = {}, gauges = {}, hists = {} }

  for _, c in pairs(Collector.counters) do
    out.counters[#out.counters+1] = { name = c.name, tags = c.tags, value = c.value }
  end

  for _, g in pairs(Collector.gauges) do
    out.gauges[#out.gauges+1] = { name = g.name, tags = g.tags, value = g.value }
  end

  for _, h in pairs(Collector.hists) do
    out.hists[#out.hists+1] = { name = h.name, tags = h.tags, stats = histSnapshot(h) }
  end

  return out
end

-- ===== Flush to DB =====
local function flushToDB()
  if Collector.flushing then return end
  Collector.flushing = true

  -- convert current store -> points
  local points = {}

  for _, c in pairs(Collector.counters) do
    points[#points+1] = { kind='counter', name=c.name, tags=c.tags, value=c.value, extra={} }
    -- counters: reset each flush (interval counters)
    c.value = 0
  end

  for _, g in pairs(Collector.gauges) do
    points[#points+1] = { kind='gauge', name=g.name, tags=g.tags, value=g.value, extra={} }
  end

  for _, h in pairs(Collector.hists) do
    local stats = histSnapshot(h)
    points[#points+1] = {
      kind='hist',
      name=h.name,
      tags=h.tags,
      value=stats.avg or 0,
      extra=stats
    }
    -- reset hist each flush (deja samples vacíos para nuevo período)
    h.samples = {}
    h.sum, h.count, h.min, h.max = 0, 0, nil, nil
  end

  -- If little data, don't spam DB
  if #points < Collector.cfg.minFlushBatch then
    Collector.flushing = false
    return
  end

  local values = {}
  local params = {}

  for _, p in ipairs(points) do
    values[#values+1] = "(NOW(3), ?, ?, ?, ?, ?)"
    params[#params+1] = p.kind
    params[#params+1] = p.name
    params[#params+1] = safeJsonEncode(p.tags)
    params[#params+1] = tonumber(p.value) or 0
    params[#params+1] = safeJsonEncode(p.extra)
  end

  local sql = "INSERT INTO gtnx_metrics_points (ts, kind, name, tags, value, extra) VALUES " .. table.concat(values, ",") .. ";"
  local ok, err = pcall(function()
    oxExecuteAsync(sql, params)
  end)

  if not ok then
    print('[gtnx_metrics] ERROR flush db: ' .. tostring(err))
  end

  Collector.flushing = false
end

-- Ensure schema once
CreateThread(function()
  Wait(0)
  ensureSchema()
  log('schema ok')
end)

-- Periodic flush + base gauges
CreateThread(function()
  while true do
    Wait(5000)
    GTNX_METRICS_GAUGE('players.online', #GetPlayers(), { scope='server' })
    GTNX_METRICS_GAUGE('resources.started', #GetResources(), { scope='server' })
  end
end)

CreateThread(function()
  while true do
    Wait(Collector.cfg.flushEveryMs)
    flushToDB()
  end
end)

-- Query last points (simple) for panels
function GTNX_METRICS_QUERY_LAST(name, minutes, limit)
  minutes = tonumber(minutes) or 15
  limit = tonumber(limit) or 200
  if limit > 1000 then limit = 1000 end

  local p = promise.new()
  exports.oxmysql:query([[
    SELECT ts, kind, name, tags, value, extra
    FROM gtnx_metrics_points
    WHERE name = ?
      AND ts >= (NOW(3) - INTERVAL ? MINUTE)
    ORDER BY id DESC
    LIMIT ?
  ]], { name, minutes, limit }, function(res) p:resolve(res or {}) end)

  return Citizen.Await(p)
end

-- Event for UI panels
RegisterNetEvent('gtnx:metrics:snapshot', function(cbEvent)
  local src = source
  local snap = GTNX_METRICS_SNAPSHOT()
  if cbEvent and type(cbEvent) == 'string' then
    TriggerClientEvent(cbEvent, src, snap)
  else
    TriggerClientEvent('gtnx:metrics:snapshot:result', src, snap)
  end
end)

-- Console commands
RegisterCommand('gtnx_metrics_snapshot', function(src)
  if src ~= 0 then return end
  local snap = GTNX_METRICS_SNAPSHOT()
  print(json.encode(snap))
end, true)

RegisterCommand('gtnx_metrics_flush', function(src)
  if src ~= 0 then return end
  flushToDB()
  print('[gtnx_metrics] flushed')
end, true)
