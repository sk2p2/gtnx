GTNX_BOOT = GTNX_BOOT or {}
GTNX_BOOT.checks = GTNX_BOOT.checks or {}
GTNX_BOOT.health = GTNX_BOOT.health or { ready=false, checks={}, lastRunAt=0 }

local function ts() return os.time() end
local function started(name) return GetResourceState(name) == 'started' end

local function log(level, msg, data)
  local p = ('[gtnx_bootstrap] [%s] %s'):format(level, msg)
  if GetResourceState('gtnx_utils') == 'started' and exports.gtnx_utils then
    pcall(function() exports.gtnx_utils:Log(level, msg, data or {}) end)
  else
    print(p)
    if data then
      local ok, j = pcall(function() return json.encode(data) end)
      if ok then print('[gtnx_bootstrap] data='..j) end
    end
  end
end

local function audit(ev, payload)
  if GetResourceState('gtnx_audit') ~= 'started' or not exports.gtnx_audit then return end
  pcall(function() exports.gtnx_audit:Write(ev, payload) end)
end

local function metric(name, v)
  if GetResourceState('gtnx_metrics') ~= 'started' or not exports.gtnx_metrics then return end
  pcall(function() exports.gtnx_metrics:Inc('bootstrap.'..name, v or 1) end)
end

local function addResult(key, ok, severity, message, meta)
  GTNX_BOOT.health.checks[key] = {
    ok = ok and true or false,
    severity = severity or (ok and 'ok' or 'warn'),
    message = tostring(message or ''),
    meta = meta or {},
    at = ts(),
  }
end

-- DB ping: gtnx_db preferido, oxmysql fallback
local function dbPing()
  if started('gtnx_db') and exports.gtnx_db then
    local ok, res = pcall(function() return exports.gtnx_db:Scalar('SELECT 1', {}) end)
    return ok and (tonumber(res) == 1), ok and res or 'gtnx_db_error'
  end
  if started('oxmysql') and exports.oxmysql then
    local p = promise.new()
    exports.oxmysql:scalar('SELECT 1', {}, function(v) p:resolve(v) end)
    local v = Citizen.Await(p)
    return tonumber(v) == 1, v
  end
  return false, 'no_db_backend'
end

-- Chequeos base (sin depender de cfg)
local function runBaseChecks()
  -- License key
  local key = GetConvar('sv_licenseKey', '')
  if key == '' then
    addResult('licenseKey', false, 'error', 'sv_licenseKey is empty.', {})
  else
    addResult('licenseKey', true, 'ok', 'sv_licenseKey present.', {})
  end

  -- Game build
  local build = GetConvarInt('sv_enforceGameBuild', 0)
  if build < 2800 then
    addResult('gameBuild', false, 'warn', 'sv_enforceGameBuild seems low.', { build=build })
  else
    addResult('gameBuild', true, 'ok', 'Game build enforced.', { build=build })
  end

  -- DB
  local okDb, info = dbPing()
  if okDb then
    addResult('dbPing', true, 'ok', 'Database reachable.', { result=info })
  else
    addResult('dbPing', false, 'error', 'Database NOT reachable.', { info=info })
  end

  -- Core deps presence (soft, no hard stop)
  local deps = { 'gtnx_utils','gtnx_core','gtnx_power','gtnx_audit','gtnx_metrics','gtnx_data' }
  local missing = {}
  for _, r in ipairs(deps) do
    if not started(r) then missing[#missing+1] = { resource=r, state=GetResourceState(r) } end
  end
  if #missing > 0 then
    addResult('coreDeps', false, 'warn', 'Some GTNX deps not started yet.', { missing=missing })
  else
    addResult('coreDeps', true, 'ok', 'Core deps started.', {})
  end

  -- voice hints
  local voiceNative = GetConvar('voice_useNativeAudio', '')
  if voiceNative == '' then
    addResult('voiceConvars', false, 'info', 'Voice convars not found (ok if you set elsewhere).', {})
  else
    addResult('voiceConvars', true, 'ok', 'Voice convars present.', { voice_useNativeAudio=voiceNative })
  end
end

-- Public: registrar chequeos extra desde otros resources
function GTNX_BOOT.RegisterCheck(key, fn)
  key = tostring(key or '')
  if key == '' or type(fn) ~= 'function' then return false end
  GTNX_BOOT.checks[key] = fn
  return true
end

-- Public: correr chequeos
function GTNX_BOOT.RunChecks()
  GTNX_BOOT.health.lastRunAt = ts()
  GTNX_BOOT.health.checks = {}
  runBaseChecks()

  -- Chequeos de otros módulos
  for key, fn in pairs(GTNX_BOOT.checks) do
    local ok, res = pcall(fn)
    if not ok then
      addResult(('ext:%s'):format(key), false, 'warn', 'External check crashed.', { err=res })
    else
      if type(res) == 'table' then
        addResult(('ext:%s'):format(key), res.ok ~= false, res.severity or (res.ok and 'ok' or 'warn'), res.message or key, res.meta or {})
      else
        addResult(('ext:%s'):format(key), res ~= false, (res ~= false) and 'ok' or 'warn', key, {})
      end
    end
  end

  -- Determinar ready: no errores "error"
  local ready = true
  for _, v in pairs(GTNX_BOOT.health.checks) do
    if v.ok == false and v.severity == 'error' then
      ready = false
      break
    end
  end
  GTNX_BOOT.health.ready = ready

  metric(ready and 'ready' or 'not_ready', 1)
  audit('bootstrap.checks', { ready=ready, checks=GTNX_BOOT.health.checks })

  if ready then
    log('INFO', 'Bootstrap READY.', {})
    TriggerEvent('gtnx:bootstrap:ready', GTNX_BOOT.health)
  else
    log('ERROR', 'Bootstrap NOT ready. Fix errors and restart/check.', { checks=GTNX_BOOT.health.checks })
    TriggerEvent('gtnx:bootstrap:notReady', GTNX_BOOT.health)
  end

  return ready, GTNX_BOOT.health
end

-- Auto-run
CreateThread(function()
  Wait(2500)
  GTNX_BOOT.RunChecks()
  -- Re-check suave a los 20s (por si oxmysql tarda)
  Wait(20000)
  GTNX_BOOT.RunChecks()
end)
