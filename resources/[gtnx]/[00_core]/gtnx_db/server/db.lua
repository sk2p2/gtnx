GTNX_DB = {
  ready = false,
  onReady = {},
  cfg = {
    debug = (GetConvar('gtnx:dbDebug', '0') == '1'),
  }
}

local function log(msg)
  if GTNX_DB.cfg.debug then
    print('[gtnx_db] ' .. msg)
  end
end

-- Compat: si tu oxmysql no tiene *_async, los creamos
local function ensureAsyncHelpers()
  if exports.oxmysql.query_async and exports.oxmysql.execute_async then
    return
  end

  function exports.oxmysql:query_async(sql, params)
    local p = promise.new()
    exports.oxmysql:query(sql, params or {}, function(res) p:resolve(res) end)
    return Citizen.Await(p)
  end

  function exports.oxmysql:execute_async(sql, params)
    local p = promise.new()
    exports.oxmysql:execute(sql, params or {}, function(res) p:resolve(res) end)
    return Citizen.Await(p)
  end
end

ensureAsyncHelpers()

function GTNX_DB.IsReady()
  return GTNX_DB.ready == true
end

function GTNX_DB.WhenReady(fn)
  if GTNX_DB.ready then
    fn()
    return
  end
  GTNX_DB.onReady[#GTNX_DB.onReady + 1] = fn
end

local function setReady()
  GTNX_DB.ready = true
  for _, fn in ipairs(GTNX_DB.onReady) do
    pcall(fn)
  end
  GTNX_DB.onReady = {}
end

-- “Ping” DB simple
local function ping()
  local r = exports.oxmysql:query_async('SELECT 1 AS ok', {})
  return r and r[1] and r[1].ok == 1
end

CreateThread(function()
  Wait(0)

  -- espera a que oxmysql esté realmente listo
  local tries = 0
  while tries < 30 do
    tries += 1
    local ok = pcall(ping)
    if ok then
      log('oxmysql connected')
      break
    end
    Wait(1000)
  end

  -- correr migraciones
  local ok, err = pcall(function()
    TriggerEvent('gtnx:db:migrate:run')
  end)

  if not ok then
    print('[gtnx_db] ERROR running migrations: ' .. tostring(err))
  else
    setReady()
    print('[gtnx_db] ready')
  end
end)

-- helpers públicos
function GTNX_DB.Query(sql, params)
  return exports.oxmysql:query_async(sql, params or {})
end

function GTNX_DB.Execute(sql, params)
  return exports.oxmysql:execute_async(sql, params or {})
end

-- Conveniencia: devuelve primer row
function GTNX_DB.QueryOne(sql, params)
  local r = GTNX_DB.Query(sql, params)
  if r and r[1] then return r[1] end
  return nil
end

return GTNX_DB
