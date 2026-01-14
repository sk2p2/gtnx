GTNX_STAFF_SRV = GTNX_STAFF_SRV or {}
local Activity = GTNX_STAFF_SRV.Activity
local Moderation = GTNX_STAFF_SRV.Moderation

GTNX_STAFF_SRV.Spectate = GTNX_STAFF_SRV.Spectate or {}
local S = GTNX_STAFF_SRV.Spectate

local active = {} -- active[staffSrc]=targetSrc

function S.Start(actor, target)
  if not Moderation.AssertPerm(actor, 'spectate') then return false end
  if actor == target then return false end
  active[actor] = target
  TriggerClientEvent('gtnx:staff:spectate', actor, true, target)
  Activity.Log(GTNX_STAFF.ACTION.SPEC_ON, actor, target, {})
  return true
end

function S.Stop(actor)
  local t = active[actor]
  active[actor] = nil
  TriggerClientEvent('gtnx:staff:spectate', actor, false, t or 0)
  Activity.Log(GTNX_STAFF.ACTION.SPEC_OFF, actor, t or nil, {})
  return true
end

AddEventHandler('playerDropped', function()
  local src = source
  active[src] = nil
end)
