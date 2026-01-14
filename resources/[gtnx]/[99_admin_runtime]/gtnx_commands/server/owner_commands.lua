-- gtnx_commands: owner layer (server controls)
GTNX_CMD = GTNX_CMD or {}
GTNX_CMD.state = GTNX_CMD.state or { serverLock=false, lockReason='Mantenimiento' }

local function log(level, msg, meta)
  if GetResourceState('gtnx_utils') == 'started' and exports.gtnx_utils then
    pcall(function() exports.gtnx_utils:Log(level, msg, meta or {}) end)
  else
    print(('[gtnx_commands] [%s] %s'):format(level, msg))
    if meta then
      local ok, j = pcall(function() return json.encode(meta) end)
      if ok then print('[gtnx_commands] meta='..j) end
    end
  end
end

local function audit(ev, payload)
  if GetResourceState('gtnx_audit') ~= 'started' or not exports.gtnx_audit then return end
  pcall(function() exports.gtnx_audit:Write(ev, payload) end)
end

local function metric(name, v)
  if GetResourceState('gtnx_metrics') ~= 'started' or not exports.gtnx_metrics then return end
  pcall(function() exports.gtnx_metrics:Inc('commands.'..name, v or 1) end)
end

local function ownerIdFromSrc(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

local function hasPerm(src, perm)
  if GTNX_CMD and GTNX_CMD.hasPerm then return GTNX_CMD.hasPerm(src, perm) end
  return IsPlayerAceAllowed(src, perm)
end

local function isOwner(src) return hasPerm(src, 'owner') or IsPlayerAceAllowed(src, 'gtnx.owner') end

local function notify(src, msg, typ)
  TriggerClientEvent('gtnx:cmd:notify', src, msg, typ or 'info')
end

local function joinArgs(args, start)
  local t = {}
  for i=start, #args do t[#t+1] = args[i] end
  return table.concat(t, ' ')
end

-- ===== Owner-only commands =====

-- /announce mensaje (broadcast)
RegisterCommand('announce', function(src, args)
  if src == 0 then return end
  if not isOwner(src) then notify(src, 'No tenés permisos.', 'error'); return end

  local msg = joinArgs(args, 1)
  if msg == '' then notify(src, 'Uso: /announce mensaje', 'error'); return end

  TriggerClientEvent('gtnx:cmd:announce', -1, msg, GetPlayerName(src) or 'OWNER')
  audit('commands.announce', { actor=ownerIdFromSrc(src), msg=msg })
  metric('announce', 1)
  notify(src, 'Anuncio enviado.', 'success')
end, false)

-- /serverlock on|off [razon]
RegisterCommand('serverlock', function(src, args)
  if src == 0 then return end
  if not isOwner(src) then notify(src, 'No tenés permisos.', 'error'); return end

  local mode = tostring(args[1] or 'toggle'):lower()
  local reason = joinArgs(args, 2)
  if reason == '' then reason = 'Mantenimiento' end

  if mode == 'on' then
    GTNX_CMD.state.serverLock = true
  elseif mode == 'off' then
    GTNX_CMD.state.serverLock = false
  else
    GTNX_CMD.state.serverLock = not GTNX_CMD.state.serverLock
  end

  GTNX_CMD.state.lockReason = reason

  audit('commands.serverlock', { actor=ownerIdFromSrc(src), on=GTNX_CMD.state.serverLock, reason=reason })
  metric('serverlock', 1)

  notify(src, ('ServerLock: %s'):format(GTNX_CMD.state.serverLock and 'ON' or 'OFF'), 'success')
end, false)

-- /ensure <resource>  (owner)
RegisterCommand('ensure', function(src, args)
  if src ~= 0 and not isOwner(src) then notify(src, 'No tenés permisos.', 'error'); return end
  local r = tostring(args[1] or '')
  if r == '' then if src~=0 then notify(src,'Uso: /ensure resource','error') end return end
  ExecuteCommand(('ensure %s'):format(r))
  audit('commands.ensure', { actor=src==0 and 'console' or ownerIdFromSrc(src), resource=r })
  metric('ensure', 1)
  if src~=0 then notify(src, 'Ensure enviado.', 'success') end
end, false)

-- /restartres <resource>
RegisterCommand('restartres', function(src, args)
  if src ~= 0 and not isOwner(src) then notify(src, 'No tenés permisos.', 'error'); return end
  local r = tostring(args[1] or '')
  if r == '' then if src~=0 then notify(src,'Uso: /restartres resource','error') end return end
  ExecuteCommand(('restart %s'):format(r))
  audit('commands.restart', { actor=src==0 and 'console' or ownerIdFromSrc(src), resource=r })
  metric('restart', 1)
  if src~=0 then notify(src, 'Restart enviado.', 'success') end
end, false)

-- /stopres <resource>
RegisterCommand('stopres', function(src, args)
  if src ~= 0 and not isOwner(src) then notify(src, 'No tenés permisos.', 'error'); return end
  local r = tostring(args[1] or '')
  if r == '' then if src~=0 then notify(src,'Uso: /stopres resource','error') end return end
  ExecuteCommand(('stop %s'):format(r))
  audit('commands.stop', { actor=src==0 and 'console' or ownerIdFromSrc(src), resource=r })
  metric('stop', 1)
  if src~=0 then notify(src, 'Stop enviado.', 'success') end
end, false)

-- Console-only: dump health de bootstrap
RegisterCommand('gtnx:health', function(src)
  if src ~= 0 then return end
  if GetResourceState('gtnx_bootstrap') ~= 'started' or not exports.gtnx_bootstrap then
    print('[gtnx_commands] gtnx_bootstrap not started.')
    return
  end
  local ok, h = exports.gtnx_bootstrap:RunChecks()
  print('[gtnx_commands] ready='..tostring(ok))
  print(json.encode(h, { indent=true }))
end, true)
