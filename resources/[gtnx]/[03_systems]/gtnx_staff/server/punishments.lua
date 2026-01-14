GTNX_STAFF_SRV = GTNX_STAFF_SRV or {}
local DB = GTNX_STAFF_SRV.DB
local Ranks = GTNX_STAFF_SRV.Ranks
local Activity = GTNX_STAFF_SRV.Activity
local Moderation = GTNX_STAFF_SRV.Moderation

GTNX_STAFF_SRV.Punish = GTNX_STAFF_SRV.Punish or {}
local P = GTNX_STAFF_SRV.Punish

local muted = {} -- muted[src]=untilTs
local jailed = {} -- jailed[src]=untilTs

local function notify(src, msg, typ)
  TriggerClientEvent('gtnx:staff:notify', src, msg, typ or 'info')
end

function P.Warn(actor, target, reason)
  if not Moderation.AssertPerm(actor, 'warn') then return false end
  reason = tostring(reason or 'Sin razón'):sub(1, 120)

  Activity.Log(GTNX_STAFF.ACTION.WARN, actor, target, { reason=reason })
  notify(target, ('Staff: Advertencia - %s'):format(reason), 'error')
  notify(actor, 'Warn enviado.', 'success')
  return true
end

function P.Kick(actor, target, reason)
  if not Moderation.AssertPerm(actor, 'kick') then return false end
  reason = tostring(reason or 'Kick'):sub(1, 120)
  Activity.Log(GTNX_STAFF.ACTION.KICK, actor, target, { reason=reason })
  DropPlayer(target, ('Staff: %s'):format(reason))
  return true
end

function P.Mute(actor, target, minutes, reason)
  if not Moderation.AssertPerm(actor, 'mute') then return false end
  minutes = math.max(1, math.min(tonumber(minutes) or 10, 1440))
  reason = tostring(reason or 'Mute'):sub(1, 120)
  local untilTs = DB.NowUnix() + minutes*60
  muted[target] = untilTs

  Activity.Log(GTNX_STAFF.ACTION.MUTE, actor, target, { minutes=minutes, reason=reason })
  notify(target, ('Fuiste muteado %d min: %s'):format(minutes, reason), 'error')
  notify(actor, 'Mute aplicado.', 'success')
  return true
end

function P.Unmute(actor, target)
  if not Moderation.AssertPerm(actor, 'mute') then return false end
  muted[target] = nil
  Activity.Log(GTNX_STAFF.ACTION.UNMUTE, actor, target, {})
  notify(target, 'Mute removido.', 'success')
  return true
end

function P.IsMuted(src)
  local u = muted[src]
  if not u then return false end
  if DB.NowUnix() > u then muted[src] = nil return false end
  return true, u
end

function P.Jail(actor, target, minutes, reason)
  if not (GTNX_STAFF.cfg.jail.enable) then return false end
  if not Moderation.AssertPerm(actor, 'jail') then return false end
  minutes = math.max(1, math.min(tonumber(minutes) or 10, 1440))
  reason = tostring(reason or 'Jail'):sub(1, 120)

  local untilTs = DB.NowUnix() + minutes*60
  jailed[target] = untilTs

  TriggerClientEvent('gtnx:staff:jail', target, true, {
    untilTs = untilTs,
    coords = GTNX_STAFF.cfg.jail.coords,
    bucket = (GTNX_STAFF.cfg.jail.bucketBase or 9900) + tonumber(target)
  })

  Activity.Log(GTNX_STAFF.ACTION.JAIL, actor, target, { minutes=minutes, reason=reason })
  notify(target, ('Jail %d min: %s'):format(minutes, reason), 'error')
  notify(actor, 'Jail aplicado.', 'success')
  return true
end

function P.Unjail(actor, target)
  if not Moderation.AssertPerm(actor, 'jail') then return false end
  jailed[target] = nil
  TriggerClientEvent('gtnx:staff:jail', target, false, {})
  Activity.Log(GTNX_STAFF.ACTION.UNJAIL, actor, target, {})
  notify(target, 'Saliste de jail.', 'success')
  return true
end

CreateThread(function()
  while true do
    Wait(1000)
    local nowTs = DB.NowUnix()

    for src, untilTs in pairs(muted) do
      if nowTs > untilTs then muted[src] = nil end
    end

    for src, untilTs in pairs(jailed) do
      if nowTs > untilTs then
        jailed[src] = nil
        TriggerClientEvent('gtnx:staff:jail', src, false, {})
      end
    end
  end
end)

AddEventHandler('playerDropped', function()
  local src = source
  muted[src] = nil
  jailed[src] = nil
end)
