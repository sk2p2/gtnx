-- gtnx_commands: admin layer (moderation)
GTNX_CMD = GTNX_CMD or {}
GTNX_CMD.state = GTNX_CMD.state or {
  serverLock = false,
  lockReason = 'Mantenimiento',
}

local function now() return os.time() end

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

local function getName(src)
  local n = GetPlayerName(src)
  return n or ('src:'..tostring(src))
end

-- Permission bridge:
-- 1) gtnx_power HasPermission
-- 2) gtnx_staff HasPerm
-- 3) ACE
local function hasPerm(src, perm)
  perm = tostring(perm or '')
  if perm == '' then return false end

  if GetResourceState('gtnx_power') == 'started' and exports.gtnx_power then
    local ok, res = pcall(function() return exports.gtnx_power:HasPermission(src, perm) end)
    if ok and res == true then return true end
  end

  if GetResourceState('gtnx_staff') == 'started' and exports.gtnx_staff then
    local ok, res = pcall(function() return exports.gtnx_staff:HasPerm(src, perm) end)
    if ok and res == true then return true end
  end

  return IsPlayerAceAllowed(src, ('gtnx.%s'):format(perm)) or IsPlayerAceAllowed(src, perm)
end

local function isAdmin(src)  return hasPerm(src, 'admin') or hasPerm(src, 'staff_mode') end
local function isMod(src)    return hasPerm(src, 'mod') or isAdmin(src) end
local function isOwner(src)  return hasPerm(src, 'owner') end

GTNX_CMD.hasPerm = hasPerm
GTNX_CMD.isAdmin = isAdmin
GTNX_CMD.isMod = isMod
GTNX_CMD.isOwner = isOwner
GTNX_CMD.ownerIdFromSrc = ownerIdFromSrc

-- ====== Persistent bans via Resource KVP ======
-- Keys:
-- gtnx:ban:<identifier> = json { until, reason, actor, createdAt }
-- identifier can be license:/discord:/fivem: etc. We'll store ownerId (license) mainly.
local function banKey(id) return ('gtnx:ban:%s'):format(id) end

local function setBan(identifier, untilTs, reason, actorOwnerId)
  local payload = {
    untilTs = untilTs, -- nil for perm
    reason = reason or 'Baneado',
    actor = actorOwnerId or 'unknown',
    createdAt = now()
  }
  SetResourceKvp(banKey(identifier), json.encode(payload))
  audit('commands.ban.set', { identifier=identifier, untilTs=untilTs, reason=payload.reason, actor=payload.actor })
  metric('ban.set', 1)
end

local function delBan(identifier)
  DeleteResourceKvp(banKey(identifier))
  audit('commands.ban.del', { identifier=identifier })
  metric('ban.del', 1)
end

local function getBan(identifier)
  local raw = GetResourceKvpString(banKey(identifier))
  if not raw or raw == '' then return nil end
  local ok, obj = pcall(function() return json.decode(raw) end)
  if not ok or type(obj) ~= 'table' then return nil end
  return obj
end

local function isBannedIdentifiers(identifiers)
  local t = now()
  for _, id in ipairs(identifiers or {}) do
    local b = getBan(id)
    if b then
      if b.untilTs == nil or tonumber(b.untilTs) > t then
        return true, id, b
      end
    end
  end
  return false
end

AddEventHandler('playerConnecting', function(name, setKickReason, deferrals)
  deferrals.defer()
  local src = source

  local ids = GetPlayerIdentifiers(src)

  -- server lock (solo owner/admin puede entrar)
  if GTNX_CMD.state.serverLock then
    local allowed = isOwner(src) or isAdmin(src) or IsPlayerAceAllowed(src, 'gtnx.join.bypasslock')
    if not allowed then
      deferrals.done(('Servidor en mantenimiento: %s'):format(GTNX_CMD.state.lockReason or ''))
      return
    end
  end

  -- bans
  local banned, hitId, ban = isBannedIdentifiers(ids)
  if banned then
    local untilTxt = ban.untilTs and os.date('%Y-%m-%d %H:%M:%S', tonumber(ban.untilTs)) or 'PERMANENTE'
    deferrals.done(('BANEADO (%s)\nRazón: %s'):format(untilTxt, tostring(ban.reason or '')))
    return
  end

  deferrals.done()
end)

-- ====== Helpers ======
local function joinArgs(args, start)
  local t = {}
  for i=start, #args do t[#t+1] = args[i] end
  return table.concat(t, ' ')
end

local function notify(src, msg, typ)
  TriggerClientEvent('gtnx:cmd:notify', src, msg, typ or 'info')
end

-- ====== Commands: /kick /ban /banperm /unban /warn /freeze ======

RegisterCommand('kick', function(src, args)
  if src == 0 then return end
  if not isMod(src) then notify(src, 'No tenés permisos.', 'error'); return end

  local target = tonumber(args[1] or '0') or 0
  if target <= 0 or GetPlayerName(target) == nil then notify(src, 'ID inválido.', 'error'); return end

  local reason = joinArgs(args, 2)
  if reason == '' then reason = 'Kick por staff' end

  DropPlayer(target, ('Kick: %s'):format(reason))

  audit('commands.kick', { actor=ownerIdFromSrc(src), target=ownerIdFromSrc(target), reason=reason })
  metric('kick', 1)
  notify(src, ('Kickeaste a %s.'):format(getName(target)), 'success')
end, false)

RegisterCommand('warn', function(src, args)
  if src == 0 then return end
  if not isMod(src) then notify(src, 'No tenés permisos.', 'error'); return end

  local target = tonumber(args[1] or '0') or 0
  if target <= 0 or GetPlayerName(target) == nil then notify(src, 'ID inválido.', 'error'); return end
  local reason = joinArgs(args, 2)
  if reason == '' then reason = 'Advertencia' end

  TriggerClientEvent('gtnx:cmd:warn', target, reason, getName(src))
  audit('commands.warn', { actor=ownerIdFromSrc(src), target=ownerIdFromSrc(target), reason=reason })
  metric('warn', 1)
  notify(src, ('Warn enviado a %s.'):format(getName(target)), 'success')
end, false)

RegisterCommand('freeze', function(src, args)
  if src == 0 then return end
  if not isAdmin(src) then notify(src, 'No tenés permisos.', 'error'); return end

  local target = tonumber(args[1] or '0') or 0
  if target <= 0 or GetPlayerName(target) == nil then notify(src, 'ID inválido.', 'error'); return end

  local on = tostring(args[2] or 'toggle'):lower()
  TriggerClientEvent('gtnx:cmd:freeze', target, on, getName(src))
  audit('commands.freeze', { actor=ownerIdFromSrc(src), target=ownerIdFromSrc(target), mode=on })
  metric('freeze', 1)
  notify(src, ('Freeze enviado a %s.'):format(getName(target)), 'success')
end, false)

RegisterCommand('ban', function(src, args)
  if src == 0 then return end
  if not isAdmin(src) then notify(src, 'No tenés permisos.', 'error'); return end

  local target = tonumber(args[1] or '0') or 0
  if target <= 0 or GetPlayerName(target) == nil then notify(src, 'ID inválido.', 'error'); return end

  local hours = tonumber(args[2] or '0') or 0
  if hours <= 0 then notify(src, 'Uso: /ban id horas razon', 'error'); return end
  local reason = joinArgs(args, 3); if reason == '' then reason = 'Baneado' end

  local targetOwner = ownerIdFromSrc(target)
  local untilTs = now() + (hours * 3600)
  setBan(targetOwner, untilTs, reason, ownerIdFromSrc(src))

  DropPlayer(target, ('Baneado %dh. Razón: %s'):format(hours, reason))
  notify(src, ('Baneaste a %s por %dh.'):format(getName(target), hours), 'success')
end, false)

RegisterCommand('banperm', function(src, args)
  if src == 0 then return end
  if not isAdmin(src) then notify(src, 'No tenés permisos.', 'error'); return end

  local target = tonumber(args[1] or '0') or 0
  if target <= 0 or GetPlayerName(target) == nil then notify(src, 'ID inválido.', 'error'); return end
  local reason = joinArgs(args, 2); if reason == '' then reason = 'Baneo permanente' end

  local targetOwner = ownerIdFromSrc(target)
  setBan(targetOwner, nil, reason, ownerIdFromSrc(src))
  DropPlayer(target, ('BANEADO PERMANENTE. Razón: %s'):format(reason))
  notify(src, ('Baneo permanente aplicado a %s.'):format(getName(target)), 'success')
end, false)

RegisterCommand('unban', function(src, args)
  if src == 0 then return end
  if not isAdmin(src) then notify(src, 'No tenés permisos.', 'error'); return end

  local identifier = tostring(args[1] or '')
  if identifier == '' then
    notify(src, 'Uso: /unban license:xxxx (o ownerId)', 'error'); return
  end

  delBan(identifier)
  notify(src, ('Unban aplicado a %s'):format(identifier), 'success')
end, false)

-- Comando: /baninfo <license:...>
RegisterCommand('baninfo', function(src, args)
  if src == 0 then return end
  if not isAdmin(src) then notify(src, 'No tenés permisos.', 'error'); return end
  local identifier = tostring(args[1] or '')
  if identifier == '' then notify(src, 'Uso: /baninfo license:xxxx', 'error'); return end

  local b = getBan(identifier)
  if not b then notify(src, 'No hay ban para ese id.', 'info'); return end

  local untilTxt = b.untilTs and os.date('%Y-%m-%d %H:%M:%S', tonumber(b.untilTs)) or 'PERMANENTE'
  notify(src, ('BAN %s | Razón: %s'):format(untilTxt, tostring(b.reason or '')), 'info')
end, false)

-- ====== Minimal client notifications (sin NUI acá) ======
RegisterNetEvent('gtnx:cmd:notify', function() end) -- placeholder (client lo maneja si existe)
