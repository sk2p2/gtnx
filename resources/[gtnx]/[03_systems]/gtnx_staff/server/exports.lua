GTNX_STAFF_SRV = GTNX_STAFF_SRV or {}
local Ranks = GTNX_STAFF_SRV.Ranks
local Moderation = GTNX_STAFF_SRV.Moderation
local Punish = GTNX_STAFF_SRV.Punish
local Spectate = GTNX_STAFF_SRV.Spectate
local Notes = GTNX_STAFF_SRV.Notes
local Activity = GTNX_STAFF_SRV.Activity

local function notify(src, msg, typ)
  TriggerClientEvent('gtnx:staff:notify', src, msg, typ or 'info')
end

local function parseId(s)
  local n = tonumber(s)
  if not n then return nil end
  if n <= 0 then return nil end
  if GetPlayerName(n) == nil then return nil end
  return n
end

local function joinArgs(args, startIdx)
  local t = {}
  for i=startIdx, #args do t[#t+1]=args[i] end
  return table.concat(t, ' ')
end

-- security wrapper: si existe gtnx_security usamos RegisterSecureNetEvent
local function regEvent(name, handler, opts)
  if GetResourceState('gtnx_security') == 'started' and exports.gtnx_security then
    return exports.gtnx_security:RegisterSecureNetEvent(name, handler, opts or { rateLimit = GTNX_STAFF.cfg.rateLimits.staffActions })
  end
  RegisterNetEvent(name)
  AddEventHandler(name, function(...)
    local src = source
    handler(src, ...)
  end)
end

-- ===== Staff mode (flag cliente) =====
local staffMode = {} -- staffMode[src]=true

local function canStaff(src)
  -- mínimo para habilitar staff mode
  if Ranks.HasMinRank(src, GTNX_STAFF.MinRankKey('staff_mode')) then return true end
  local base = GTNX_STAFF.cfg.permissions.aceBase
  return IsPlayerAceAllowed(src, base) or IsPlayerAceAllowed(src, base..'.staff_mode')
end

RegisterCommand(GTNX_STAFF.cfg.commands.staffMode, function(src)
  if src == 0 then return end
  if not canStaff(src) then notify(src, 'No tenés permisos.', 'error') return end
  staffMode[src] = not staffMode[src]
  TriggerClientEvent('gtnx:staff:mode', src, staffMode[src] == true)
  Activity.Log(staffMode[src] and GTNX_STAFF.ACTION.STAFF_ON or GTNX_STAFF.ACTION.STAFF_OFF, src, nil, {})
  notify(src, staffMode[src] and 'Staff mode ON' or 'Staff mode OFF', 'success')
end, false)

AddEventHandler('playerDropped', function()
  staffMode[source] = nil
end)

-- ===== Noclip toggle (client) =====
RegisterCommand(GTNX_STAFF.cfg.commands.noclip, function(src)
  if src == 0 then return end
  if not Moderation.AssertPerm(src, 'noclip') then return end
  TriggerClientEvent('gtnx:staff:noclip', src, true)
end, false)

-- ===== Spectate commands =====
RegisterCommand(GTNX_STAFF.cfg.commands.spectate, function(src, args)
  if src == 0 then return end
  local target = parseId(args[1])
  if not target then notify(src, 'Uso: /spec [id]', 'error'); return end
  Spectate.Start(src, target)
end, false)

RegisterCommand('unspec', function(src)
  if src == 0 then return end
  Spectate.Stop(src)
end, false)

-- ===== Teleports =====
RegisterCommand(GTNX_STAFF.cfg.commands.gotoPlayer, function(src, args)
  if src == 0 then return end
  local target = parseId(args[1])
  if not target then notify(src, 'Uso: /goto [id]', 'error'); return end
  Moderation.Goto(src, target)
end, false)

RegisterCommand(GTNX_STAFF.cfg.commands.bringPlayer, function(src, args)
  if src == 0 then return end
  local target = parseId(args[1])
  if not target then notify(src, 'Uso: /bring [id]', 'error'); return end
  Moderation.Bring(src, target)
end, false)

-- ===== Freeze =====
RegisterCommand(GTNX_STAFF.cfg.commands.freeze, function(src, args)
  if src == 0 then return end
  local target = parseId(args[1])
  if not target then notify(src, 'Uso: /freeze [id]', 'error'); return end
  Moderation.Freeze(src, target, true)
end, false)

RegisterCommand(GTNX_STAFF.cfg.commands.unfreeze, function(src, args)
  if src == 0 then return end
  local target = parseId(args[1])
  if not target then notify(src, 'Uso: /unfreeze [id]', 'error'); return end
  Moderation.Freeze(src, target, false)
end, false)

-- ===== Warn / Kick =====
RegisterCommand(GTNX_STAFF.cfg.commands.warn, function(src, args)
  if src == 0 then return end
  local target = parseId(args[1])
  if not target then notify(src, 'Uso: /warn [id] [razón]', 'error'); return end
  local reason = joinArgs(args, 2)
  Punish.Warn(src, target, reason)
end, false)

RegisterCommand(GTNX_STAFF.cfg.commands.kick, function(src, args)
  if src == 0 then return end
  local target = parseId(args[1])
  if not target then notify(src, 'Uso: /kick [id] [razón]', 'error'); return end
  local reason = joinArgs(args, 2)
  Punish.Kick(src, target, reason)
end, false)

-- ===== Jail =====
RegisterCommand(GTNX_STAFF.cfg.commands.jail, function(src, args)
  if src == 0 then return end
  local target = parseId(args[1])
  local minutes = tonumber(args[2] or '10') or 10
  if not target then notify(src, 'Uso: /jail [id] [min] [razón]', 'error'); return end
  local reason = joinArgs(args, 3)
  Punish.Jail(src, target, minutes, reason)
end, false)

RegisterCommand(GTNX_STAFF.cfg.commands.unjail, function(src, args)
  if src == 0 then return end
  local target = parseId(args[1])
  if not target then notify(src, 'Uso: /unjail [id]', 'error'); return end
  Punish.Unjail(src, target)
end, false)

-- ===== Mute =====
RegisterCommand(GTNX_STAFF.cfg.commands.mute, function(src, args)
  if src == 0 then return end
  local target = parseId(args[1])
  local minutes = tonumber(args[2] or '10') or 10
  if not target then notify(src, 'Uso: /mute [id] [min] [razón]', 'error'); return end
  local reason = joinArgs(args, 3)
  Punish.Mute(src, target, minutes, reason)
end, false)

RegisterCommand(GTNX_STAFF.cfg.commands.unmute, function(src, args)
  if src == 0 then return end
  local target = parseId(args[1])
  if not target then notify(src, 'Uso: /unmute [id]', 'error'); return end
  Punish.Unmute(src, target)
end, false)

-- ===== Notes =====
RegisterCommand(GTNX_STAFF.cfg.commands.notes, function(src, args)
  if src == 0 then return end
  local target = parseId(args[1])
  if not target then notify(src, 'Uso: /notes [id] (o /notes [id] add ...)', 'error'); return end
  local sub = tostring(args[2] or ''):lower()

  if sub == 'add' then
    if not Moderation.AssertPerm(src, 'notes_write') then return end
    local note = joinArgs(args, 3)
    local ok, err = Notes.Add(src, target, note)
    notify(src, ok and 'Nota agregada.' or ('Error: '..tostring(err)), ok and 'success' or 'error')
    return
  end

  if not Moderation.AssertPerm(src, 'notes_read') then return end
  local rows = Notes.List(src, target, 25)
  TriggerClientEvent('gtnx:staff:notes:list', src, target, rows)
end, false)

-- ===== Hook de chat (mute) si usás chatMessage =====
AddEventHandler('chatMessage', function(src, name, msg)
  local mutedOk = Punish.IsMuted(src)
  if mutedOk then
    notify(src, 'Estás muteado.', 'error')
    CancelEvent()
  end
end)

-- Exports (para panel NUI u otros sistemas)
exports('HasPerm', function(src, permKey) return GTNX_STAFF_SRV.HasPerm(src, permKey) end)
exports('GetRank', function(src) return Ranks.GetRank(src) end)
exports('GetLevel', function(src) return Ranks.GetLevel(src) end)
exports('IsStaffMode', function(src) return staffMode[src] == true end)
exports('Log', function(actionCode, actor, target, details) return Activity.Log(actionCode, actor, target, details) end)

-- Secure net events (para UI/panel, si querés)
regEvent('gtnx:staff:server:spectateStop', function(src) Spectate.Stop(src) end)
