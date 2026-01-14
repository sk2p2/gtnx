-- Public API for other GTNX modules (owner panel, staff panel, discord bot)
GTNX_CMD = GTNX_CMD or {}
GTNX_CMD.state = GTNX_CMD.state or { serverLock=false, lockReason='Mantenimiento' }

exports('HasPerm', function(src, perm)
  if GTNX_CMD and GTNX_CMD.hasPerm then return GTNX_CMD.hasPerm(src, perm) end
  return IsPlayerAceAllowed(src, perm)
end)

exports('IsOwner', function(src)
  if GTNX_CMD and GTNX_CMD.isOwner then return GTNX_CMD.isOwner(src) end
  return IsPlayerAceAllowed(src, 'gtnx.owner')
end)

exports('IsAdmin', function(src)
  if GTNX_CMD and GTNX_CMD.isAdmin then return GTNX_CMD.isAdmin(src) end
  return IsPlayerAceAllowed(src, 'gtnx.admin')
end)

exports('GetServerLock', function()
  return GTNX_CMD.state.serverLock == true, GTNX_CMD.state.lockReason
end)

exports('SetServerLock', function(on, reason)
  GTNX_CMD.state.serverLock = on and true or false
  GTNX_CMD.state.lockReason = tostring(reason or 'Mantenimiento')
  return true
end)

-- Ejecutar comandos server (protegido): solo consola u owner
exports('Exec', function(src, cmd)
  cmd = tostring(cmd or '')
  if cmd == '' then return false, 'empty' end
  if src ~= 0 then
    local ok = (GTNX_CMD.isOwner and GTNX_CMD.isOwner(src)) or IsPlayerAceAllowed(src, 'gtnx.owner')
    if not ok then return false, 'no_perm' end
  end
  ExecuteCommand(cmd)
  return true
end)

-- Minimal client handlers (si no existe un recurso client dedicado)
-- Esto evita errores si todavía no implementaste notificaciones.
RegisterNetEvent('gtnx:cmd:notify', function() end)

-- Opcional: podés hacer un recurso client aparte, pero acá te dejo básico:
AddEventHandler('onResourceStart', function(res)
  if res ~= GetCurrentResourceName() then return end
  print('[gtnx_commands] started. Commands: kick, warn, freeze, ban, banperm, unban, baninfo, announce, serverlock, ensure, restartres, stopres')
end)
