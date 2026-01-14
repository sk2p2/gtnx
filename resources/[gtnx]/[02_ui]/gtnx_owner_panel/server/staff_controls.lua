GTNX_OWNER_SRV = GTNX_OWNER_SRV or {}

local function getPlayerRow(pid)
  local src = tonumber(pid)
  local name = GetPlayerName(src) or ('ID %d'):format(src)

  local role = 'user'
  local caps = {}

  if exports.gtnx_power and exports.gtnx_power.GetRole then
    local ok, r = pcall(function() return exports.gtnx_power:GetRole(src) end)
    if ok and r then role = r end
  end

  if exports.gtnx_power and exports.gtnx_power.GetCaps then
    local ok, c = pcall(function() return exports.gtnx_power:GetCaps(src) end)
    if ok and type(c) == 'table' then caps = c end
  end

  return { src = src, name = name, role = role, caps = caps }
end

function GTNX_OWNER_SRV.ListOnline()
  local out = {}
  for _, pid in ipairs(GetPlayers()) do
    out[#out+1] = getPlayerRow(pid)
  end
  table.sort(out, function(a,b) return a.src < b.src end)
  return out
end

function GTNX_OWNER_SRV.SetRole(src, payload, reply)
  local target = payload.target -- src o identifier
  local roleId = tostring(payload.roleId or 'user')

  if not exports.gtnx_power or not exports.gtnx_power.SetRole then
    return reply(src, GTNX_OWNER.actions.SET_ROLE, false, nil, 'gtnx_power_missing')
  end

  local ok, err = exports.gtnx_power:SetRole(src, target, roleId, { via='owner_panel' })
  if ok then
    reply(src, GTNX_OWNER.actions.SET_ROLE, true, { target=target, roleId=roleId })
  else
    reply(src, GTNX_OWNER.actions.SET_ROLE, false, nil, err or 'failed')
  end
end

function GTNX_OWNER_SRV.GrantCap(src, payload, reply)
  local target = payload.target
  local cap = tostring(payload.cap or '')
  local exp = tonumber(payload.expiresSeconds or 0)

  if not exports.gtnx_power or not exports.gtnx_power.Grant then
    return reply(src, GTNX_OWNER.actions.GRANT_CAP, false, nil, 'gtnx_power_missing')
  end

  local ok, err = exports.gtnx_power:Grant(src, target, cap, exp, { via='owner_panel' })
  if ok then
    reply(src, GTNX_OWNER.actions.GRANT_CAP, true, { target=target, cap=cap, expiresSeconds=exp })
  else
    reply(src, GTNX_OWNER.actions.GRANT_CAP, false, nil, err or 'failed')
  end
end

function GTNX_OWNER_SRV.RevokeCap(src, payload, reply)
  local target = payload.target
  local cap = tostring(payload.cap or '')

  if not exports.gtnx_power or not exports.gtnx_power.Revoke then
    return reply(src, GTNX_OWNER.actions.REVOKE_CAP, false, nil, 'gtnx_power_missing')
  end

  local ok, err = exports.gtnx_power:Revoke(src, target, cap, { via='owner_panel' })
  if ok then
    reply(src, GTNX_OWNER.actions.REVOKE_CAP, true, { target=target, cap=cap })
  else
    reply(src, GTNX_OWNER.actions.REVOKE_CAP, false, nil, err or 'failed')
  end
end
