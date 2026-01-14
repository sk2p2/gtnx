GTNX_CODES_SRV = GTNX_CODES_SRV or {}
GTNX_CODES_SRV.DB = GTNX_CODES_SRV.DB or {}
local DB = GTNX_CODES_SRV.DB

local function hasRes(name) return GetResourceState(name) == 'started' end

local function backend()
  if hasRes('gtnx_db') and exports.gtnx_db then return 'gtnx_db' end
  if hasRes('oxmysql') and exports.oxmysql then return 'oxmysql' end
  return nil
end

local function assertBackend()
  local b = backend()
  if not b then error('[gtnx_codes] No DB backend found (start gtnx_db or oxmysql).') end
  return b
end

local function jenc(v) return json.encode(v) end
local function jdec(v)
  if v == nil or v == '' then return nil end
  local ok, out = pcall(function() return json.decode(v) end)
  if ok then return out end
  return nil
end

DB.jsonEncode = jenc
DB.jsonDecode = jdec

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

function DB.Execute(sql, params)
  local b = assertBackend()
  params = params or {}
  if b == 'gtnx_db' then
    return exports.gtnx_db:Execute(sql, params)
  else
    local p = promise.new()
    exports.oxmysql:update(sql, params, function(aff) p:resolve(aff or 0) end)
    return Citizen.Await(p)
  end
end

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

function DB.Transaction(fn)
  local b = assertBackend()
  if b == 'gtnx_db' then
    return exports.gtnx_db:Transaction(fn)
  else
    DB.Execute('START TRANSACTION', {})
    local ok, err = pcall(function() fn(DB) end)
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
