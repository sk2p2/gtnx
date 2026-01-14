local function dbg(msg)
  if GTNX_OWNER.cfg.debug then
    print('[gtnx_owner_panel] ' .. tostring(msg))
  end
end

local function hasOwner(src)
  if src <= 0 then return true end
  if exports.gtnx_power and exports.gtnx_power.Has then
    local ok, allowed = pcall(function()
      return exports.gtnx_power:Has(src, GTNX_OWNER.cfg.perms.owner)
    end)
    if ok then return allowed == true end
  end
  return IsPlayerAceAllowed(src, GTNX_OWNER.cfg.perms.owner)
end

RegisterNetEvent('gtnx:owner:requestOpen', function()
  local src = source
  if not hasOwner(src) then
    TriggerClientEvent('gtnx:hud:notify', src, { type='error', title='Owner', text='No tenés permisos.', ms=2500 })
    return
  end
  TriggerClientEvent('gtnx:owner:open', src)
end)

local function reply(src, action, ok, data, err)
  TriggerClientEvent('gtnx:owner:reply', src, {
    action = action,
    ok = ok == true,
    data = data,
    err = err
  })
end

RegisterNetEvent('gtnx:owner:call', function(body)
  local src = source
  if not hasOwner(src) then
    reply(src, 'auth', false, nil, 'forbidden')
    return
  end

  body = body or {}
  local action = tostring(body.action or '')
  local payload = body.payload or {}

  if action == '' then
    reply(src, action, false, nil, 'bad_action')
    return
  end

  -- Dispatch
  if action == GTNX_OWNER.actions.ENSURE_RESOURCE then
    return GTNX_OWNER_SRV.EnsureResource(src, payload, reply)
  elseif action == GTNX_OWNER.actions.STOP_RESOURCE then
    return GTNX_OWNER_SRV.StopResource(src, payload, reply)
  elseif action == GTNX_OWNER.actions.RESTART_RESOURCE then
    return GTNX_OWNER_SRV.RestartResource(src, payload, reply)
  elseif action == GTNX_OWNER.actions.REFRESH then
    return GTNX_OWNER_SRV.RefreshResources(src, payload, reply)
  elseif action == GTNX_OWNER.actions.RESTART_SERVER then
    return GTNX_OWNER_SRV.RestartServer(src, payload, reply)
  elseif action == GTNX_OWNER.actions.SET_ECON then
    return GTNX_OWNER_SRV.SetEconomy(src, payload, reply)
  elseif action == GTNX_OWNER.actions.SET_ROLE then
    return GTNX_OWNER_SRV.SetRole(src, payload, reply)
  elseif action == GTNX_OWNER.actions.GRANT_CAP then
    return GTNX_OWNER_SRV.GrantCap(src, payload, reply)
  elseif action == GTNX_OWNER.actions.REVOKE_CAP then
    return GTNX_OWNER_SRV.RevokeCap(src, payload, reply)
  else
    reply(src, action, false, nil, 'unknown_action')
  end
end)
