GTNX_PWR = {
  roles = {},        -- roleId -> {role_id, level, inherits(table), caps(table), effectiveCaps(set)}
  users = {},        -- identifier -> {identifier, role_id, effectiveCaps(set), grants(set), expires(map)}
  srcMap = {},       -- src -> identifier
  ready = false,
  cfg = {
    debug = (GetConvar('gtnx:powerDebug', '0') == '1'),
    cacheTtlMs = tonumber(GetConvar('gtnx:powerCacheTtlMs', '600000')) or 600000, -- 10 min
  }
}

local function log(msg)
  if GTNX_PWR.cfg.debug then print('[gtnx_power] ' .. msg) end
end

local function oxQueryAsync(sql, params)
  local p = promise.new()
  exports.oxmysql:query(sql, params or {}, function(res) p:resolve(res or {}) end)
  return Citizen.Await(p)
end

local function oxExecAsync(sql, params)
  local p = promise.new()
  exports.oxmysql:execute(sql, params or {}, function(res) p:resolve(res) end)
  return Citizen.Await(p)
end

local function safeJsonDecode(s, fallback)
  if type(s) ~= 'string' or s == '' then return fallback end
  local ok, t = pcall(json.decode, s)
  if not ok then return fallback end
  return t
end

local function safeJsonEncode(t)
  local ok, s = pcall(json.encode, t or {})
  if not ok then return '{}' end
  return s
end

local function getIdentifiers(src)
  local ids = { license=nil, discord=nil, fivem=nil, steam=nil }
  for _, v in ipairs(GetPlayerIdentifiers(src)) do
    if v:sub(1,7) == 'license' then ids.license = v end
    if v:sub(1,8) == 'discord:' then ids.discord = v end
    if v:sub(1,6) == 'fivem:' then ids.fivem = v end
    if v:sub(1,6) == 'steam:' then ids.steam = v end
  end
  return ids
end

local function primaryIdentifier(src)
  -- Si existe gtnx_core, usamos su API (más consistente)
  if GetResourceState('gtnx_core') == 'started' and exports.gtnx_core and exports.gtnx_core.GetPrimaryIdentifier then
    local ok, id = pcall(function() return exports.gtnx_core:GetPrimaryIdentifier(src) end)
    if ok and id then return id end
  end

  local ids = getIdentifiers(src)
  return ids.license or ids.fivem or ids.discord or ids.steam
end

local function ensureSchema()
  oxExecAsync([[
    CREATE TABLE IF NOT EXISTS gtnx_power_roles (
      role_id VARCHAR(32) NOT NULL,
      level INT NOT NULL,
      inherits JSON NOT NULL,
      caps JSON NOT NULL,
      updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
      PRIMARY KEY (role_id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
  ]])

  oxExecAsync([[
    CREATE TABLE IF NOT EXISTS gtnx_power_users (
      identifier VARCHAR(64) NOT NULL,
      role_id VARCHAR(32) NOT NULL,
      flags JSON NOT NULL,
      updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
      created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
      PRIMARY KEY (identifier),
      INDEX idx_role (role_id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
  ]])

  oxExecAsync([[
    CREATE TABLE IF NOT EXISTS gtnx_power_grants (
      id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
      identifier VARCHAR(64) NOT NULL,
      cap VARCHAR(96) NOT NULL,
      granted_by VARCHAR(64) NULL,
      granted_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
      expires_at DATETIME(3) NULL,
      meta JSON NOT NULL,
      PRIMARY KEY (id),
      INDEX idx_identifier (identifier),
      INDEX idx_cap (cap),
      INDEX idx_expires (expires_at)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
  ]])
end

local function seedRolesIfEmpty()
  local rows = oxQueryAsync("SELECT role_id FROM gtnx_power_roles LIMIT 1", {})
  if rows and rows[1] then return end

  log('Seeding default roles...')
  for roleId, def in pairs(GTNX_POWER.DEFAULT_ROLES) do
    oxExecAsync(
      "INSERT INTO gtnx_power_roles (role_id, level, inherits, caps) VALUES (?, ?, ?, ?)",
      { roleId, def.level or 0, safeJsonEncode(def.inherits or {}), safeJsonEncode(def.caps or {}) }
    )
  end
end

local function computeRoleEffectiveCaps(roleId, visited)
  visited = visited or {}
  if visited[roleId] then return {} end
  visited[roleId] = true

  local role = GTNX_PWR.roles[roleId]
  if not role then return {} end

  local eff = {}
  for _, cap in ipairs(role.caps or {}) do eff[cap] = true end

  for _, parent in ipairs(role.inherits or {}) do
    local parentEff = computeRoleEffectiveCaps(parent, visited)
    for cap, _ in pairs(parentEff) do eff[cap] = true end
  end

  return eff
end

local function rebuildRolesCache()
  GTNX_PWR.roles = {}

  local rows = oxQueryAsync("SELECT role_id, level, inherits, caps FROM gtnx_power_roles", {})
  for _, r in ipairs(rows or {}) do
    local roleId = r.role_id
    GTNX_PWR.roles[roleId] = {
      role_id = roleId,
      level = tonumber(r.level) or 0,
      inherits = safeJsonDecode(r.inherits, {}) or {},
      caps = safeJsonDecode(r.caps, {}) or {},
      effectiveCaps = {},
    }
  end

  for roleId, _ in pairs(GTNX_PWR.roles) do
    GTNX_PWR.roles[roleId].effectiveCaps = computeRoleEffectiveCaps(roleId, {})
  end

  if not GTNX_PWR.roles['user'] then
    -- fallback absoluto
    GTNX_PWR.roles['user'] = { role_id='user', level=0, inherits={}, caps={}, effectiveCaps={} }
  end
end

local function loadUserFromDb(identifier)
  local row = oxQueryAsync("SELECT identifier, role_id, flags FROM gtnx_power_users WHERE identifier = ? LIMIT 1", { identifier })
  row = row and row[1] or nil

  if not row then
    -- create user default
    oxExecAsync("INSERT INTO gtnx_power_users (identifier, role_id, flags) VALUES (?, 'user', ?)", { identifier, '{}' })
    row = { identifier = identifier, role_id = 'user', flags = '{}' }
  end

  local roleId = tostring(row.role_id or 'user')
  if not GTNX_PWR.roles[roleId] then roleId = 'user' end

  local u = {
    identifier = identifier,
    role_id = roleId,
    flags = safeJsonDecode(row.flags, {}) or {},
    grants = {},     -- cap -> true
    expires = {},    -- cap -> expires_at (string)
    effectiveCaps = {},
    lastLoadMs = GetGameTimer(),
  }

  -- load grants (no expirados)
  local grants = oxQueryAsync([[
    SELECT cap, expires_at
    FROM gtnx_power_grants
    WHERE identifier = ?
      AND (expires_at IS NULL OR expires_at > NOW(3))
  ]], { identifier })

  for _, g in ipairs(grants or {}) do
    local cap = tostring(g.cap)
    u.grants[cap] = true
    if g.expires_at then u.expires[cap] = g.expires_at end
  end

  -- effective = roleEff + grants
  local eff = {}
  local role = GTNX_PWR.roles[roleId]
  if role and role.effectiveCaps then
    for cap, _ in pairs(role.effectiveCaps) do eff[cap] = true end
  end
  for cap, _ in pairs(u.grants) do eff[cap] = true end
  u.effectiveCaps = eff

  GTNX_PWR.users[identifier] = u
  return u
end

function GTNX_PWR.GetUser(identifier)
  if not identifier or identifier == '' then return nil end
  local u = GTNX_PWR.users[identifier]
  if u then
    -- refresh TTL
    if (GetGameTimer() - (u.lastLoadMs or 0)) > GTNX_PWR.cfg.cacheTtlMs then
      return loadUserFromDb(identifier)
    end
    return u
  end
  return loadUserFromDb(identifier)
end

function GTNX_PWR.MapSrc(src)
  local id = primaryIdentifier(src)
  if id then GTNX_PWR.srcMap[src] = id end
  return id
end

function GTNX_PWR.UnmapSrc(src)
  GTNX_PWR.srcMap[src] = nil
end

function GTNX_PWR.GetIdentifierFromSrc(src)
  return GTNX_PWR.srcMap[src] or primaryIdentifier(src)
end

function GTNX_PWR.RebuildEffective(identifier)
  local u = GTNX_PWR.users[identifier]
  if not u then return end
  local eff = {}
  local role = GTNX_PWR.roles[u.role_id]
  if role and role.effectiveCaps then
    for cap, _ in pairs(role.effectiveCaps) do eff[cap] = true end
  end
  for cap, _ in pairs(u.grants) do eff[cap] = true end
  u.effectiveCaps = eff
end

function GTNX_PWR.ReloadAll()
  rebuildRolesCache()
  -- reload users currently in cache
  for identifier, _ in pairs(GTNX_PWR.users) do
    loadUserFromDb(identifier)
  end
end

AddEventHandler('playerJoining', function()
  local src = source
  local identifier = GTNX_PWR.MapSrc(src)
  if identifier then
    GTNX_PWR.GetUser(identifier)
  end
end)

AddEventHandler('playerDropped', function()
  local src = source
  GTNX_PWR.UnmapSrc(src)
end)

CreateThread(function()
  Wait(0)
  ensureSchema()
  seedRolesIfEmpty()
  rebuildRolesCache()
  GTNX_PWR.ready = true
  print('[gtnx_power] started')
end)
