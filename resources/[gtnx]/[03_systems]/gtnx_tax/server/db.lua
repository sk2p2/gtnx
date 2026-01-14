GTNX_TAX_SRV = GTNX_TAX_SRV or {}
GTNX_TAX_SRV.DB = GTNX_TAX_SRV.DB or {}
local DB = GTNX_TAX_SRV.DB

local function hasRes(name) return GetResourceState(name) == 'started' end
local function backend()
  if hasRes('gtnx_db') and exports.gtnx_db then return 'gtnx_db' end
  if hasRes('oxmysql') and exports.oxmysql then return 'oxmysql' end
  return nil
end

local function assertBackend()
  local b = backend()
  if not b then error('[gtnx_tax] No DB backend found (start gtnx_db or oxmysql).') end
  return b
end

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

function DB.NowUnix()
  local v = DB.Scalar('SELECT UNIX_TIMESTAMP() as t', {})
  return tonumber(v) or os.time()
end

function DB.TodayYMD()
  local row = DB.Query("SELECT DATE_FORMAT(NOW(), '%Y-%m-%d') as d", {})[1]
  return row and row.d or os.date('%Y-%m-%d')
end
