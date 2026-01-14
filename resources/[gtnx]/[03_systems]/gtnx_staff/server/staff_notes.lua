GTNX_STAFF_SRV = GTNX_STAFF_SRV or {}
local DB = GTNX_STAFF_SRV.DB
local Ranks = GTNX_STAFF_SRV.Ranks
local Activity = GTNX_STAFF_SRV.Activity

GTNX_STAFF_SRV.Notes = GTNX_STAFF_SRV.Notes or {}
local N = GTNX_STAFF_SRV.Notes

local function trim(s, max)
  s = tostring(s or ''):gsub('[\r\n\t]', ' ')
  s = s:gsub('%s+', ' '):sub(1, max or 220)
  return s
end

function N.Add(actorSrc, targetSrc, text)
  text = trim(text, GTNX_STAFF.cfg.notes.maxLen or 220)
  if text == '' then return false, 'empty' end

  local actorOid = Ranks.OwnerId(actorSrc)
  local targetOid = Ranks.OwnerId(targetSrc)

  -- cap per target
  local c = DB.Scalar('SELECT COUNT(*) FROM gtnx_staff_notes WHERE target_owner_id=?', { targetOid }) or 0
  if tonumber(c) >= (GTNX_STAFF.cfg.notes.maxPerTarget or 120) then return false, 'cap' end

  DB.Execute([[
    INSERT INTO gtnx_staff_notes (target_owner_id, actor_owner_id, note, created_at)
    VALUES (?, ?, ?, UNIX_TIMESTAMP())
  ]], { targetOid, actorOid, text })

  Activity.Log(GTNX_STAFF.ACTION.NOTE_ADD, actorSrc, targetSrc, { note=text })
  return true
end

function N.List(actorSrc, targetSrc, limit)
  limit = math.max(1, math.min(tonumber(limit) or 25, 100))
  local targetOid = Ranks.OwnerId(targetSrc)
  return DB.Query([[
    SELECT id, actor_owner_id, note, created_at
    FROM gtnx_staff_notes
    WHERE target_owner_id=?
    ORDER BY id DESC
    LIMIT ?
  ]], { targetOid, limit })
end
