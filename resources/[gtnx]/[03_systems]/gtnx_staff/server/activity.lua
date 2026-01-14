GTNX_STAFF_SRV = GTNX_STAFF_SRV or {}
local DB = GTNX_STAFF_SRV.DB
local Ranks = GTNX_STAFF_SRV.Ranks

GTNX_STAFF_SRV.Activity = GTNX_STAFF_SRV.Activity or {}
local A = GTNX_STAFF_SRV.Activity

local function metric(name, value)
  if GetResourceState('gtnx_metrics') ~= 'started' or not exports.gtnx_metrics then return end
  pcall(function() exports.gtnx_metrics:Inc('staff.'..name, value or 1) end)
end

local function audit(ev, payload)
  if GetResourceState('gtnx_audit') ~= 'started' or not exports.gtnx_audit then return end
  pcall(function() exports.gtnx_audit:Write(ev, payload) end)
end

function A.Log(actionCode, actorSrc, targetSrc, details)
  details = details or {}
  local actorOid = Ranks.OwnerId(actorSrc)
  local targetOid = targetSrc and Ranks.OwnerId(targetSrc) or nil
  local actorRank = Ranks.GetRank(actorSrc) or 'none'

  DB.Execute([[
    INSERT INTO gtnx_staff_activity
      (action_code, actor_src, actor_owner_id, actor_rank, target_src, target_owner_id, details_json, created_at)
    VALUES (?, ?, ?, ?, ?, ?, ?, UNIX_TIMESTAMP())
  ]], {
    tostring(actionCode),
    tonumber(actorSrc),
    actorOid,
    actorRank,
    targetSrc and tonumber(targetSrc) or nil,
    targetOid,
    json.encode(details)
  })

  metric('action.'..tostring(actionCode), 1)
  audit('staff.action', {
    action=actionCode, actor_src=actorSrc, actor_owner_id=actorOid, actor_rank=actorRank,
    target_src=targetSrc, target_owner_id=targetOid, details=details
  })
end
