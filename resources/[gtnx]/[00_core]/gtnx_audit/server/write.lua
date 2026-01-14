local Audit = {
  cfg = {
    flushIntervalMs = 750,     -- cada cuánto manda batch a DB
    maxBatchSize    = 80,      -- tamaño batch
    maxQueueSize    = 5000,    -- protección
    minLevel        = GTNX_AUDIT_LEVEL.INFO, -- default
  },
  queue = {},
  flushing = false,
}

local function nowIso()
  -- DB usa UTC; FiveM os.date es local del host, igual guardamos timestamp en SQL con NOW(3)
  return os.date('!%Y-%m-%dT%H:%M:%SZ')
end

local function safeJsonEncode(t)
  if t == nil then return '{}' end
  local ok, encoded = pcall(json.encode, t)
  if not ok then return '{}' end
  return encoded
end

local function getIdentifiers(src)
  local ids = { fivem = nil, license = nil, discord = nil, steam = nil, ip = nil }
  if not src then return ids end

  for _, v in ipairs(GetPlayerIdentifiers(src)) do
    if v:sub(1, 7) == 'license' then ids.license = v end
    if v:sub(1, 6) == 'fivem:' then ids.fivem = v end
    if v:sub(1, 8) == 'discord:' then ids.discord = v end
    if v:sub(1, 6) == 'steam:' then ids.steam = v end
  end

  -- IP: opcional (puede ser sensible). Si no querés, dejalo nil.
  ids.ip = GetPlayerEndpoint(src)

  return ids
end

local function clampLevel(level)
  if type(level) ~= 'number' then return GTNX_AUDIT_LEVEL.INFO end
  if level < 0 then return 0 end
  if level > 5 then return 5 end
  return level
end

local function push(item)
  if #Audit.queue >= Audit.cfg.maxQueueSize then
    -- si se llena, descartamos lo más viejo (mejor que crashear)
    table.remove(Audit.queue, 1)
  end
  Audit.queue[#Audit.queue + 1] = item
end

local function buildRow(ev)
  local actor = ev.actor or {}
  local target = ev.target or {}
  local meta = ev.meta or {}

  -- redacción profunda
  meta = GTNX_AUDIT_REDACT.deep(meta)

  return {
    level = clampLevel(ev.level),
    event = tostring(ev.event or 'unknown'),
    resource = tostring(ev.resource or GetCurrentResourceName()),
    actor_json = safeJsonEncode(actor),
    target_json = safeJsonEncode(target),
    meta_json = safeJsonEncode(meta),
  }
end

local function flushBatch()
  if Audit.flushing then return end
  if #Audit.queue == 0 then return end

  Audit.flushing = true

  local batchSize = math.min(#Audit.queue, Audit.cfg.maxBatchSize)
  local batch = {}
  for i = 1, batchSize do
    batch[#batch + 1] = table.remove(Audit.queue, 1)
  end

  -- INSERT bulk
  local values = {}
  local params = {}

  for i, ev in ipairs(batch) do
    local row = buildRow(ev)
    values[#values + 1] = "(NOW(3), ?, ?, ?, ?, ?, ?)"
    params[#params + 1] = row.level
    params[#params + 1] = row.event
    params[#params + 1] = row.resource
    params[#params + 1] = row.actor_json
    params[#params + 1] = row.target_json
    params[#params + 1] = row.meta_json
  end

  local sql = [[
    INSERT INTO gtnx_audit_log (ts, level, event, resource, actor, target, meta)
    VALUES ]] .. table.concat(values, ",") .. ";"

  exports.oxmysql:execute(sql, params, function()
    Audit.flushing = false
  end)
end

CreateThread(function()
  while true do
    Wait(Audit.cfg.flushIntervalMs)
    flushBatch()
  end
end)

-- API interna: log
function GTNX_AUDIT_LOG(level, event, src, target, meta, resourceName)
  level = clampLevel(level)

  if level < Audit.cfg.minLevel then
    return
  end

  local actor = {
    src = src,
    name = src and GetPlayerName(src) or nil,
    ids = src and getIdentifiers(src) or nil,
  }

  local targetObj = target or nil
  if type(target) == 'number' then
    targetObj = {
      src = target,
      name = GetPlayerName(target),
      ids = getIdentifiers(target),
    }
  end

  push({
    level = level,
    event = event,
    resource = resourceName,
    actor = actor,
    target = targetObj,
    meta = meta or {},
    at = nowIso(),
  })
end

-- Evento opcional para que otros resources lo llamen por trigger:
RegisterNetEvent('gtnx:audit:log', function(level, event, target, meta)
  local src = source
  GTNX_AUDIT_LOG(level, event, src, target, meta, GetInvokingResource() or 'unknown')
end)
