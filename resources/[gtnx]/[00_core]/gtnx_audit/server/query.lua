local function safeNumber(v, def)
  v = tonumber(v)
  if not v then return def end
  return v
end

local function clamp(n, a, b)
  if n < a then return a end
  if n > b then return b end
  return n
end

local function makeWhere(filters, params)
  local where = { "1=1" }

  if filters then
    if filters.event and filters.event ~= '' then
      where[#where+1] = "event = ?"
      params[#params+1] = filters.event
    end

    if filters.resource and filters.resource ~= '' then
      where[#where+1] = "resource = ?"
      params[#params+1] = filters.resource
    end

    if filters.minLevel then
      where[#where+1] = "level >= ?"
      params[#params+1] = safeNumber(filters.minLevel, 0)
    end

    if filters.maxLevel then
      where[#where+1] = "level <= ?"
      params[#params+1] = safeNumber(filters.maxLevel, 5)
    end

    if filters.fromTs and filters.fromTs ~= '' then
      where[#where+1] = "ts >= ?"
      params[#params+1] = filters.fromTs
    end

    if filters.toTs and filters.toTs ~= '' then
      where[#where+1] = "ts <= ?"
      params[#params+1] = filters.toTs
    end

   
    if filters.actorId and filters.actorId ~= '' then
      where[#where+1] = "(JSON_SEARCH(actor, 'one', ?, NULL, '$.ids.*') IS NOT NULL)"
      params[#params+1] = filters.actorId
    end
  end

  return "WHERE " .. table.concat(where, " AND ")
end

function GTNX_AUDIT_QUERY(filters, page, pageSize)
  page = safeNumber(page, 1)
  pageSize = clamp(safeNumber(pageSize, 50), 1, 200)

  local offset = (page - 1) * pageSize

  local params = {}
  local whereSql = makeWhere(filters, params)

  local sql = ([
    SELECT id, ts, level, event, resource, actor, target, meta
    FROM gtnx_audit_log
    %s
    ORDER BY id DESC
    LIMIT %d OFFSET %d
  ]):format(whereSql, pageSize, offset)

  local rows = exports.oxmysql:query_async(sql, params)
  return rows or {}
end


if not exports.oxmysql.query_async then
  function exports.oxmysql:query_async(sql, params)
    local p = promise.new()
    exports.oxmysql:query(sql, params, function(res) p:resolve(res) end)
    return Citizen.Await(p)
  end
end

RegisterNetEvent('gtnx:audit:query', function(filters, page, pageSize, cbEvent)
  local src = source
  local data = GTNX_AUDIT_QUERY(filters, page, pageSize)

  if cbEvent and type(cbEvent) == 'string' then
    TriggerClientEvent(cbEvent, src, data)
  else
    TriggerClientEvent('gtnx:audit:query:result', src, data)
  end
end)
