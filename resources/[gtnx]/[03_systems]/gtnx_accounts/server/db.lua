GTNX_ACCOUNTS_SRV = GTNX_ACCOUNTS_SRV or {}
GTNX_ACCOUNTS_SRV.DB = GTNX_ACCOUNTS_SRV.DB or {}

local DB = GTNX_ACCOUNTS_SRV.DB

local function dbg(msg)
  if GTNX_ACCOUNTS.cfg.debug then
    print(('[gtnx_accounts][db] %s'):format(tostring(msg)))
  end
end

local function hasRes(name)
  return GetResourceState(name) == 'started'
end

local function jsonEncode(v)
  return json.encode(v)
end

local function jsonDecode(v)
  if v == nil then return nil end
  if v == '' then return nil end
  local ok, out = pcall(function() return json.decode(v) end)
  if ok then return out end
  return nil
end

DB.jsonEncode = jsonEncode
DB.jsonDecode = jsonDecode

-- Prefer gtnx_db, fallback to oxmysql
local function backend()
  if hasRes('gtnx_db') and exports.gtnx_db then
    return 'gtnx_db'
  end
  if hasRes('oxmysql') and exports.oxmysql then
    return 'oxmysql'
  end
  return nil
end

local function assertBackend()
  local b = backend()
  if not b then
    error('[gtnx_accounts] No DB backend found. Start gtnx_db or oxmysql.')
  end
  return b
end

-- Query: returns rows
function DB.Query(sql, params)
  local b = assertBackend()
  params = params or {}

  if b == 'gtnx_db' then
    return exports.gtnx_db:Query(sql, params)
  else
    local p = promise.new()
    exports.oxmysql:query(sql, params, function(rows) p:resolve(rows or {}) end)
    return Citizen.Await(p)
  end
end

-- Execute: returns affected rows
function DB.Execute(sql, params)
  local b = assertBackend()
  params = params or {}

  if b == 'gtnx_db' then
    return exports.gtnx_db:Execute(sql, params)
  else
    local p = promise.new()
    exports.oxmysql:update(sql, params, function(affected) p:resolve(affected or 0) end)
    return Citizen.Await(p)
  end
end

-- Scalar: returns single value
function DB.Scalar(sql, params)
  local b = assertBackend()
  params = params or {}

  if b == 'gtnx_db' then
    return exports.gtnx_db:Scalar(sql, params)
  else
    local p = promise.new()
    exports.oxmysql:scalar(sql, params, function(val) p:resolve(val) end)
    return Citizen.Await(p)
  end
end

-- Transaction: fn(DBTX) where DBTX supports Query/Execute/Scalar
function DB.Transaction(fn)
  local b = assertBackend()

  if b == 'gtnx_db' then
    return exports.gtnx_db:Transaction(fn)
  else
    -- oxmysql transaction wrapper: we emulate with START/COMMIT/ROLLBACK
    local ok, err
    DB.Execute('START TRANSACTION', {})
    ok, err = pcall(function()
      fn(DB)
    end)
    if ok then
      DB.Execute('COMMIT', {})
      return true
    else
      DB.Execute('ROLLBACK', {})
      error(err)
    end
  end
end

function DB.NowUnix()
  local v = DB.Scalar('SELECT UNIX_TIMESTAMP() as t', {})
  return tonumber(v) or os.time()
end

dbg('Backend=' .. tostring(backend()))
