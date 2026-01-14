GTNX_STAFFP_SRV = GTNX_STAFFP_SRV or {}

local function dbg(msg)
  if GTNX_STAFFP.cfg.debug then
    print('[gtnx_staff_panel] ' .. tostring(msg))
  end
end

local function hasCap(src, cap)
  if src <= 0 then return true end
  if exports.gtnx_power and exports.gtnx_power.Has then
    local ok, allowed = pcall(function()
      return exports.gtnx_power:Has(src, cap)
    end)
    if ok then return allowed == true end
  end
  return IsPlayerAceAllowed(src, cap)
end

local function reply(src, reqId, ok, data, err)
  TriggerClientEvent('gtnx:staffpanel:resp', src, reqId, ok==true, data, err)
end

RegisterNetEvent('gtnx:staffpanel:requestOpen', function()
  local src = source
  if not hasCap(src, GTNX_STAFFP.cfg.perms.panel) then
    if GetResourceState('gtnx_hud') == 'started' then
      TriggerClientEvent('gtnx:hud:notify', src, { type='error', title='Staff', text='No tenés permisos para abrir el panel.', ms=2500 })
    end
    return
  end
  TriggerClientEvent('gtnx:staffpanel:open', src)
end)

-- Actions
local function act_overview(src)
  return {
    online = GTNX_STAFFP_SRV.CountOnline(),
    serverTime = os.time(),
  }
end

local function act_listOnline(src)
  return { players = GTNX_STAFFP_SRV.ListOnline() }
end

local function act_warn(src, payload)
  local t = tonumber(payload.target or -1)
  local msg = tostring(payload.message or 'Advertencia')
  if not t or t <= 0 then return nil, 'bad_target' end
  if GetPlayerName(t) == nil then return nil, 'not_online' end

  if GetResourceState('gtnx_hud') == 'started' then
    TriggerClientEvent('gtnx:hud:notify', t, { type='warn', title='Staff', text=msg, ms=4000 })
  else
    TriggerClientEvent('chat:addMessage', t, { args = { '^3Staff', msg } })
  end
  return { target=t, message=msg }
end

local function act_kick(src, payload)
  local t = tonumber(payload.target or -1)
  local reason = tostring(payload.reason or 'Kick')
  if not t or t <= 0 then return nil, 'bad_target' end
  if GetPlayerName(t) == nil then return nil, 'not_online' end
  DropPlayer(t, ('[Staff] %s'):format(reason))
  return { target=t, reason=reason }
end

local function act_freeze(src, payload)
  local t = tonumber(payload.target or -1)
  local state = payload.state == true
  if not t or t <= 0 then return nil, 'bad_target' end
  if GetPlayerName(t) == nil then return nil, 'not_online' end
  TriggerClientEvent('gtnx:staffpanel:freeze', t, state)
  return { target=t, state=state }
end

local function act_goto(src, payload)
  local t = tonumber(payload.target or -1)
  if not t or t <= 0 then return nil, 'bad_target' end
  if GetPlayerName(t) == nil then return nil, 'not_online' end

  local sp = GetPlayerPed(src)
  local tp = GetPlayerPed(t)
  if sp == 0 or tp == 0 then return nil, 'no_ped' end

  local c = GetEntityCoords(tp)
  SetEntityCoords(sp, c.x + 1.0, c.y + 1.0, c.z, false, false, false, false)
  return { target=t }
end

local function act_bring(src, payload)
  local t = tonumber(payload.target or -1)
  if not t or t <= 0 then return nil, 'bad_target' end
  if GetPlayerName(t) == nil then return nil, 'not_online' end

  local sp = GetPlayerPed(src)
  local tp = GetPlayerPed(t)
  if sp == 0 or tp == 0 then return nil, 'no_ped' end

  local c = GetEntityCoords(sp)
  SetEntityCoords(tp, c.x + 1.0, c.y + 1.0, c.z, false, false, false, false)
  return { target=t }
end

local function act_spectate(src, payload)
  local t = tonumber(payload.target or -1)
  if not t or t <= 0 then return nil, 'bad_target' end
  if GetPlayerName(t) == nil then return nil, 'not_online' end
  TriggerClientEvent('gtnx:staffpanel:spectate', src, t)
  return { target=t }
end

RegisterNetEvent('gtnx:staffpanel:req', function(reqId, action, payload)
  local src = source
  action = tostring(action or '')
  payload = payload or {}

  if not hasCap(src, GTNX_STAFFP.cfg.perms.panel) then
    reply(src, reqId, false, nil, 'forbidden')
    return
  end

  -- Lecturas (solo panel)
  if action == 'overview' then
    reply(src, reqId, true, act_overview(src))
    return
  elseif action == 'listOnline' then
    reply(src, reqId, true, act_listOnline(src))
    return
  end

  -- Acciones (requieren tools)
  if not hasCap(src, GTNX_STAFFP.cfg.perms.tools) then
    reply(src, reqId, false, nil, 'no_tools_permission')
    return
  end

  local data, err
  if action == 'warn' then
    data, err = act_warn(src, payload)
  elseif action == 'kick' then
    data, err = act_kick(src, payload)
  elseif action == 'freeze' then
    data, err = act_freeze(src, payload)
  elseif action == 'goto' then
    data, err = act_goto(src, payload)
  elseif action == 'bring' then
    data, err = act_bring(src, payload)
  elseif action == 'spectate' then
    data, err = act_spectate(src, payload)
  else
    reply(src, reqId, false, nil, 'unknown_action')
    return
  end

  if err then
    reply(src, reqId, false, nil, err)
  else
    reply(src, reqId, true, data)
  end
end)
