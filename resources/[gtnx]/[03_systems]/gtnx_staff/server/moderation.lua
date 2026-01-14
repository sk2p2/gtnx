GTNX_STAFF_SRV = GTNX_STAFF_SRV or {}
local Ranks = GTNX_STAFF_SRV.Ranks
local Activity = GTNX_STAFF_SRV.Activity

GTNX_STAFF_SRV.Moderation = GTNX_STAFF_SRV.Moderation or {}
local M = GTNX_STAFF_SRV.Moderation

local function hasPowerPerm(src, permKey)
  if GetResourceState('gtnx_power') == 'started' and exports.gtnx_power then
    local ok, has = pcall(function() return exports.gtnx_power:HasPermission(src, permKey) end)
    if ok and has == true then return true end
  end
  return false
end

local function acePerm(src, node)
  return IsPlayerAceAllowed(src, node)
end

local function hasPerm(src, permKey)
  -- prefer gtnx_power permission names: staff.<permKey>
  if hasPowerPerm(src, 'staff.'..permKey) then return true end

  local minRankKey = GTNX_STAFF.MinRankKey(permKey)
  if Ranks.HasMinRank(src, minRankKey) then return true end

  -- fallback ACE exact node
  local base = GTNX_STAFF.cfg.permissions.aceBase
  if acePerm(src, base..'.'..permKey) then return true end
  if acePerm(src, base) then return true end
  return false
end

local function notify(src, msg, typ)
  TriggerClientEvent('gtnx:staff:notify', src, msg, typ or 'info')
end

function M.AssertPerm(src, permKey)
  if hasPerm(src, permKey) then return true end
  notify(src, 'No tenés permisos.', 'error')
  return false
end

function M.Freeze(actor, target, state)
  if not M.AssertPerm(actor, 'freeze') then return false end
  TriggerClientEvent('gtnx:staff:freeze', target, state == true)
  Activity.Log(state and GTNX_STAFF.ACTION.FREEZE or GTNX_STAFF.ACTION.UNFREEZE, actor, target, {})
  return true
end

function M.Goto(actor, target)
  if not M.AssertPerm(actor, 'goto') then return false end
  local ped = GetPlayerPed(target)
  if not ped or ped == 0 then return false end
  local coords = GetEntityCoords(ped)
  TriggerClientEvent('gtnx:staff:teleport', actor, { x=coords.x, y=coords.y, z=coords.z+0.5 })
  Activity.Log(GTNX_STAFF.ACTION.GOTO, actor, target, { })
  return true
end

function M.Bring(actor, target)
  if not M.AssertPerm(actor, 'bring') then return false end
  local ped = GetPlayerPed(actor)
  if not ped or ped == 0 then return false end
  local coords = GetEntityCoords(ped)
  TriggerClientEvent('gtnx:staff:teleport', target, { x=coords.x, y=coords.y, z=coords.z+0.5 })
  Activity.Log(GTNX_STAFF.ACTION.BRING, actor, target, { })
  return true
end

function M.Slap(actor, target, dmg)
  if not GTNX_STAFF.cfg.safety.allowSlap then return false end
  if not M.AssertPerm(actor, 'warn') then return false end
  dmg = math.max(0, math.min(tonumber(dmg) or 5, 50))
  TriggerClientEvent('gtnx:staff:slap', target, dmg)
  Activity.Log('SLAP', actor, target, { dmg=dmg })
  return true
end

function M.Heal(actor, target)
  if not GTNX_STAFF.cfg.safety.allowHeal then return false end
  if not M.AssertPerm(actor, 'bring') then return false end
  TriggerClientEvent('gtnx:staff:heal', target, true)
  Activity.Log('HEAL', actor, target, {})
  return true
end

function M.Revive(actor, target)
  if not GTNX_STAFF.cfg.safety.allowRevive then
    notify(actor, 'Revive desactivado en config.', 'error')
    return false
  end
  if not M.AssertPerm(actor, 'bring') then return false end
  TriggerClientEvent('gtnx:staff:revive', target, true)
  Activity.Log('REVIVE', actor, target, {})
  return true
end

GTNX_STAFF_SRV.HasPerm = hasPerm
