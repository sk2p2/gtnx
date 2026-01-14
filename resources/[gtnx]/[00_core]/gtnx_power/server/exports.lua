local function normalizeIdentifier(x)
  if type(x) == 'number' then
    return GTNX_PWR.GetIdentifierFromSrc(x)
  end
  return tostring(x or '')
end

-- ===== Core check =====
function GTNX_PWR.Has(srcOrIdentifier, cap)
  cap = tostring(cap or '')
  if cap == '' then return false end

  -- console/server allowed
  if type(srcOrIdentifier) == 'number' and srcOrIdentifier <= 0 then
    return true
  end

  local identifier = normalizeIdentifier(srcOrIdentifier)
  if identifier == '' then return false end

  local u = GTNX_PWR.GetUser(identifier)
  if not u or not u.effectiveCaps then return false end

  return u.effectiveCaps[cap] == true
end

function GTNX_PWR.GetRole(srcOrIdentifier)
  local identifier = normalizeIdentifier(srcOrIdentifier)
  if identifier == '' then return 'user' end
  local u = GTNX_PWR.GetUser(identifier)
  return u and u.role_id or 'user'
end

function GTNX_PWR.GetCaps(srcOrIdentifier)
  local identifier = normalizeIdentifier(srcOrIdentifier)
  if identifier == '' then return {} end
  local u = GTNX_PWR.GetUser(identifier)
  local out = {}
  if u and u.effectiveCaps then
    for cap, _ in pairs(u.effectiveCaps) do out[#out+1] = cap end
  end
  table.sort(out)
  return out
end

function GTNX_PWR.ListUser(srcOrIdentifier)
  local identifier = normalizeIdentifier(srcOrIdentifier)
  if identifier == '' then return nil end
  local u = GTNX_PWR.GetUser(identifier)
  if not u then return nil end

  local grants = {}
  for cap, _ in pairs(u.grants or {}) do
    grants[#grants+1] = { cap = cap, expires_at = u.expires and u.expires[cap] or nil }
  end
  table.sort(grants, function(a,b) return a.cap < b.cap end)

  return {
    identifier = u.identifier,
    role_id = u.role_id,
    grants = grants,
  }
end

-- ===== Exports =====
exports('Has', function(srcOrIdentifier, cap)
  return GTNX_PWR.Has(srcOrIdentifier, cap)
end)

exports('GetRole', function(srcOrIdentifier)
  return GTNX_PWR.GetRole(srcOrIdentifier)
end)

exports('GetCaps', function(srcOrIdentifier)
  return GTNX_PWR.GetCaps(srcOrIdentifier)
end)

exports('ListUser', function(srcOrIdentifier)
  return GTNX_PWR.ListUser(srcOrIdentifier)
end)

exports('Grant', function(actorSrc, identifierOrSrc, cap, expiresSeconds, meta)
  return GTNX_PWR.GrantCap(actorSrc, identifierOrSrc, cap, expiresSeconds, meta)
end)

exports('Revoke', function(actorSrc, identifierOrSrc, cap, meta)
  return GTNX_PWR.RevokeCap(actorSrc, identifierOrSrc, cap, meta)
end)

exports('SetRole', function(actorSrc, identifierOrSrc, roleId, meta)
  return GTNX_PWR.SetRole(actorSrc, identifierOrSrc, roleId, meta)
end)

exports('Reset', function(actorSrc, identifierOrSrc, meta)
  return GTNX_PWR.ResetToUser(actorSrc, identifierOrSrc, meta)
end)

exports('Reload', function()
  return GTNX_PWR.ReloadAll()
end)

-- ===== Console commands (para bootstrap inicial) =====
-- grant cap:
--   gtnx_power_grant <identifier|src> <cap> [expiresSeconds]
RegisterCommand('gtnx_power_grant', function(src, args)
  if src ~= 0 then return end
  local who = args[1]
  local cap = args[2]
  local exp = tonumber(args[3] or '0')
  local ok, err = GTNX_PWR.GrantCap(0, who, cap, exp, { via='console' })
  print(('[gtnx_power] grant => ok=%s err=%s'):format(tostring(ok), tostring(err)))
end, true)

-- revoke cap:
--   gtnx_power_revoke <identifier|src> <cap>
RegisterCommand('gtnx_power_revoke', function(src, args)
  if src ~= 0 then return end
  local who = args[1]
  local cap = args[2]
  local ok, err = GTNX_PWR.RevokeCap(0, who, cap, { via='console' })
  print(('[gtnx_power] revoke => ok=%s err=%s'):format(tostring(ok), tostring(err)))
end, true)

-- set role:
--   gtnx_power_role <identifier|src> <roleId>
RegisterCommand('gtnx_power_role', function(src, args)
  if src ~= 0 then return end
  local who = args[1]
  local roleId = args[2]
  local ok, err = GTNX_PWR.SetRole(0, who, roleId, { via='console' })
  print(('[gtnx_power] role => ok=%s err=%s'):format(tostring(ok), tostring(err)))
end, true)

-- reset user:
--   gtnx_power_reset <identifier|src>
RegisterCommand('gtnx_power_reset', function(src, args)
  if src ~= 0 then return end
  local who = args[1]
  local ok, err = GTNX_PWR.ResetToUser(0, who, { via='console' })
  print(('[gtnx_power] reset => ok=%s err=%s'):format(tostring(ok), tostring(err)))
end, true)

RegisterCommand('gtnx_power_reload', function(src)
  if src ~= 0 then return end
  GTNX_PWR.ReloadAll()
  print('[gtnx_power] reloaded')
end, true)
