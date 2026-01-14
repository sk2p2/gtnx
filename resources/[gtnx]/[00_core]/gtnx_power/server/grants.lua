local function oxExecAsync(sql, params)
  local p = promise.new()
  exports.oxmysql:execute(sql, params or {}, function(res) p:resolve(res) end)
  return Citizen.Await(p)
end

local function now()
  return os.time()
end

local function normalizeIdentifier(x)
  if type(x) == 'number' then
    return GTNX_PWR.GetIdentifierFromSrc(x)
  end
  return tostring(x or '')
end

local function normalizeCap(cap)
  cap = tostring(cap or '')
  cap = cap:gsub('%s+', '')
  return cap
end

function GTNX_PWR.GrantCap(actorSrc, identifierOrSrc, cap, expiresSeconds, meta)
  local identifier = normalizeIdentifier(identifierOrSrc)
  cap = normalizeCap(cap)
  if identifier == '' or cap == '' then return false, 'bad_args' end

  local expiresAt = nil
  if expiresSeconds and tonumber(expiresSeconds) and tonumber(expiresSeconds) > 0 then
    expiresAt = os.date('!%Y-%m-%d %H:%M:%S', now() + tonumber(expiresSeconds))
  end

  local grantedBy = nil
  if actorSrc and actorSrc > 0 then
    grantedBy = GTNX_PWR.GetIdentifierFromSrc(actorSrc)
  end

  oxExecAsync([[
    INSERT INTO gtnx_power_grants (identifier, cap, granted_by, expires_at, meta)
    VALUES (?, ?, ?, ?, ?)
  ]], { identifier, cap, grantedBy, expiresAt, json.encode(meta or {}) })

  local u = GTNX_PWR.GetUser(identifier)
  u.grants[cap] = true
  if expiresAt then u.expires[cap] = expiresAt end
  GTNX_PWR.RebuildEffective(identifier)

  GTNX_PWR_AUDIT.Log('staff.power.grant', actorSrc or 0, identifier, { cap = cap, expiresAt = expiresAt, meta = meta })

  return true
end

function GTNX_PWR.SetRole(actorSrc, identifierOrSrc, roleId, meta)
  local identifier = normalizeIdentifier(identifierOrSrc)
  roleId = tostring(roleId or 'user')
  if identifier == '' then return false, 'bad_args' end
  if not GTNX_PWR.roles[roleId] then roleId = 'user' end

  oxExecAsync("UPDATE gtnx_power_users SET role_id = ?, flags = flags WHERE identifier = ?", { roleId, identifier })

  local u = GTNX_PWR.GetUser(identifier)
  u.role_id = roleId
  GTNX_PWR.RebuildEffective(identifier)

  GTNX_PWR_AUDIT.Log('staff.power.grant', actorSrc or 0, identifier, { role = roleId, meta = meta })

  return true
end
