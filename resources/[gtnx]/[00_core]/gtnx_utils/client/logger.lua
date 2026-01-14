GTNX_LOG = GTNX_LOG or {}

GTNX_LOG.level = { TRACE=0, DEBUG=1, INFO=2, WARN=3, ERROR=4 }
local LEVEL_NAME = { [0]='TRACE',[1]='DEBUG',[2]='INFO',[3]='WARN',[4]='ERROR' }

GTNX_LOG.cfg = {
  minLevel = tonumber(GetConvar('gtnx:clLogLevel', '2')) or 2,
}

local function emit(level, scope, msg, data)
  if level < GTNX_LOG.cfg.minLevel then return end
  scope = scope or 'client'
  msg = tostring(msg or '')

  local line = ('[%s][%s] %s'):format(LEVEL_NAME[level] or 'INFO', scope, msg)
  if data ~= nil then
    local ok, j = pcall(json.encode, data)
    if ok then line = line .. ' ' .. j end
  end
  print(line)
end

function GTNX_LOG.debug(scope, msg, data) emit(GTNX_LOG.level.DEBUG, scope, msg, data) end
function GTNX_LOG.info(scope, msg, data)  emit(GTNX_LOG.level.INFO, scope, msg, data) end
function GTNX_LOG.warn(scope, msg, data)  emit(GTNX_LOG.level.WARN, scope, msg, data) end
function GTNX_LOG.error(scope, msg, data) emit(GTNX_LOG.level.ERROR, scope, msg, data) end
