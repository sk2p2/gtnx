local function oxExecAsync(sql, params)
  local p = promise.new()
  exports.oxmysql:execute(sql, params or {}, function(res) p:resolve(res) end)
  return Citizen.Await(p)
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

function GTNX_PWR.RevokeCap(actorSrc, identifierOrSrc, cap, meta)
  local identifier = normalizeIdentifier(identifierOrSrc)
  cap = normalizeCap(cap)
  if identifier == '' or cap == '' then return false, 'bad_args' end

  oxExecAsync("DELETE FROM gtnx_power_grants WHERE identifier = ? AND cap = ?", { identifier, cap })

  local u = GTNX_PWR.GetUser(identifier)
  u.grants[cap] = nil
  u.expires[cap] = nil
  GTNX_PWR.RebuildEffective(identifier)

  GTNX_PWR_AUDIT.Log('staff.power.revoke', actorSrc or 0, identifier, { cap = cap, meta = meta })

  return true
end

function GTNX_PWR.ResetToUser(actorSrc, identifierOrSrc, meta)
  local identifier = normalizeIdentifier(identifierOrSrc)
  if identifier == '' then return false, 'bad_args' end

  oxExecAsync("UPDATE gtnx_power_users SET role_id = 'user' WHERE identifier = ?", { identifier })
  oxExecAsync("DELETE FROM gtnx_power_grants WHERE identifier = ?", { identifier })

  local u = GTNX_PWR.GetUser(identifier)
  u.role_id = 'user'
  u.grants = {}
  u.expires = {}
  GTNX_PWR.RebuildEffective(identifier)

  GTNX_PWR_AUDIT.Log('staff.power.revoke', actorSrc or 0, identifier, { reset = true, meta = meta })

  return true
end
