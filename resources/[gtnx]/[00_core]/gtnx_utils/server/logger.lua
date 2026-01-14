GTNX_LOG = GTNX_LOG or {}

GTNX_LOG.level = {
  TRACE = 0, DEBUG = 1, INFO = 2, WARN = 3, ERROR = 4
}
local LEVEL_NAME = {
  [0]='TRACE',[1]='DEBUG',[2]='INFO',[3]='WARN',[4]='ERROR'
}

GTNX_LOG.cfg = {
  minLevel = tonumber(GetConvar('gtnx:logLevel', '2')) or 2,
  json = (GetConvar('gtnx:logJson', '0') == '1'),
  throttleMs = tonumber(GetConvar('gtnx:logThrottleMs', '0')) or 0,
}

local lastByKey = {}

local function allow(key)
  local t = GetGameTimer()
  local last = lastByKey[key] or 0
  if GTNX_LOG.cfg.throttleMs > 0 and (t - last) < GTNX_LOG.cfg.throttleMs then
    return false
  end
  lastByKey[key] = t
  return true
end

local function emit(level, scope, msg, data)
  if level < GTNX_LOG.cfg.minLevel then return end
  scope = scope or 'app'
  msg = tostring(msg or '')

  local line
  if GTNX_LOG.cfg.json then
    line = json.encode({
      ts = os.date('!%Y-%m-%dT%H:%M:%SZ'),
      level = LEVEL_NAME[level] or 'INFO',
      scope = scope,
      msg = msg,
      data = data
    })
  else
    line = ('[%s][%s] %s'):format(LEVEL_NAME[level] or 'INFO', scope, msg)
    if data ~= nil then
      line = line .. ' ' .. json.encode(data)
    end
  end

  print(line)
end

function GTNX_LOG.trace(scope, msg, data)
  local k = ('t:%s:%s'):format(scope or '', msg or '')
  if not allow(k) then return end
  emit(GTNX_LOG.level.TRACE, scope, msg, data)
end
function GTNX_LOG.debug(scope, msg, data)
  local k = ('d:%s:%s'):format(scope or '', msg or '')
  if not allow(k) then return end
  emit(GTNX_LOG.level.DEBUG, scope, msg, data)
end
function GTNX_LOG.info(scope, msg, data)
  emit(GTNX_LOG.level.INFO, scope, msg, data)
end
function GTNX_LOG.warn(scope, msg, data)
  emit(GTNX_LOG.level.WARN, scope, msg, data)
end
function GTNX_LOG.error(scope, msg, data)
  emit(GTNX_LOG.level.ERROR, scope, msg, data)
end
