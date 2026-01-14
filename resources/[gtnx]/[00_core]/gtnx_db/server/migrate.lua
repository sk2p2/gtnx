local RESOURCE = GetCurrentResourceName()

local function log(msg)
  print(('[gtnx_db][migrate] %s'):format(msg))
end

local function readFile(path)
  local content = LoadResourceFile(RESOURCE, path)
  if not content or content == '' then
    return nil, ('No se pudo leer %s'):format(path)
  end
  return content, nil
end

local function trim(s)
  return (s:gsub('^%s+', ''):gsub('%s+$', ''))
end

-- Split por ; pero ignorando líneas vacías
local function splitStatements(sql)
  local out = {}
  local buff = {}

  for line in sql:gmatch("[^\r\n]+") do
    local l = line
    -- remover comentarios "inline" muy básicos
    -- (si necesitás ; dentro de strings, lo manejamos más adelante, por ahora mantenemos simple)
    buff[#buff+1] = l
  end

  local full = table.concat(buff, "\n")
  for stmt in full:gmatch("([^;]+);") do
    local s = trim(stmt)
    if s ~= '' then
      out[#out+1] = s .. ';'
    end
  end
  return out
end

local function parseMigrations(raw)
  local migrations = {}
  local current = nil

  local function pushCurrent()
    if current and current.id and current.sql and current.sql ~= '' then
      migrations[#migrations+1] = current
    end
  end

  for line in raw:gmatch("[^\r\n]*\r?\n?") do
    if line == '' then break end

    local migId, migName = line:match("^%s*%-%-%s*@migration%s+(%S+)%s*(.*)$")
    if migId then
      pushCurrent()
      current = { id = migId, name = trim(migName or ''), lines = {} }
    else
      if current then
        current.lines[#current.lines+1] = line
      end
    end
  end

  pushCurrent()

  -- finalize
  for _, m in ipairs(migrations) do
    m.sql = table.concat(m.lines, "")
  end

  return migrations
end

local function ensureMigrationsTable()
  GTNX_DB.Execute([[
    CREATE TABLE IF NOT EXISTS gtnx_schema_migrations (
      id VARCHAR(32) NOT NULL,
      name VARCHAR(128) NULL,
      applied_at DATETIME(3) NOT NULL,
      PRIMARY KEY (id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
  ]])
end

local function alreadyApplied()
  local rows = GTNX_DB.Query("SELECT id FROM gtnx_schema_migrations", {})
  local set = {}
  for _, r in ipairs(rows or {}) do
    set[r.id] = true
  end
  return set
end

local function applyMigration(m)
  log(('Applying %s %s'):format(m.id, m.name or ''))
  local statements = splitStatements(m.sql)

  for _, stmt in ipairs(statements) do
    GTNX_DB.Execute(stmt, {})
  end

  GTNX_DB.Execute(
    "INSERT INTO gtnx_schema_migrations (id, name, applied_at) VALUES (?, ?, NOW(3))",
    { m.id, m.name }
  )
end

AddEventHandler('gtnx:db:migrate:run', function()
  ensureMigrationsTable()

  local raw, err = readFile('data/migrations.sql')
  if not raw then
    log('WARN: ' .. tostring(err))
    return
  end

  local migrations = parseMigrations(raw)
  if #migrations == 0 then
    log('No migrations found.')
    return
  end

  local applied = alreadyApplied()

  local appliedCount = 0
  for _, m in ipairs(migrations) do
    if not applied[m.id] then
      applyMigration(m)
      appliedCount += 1
    end
  end

  log(('Done. Applied %d migrations.'):format(appliedCount))
end)
