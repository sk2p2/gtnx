GTNX_SUPPORT_SRV = GTNX_SUPPORT_SRV or {}
local Tickets = GTNX_SUPPORT_SRV.Tickets
local Reports = GTNX_SUPPORT_SRV.Reports
local Notes = GTNX_SUPPORT_SRV.Notes

local function notify(src, msg, typ)
  TriggerClientEvent('gtnx:support:notify', src, msg, typ or 'info')
end

local function rateAllow(src, key, rl)
  if GetResourceState('gtnx_security') == 'started' and exports.gtnx_security then
    return exports.gtnx_security:AllowRate(src, key, rl.rate, rl.burst)
  end
  return true
end

local function joinArgs(args, start)
  local t = {}
  for i=start, #args do t[#t+1]=args[i] end
  return table.concat(t, ' ')
end

-- PLAYER COMMANDS
RegisterCommand(GTNX_SUPPORT.cfg.commands.ticket, function(src, args)
  if src == 0 then return end
  if not rateAllow(src, 'support:ticket', GTNX_SUPPORT.cfg.rateLimits.createTicket) then
    notify(src, 'Estás creando tickets muy rápido.', 'error'); return
  end

  local category = tostring(args[1] or 'ooc'):lower()
  local priority = tostring(args[2] or 'normal'):lower()
  local text = joinArgs(args, 3)
  if text == '' then
    -- si no puso prioridad, que use: /ticket ooc "texto"
    priority = 'normal'
    text = joinArgs(args, 2)
  end

  local ok, res = Tickets.Create(src, category, priority, text)
  if ok then
    notify(src, ('Ticket creado (#%d).'):format(res), 'success')
  else
    notify(src, ('No se pudo crear: %s'):format(tostring(res)), 'error')
  end
end, false)

RegisterCommand(GTNX_SUPPORT.cfg.commands.report, function(src, args)
  if src == 0 then return end
  if not rateAllow(src, 'support:report', GTNX_SUPPORT.cfg.rateLimits.createReport) then
    notify(src, 'Estás creando reportes muy rápido.', 'error'); return
  end

  local target = tonumber(args[1] or '0') or 0
  local category = tostring(args[2] or 'other'):lower()
  local text = joinArgs(args, 3)
  if text == '' then
    -- /report 12 "texto"
    category = 'other'
    text = joinArgs(args, 2)
  end

  local ok, res = Reports.Create(src, target, category, text)
  if ok then
    notify(src, ('Reporte creado (#%d).'):format(res), 'success')
  else
    notify(src, ('No se pudo crear: %s'):format(tostring(res)), 'error')
  end
end, false)

RegisterCommand(GTNX_SUPPORT.cfg.commands.mytickets, function(src)
  if src == 0 then return end
  local rows = Tickets.ListForPlayer(src)
  TriggerClientEvent('gtnx:support:mytickets', src, rows)
end, false)

-- STAFF: listar abiertos (para panel)
RegisterCommand('tickets', function(src)
  if src == 0 then return end
  if not GTNX_SUPPORT_SRV.IsStaff(src) then notify(src, 'No tenés permisos.', 'error'); return end
  local rows = Tickets.ListOpenForStaff()
  TriggerClientEvent('gtnx:support:staff:listTickets', src, rows)
end, false)

RegisterCommand('reports', function(src)
  if src == 0 then return end
  if not GTNX_SUPPORT_SRV.IsStaff(src) then notify(src, 'No tenés permisos.', 'error'); return end
  local rows = Reports.ListOpenForStaff()
  TriggerClientEvent('gtnx:support:staff:listReports', src, rows)
end, false)

-- NET events (para UI/panel staff)
local function reg(name, handler, rlKey)
  if GetResourceState('gtnx_security') == 'started' and exports.gtnx_security then
    exports.gtnx_security:RegisterSecureNetEvent(name, handler, {
      rateLimit = GTNX_SUPPORT.cfg.rateLimits.staffOps,
      strikesOnLimit = 1,
      validate = function(src, args)
        if not GTNX_SUPPORT_SRV.IsStaff(src) then return false, 'no_perm' end
        return true
      end
    })
  else
    RegisterNetEvent(name)
    AddEventHandler(name, function(...) handler(source, ...) end)
  end
end

reg('gtnx:support:staff:ticket:status', function(src, id, status)
  local ok, err = Tickets.SetStatus(src, id, status)
  notify(src, ok and 'Estado actualizado.' or ('Error: '..tostring(err)), ok and 'success' or 'error')
end)

reg('gtnx:support:staff:ticket:assign', function(src, id, staffOwnerId)
  local ok, err = Tickets.Assign(src, id, staffOwnerId)
  notify(src, ok and 'Asignado.' or ('Error: '..tostring(err)), ok and 'success' or 'error')
end)

reg('gtnx:support:staff:ticket:msg', function(src, id, text)
  local ok, err = Tickets.AddMessage(src, id, text)
  notify(src, ok and 'Mensaje enviado.' or ('Error: '..tostring(err)), ok and 'success' or 'error')
end)

reg('gtnx:support:staff:report:status', function(src, id, status)
  local ok, err = Reports.SetStatus(src, id, status)
  notify(src, ok and 'Estado actualizado.' or ('Error: '..tostring(err)), ok and 'success' or 'error')
end)

reg('gtnx:support:staff:report:assign', function(src, id, staffOwnerId)
  local ok, err = Reports.Assign(src, id, staffOwnerId)
  notify(src, ok and 'Asignado.' or ('Error: '..tostring(err)), ok and 'success' or 'error')
end)

reg('gtnx:support:staff:report:msg', function(src, id, text)
  local ok, err = Reports.AddMessage(src, id, text)
  notify(src, ok and 'Mensaje enviado.' or ('Error: '..tostring(err)), ok and 'success' or 'error')
end)

reg('gtnx:support:staff:note:add', function(src, kind, refId, text)
  local oid = GTNX_SUPPORT_SRV.OwnerId(src)
  local ok, err = Notes.Add(kind, refId, oid, text)
  notify(src, ok and 'Nota agregada.' or ('Error: '..tostring(err)), ok and 'success' or 'error')
end)

reg('gtnx:support:staff:note:list', function(src, kind, refId, reqId)
  local rows = Notes.List(kind, refId, 60)
  TriggerClientEvent('gtnx:support:staff:note:list:resp', src, reqId, true, rows)
end)
