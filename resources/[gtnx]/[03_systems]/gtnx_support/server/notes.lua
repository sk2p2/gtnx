GTNX_SUPPORT_SRV = GTNX_SUPPORT_SRV or {}
local DB = GTNX_SUPPORT_SRV.DB

GTNX_SUPPORT_SRV.Notes = GTNX_SUPPORT_SRV.Notes or {}
local N = GTNX_SUPPORT_SRV.Notes

function N.Add(kind, refId, actorOwnerId, text)
  text = tostring(text or ''):gsub('[\r\n\t]', ' '):gsub('%s+',' '):sub(1, 360)
  if text == '' then return false, 'empty' end

  DB.Execute([[
    INSERT INTO gtnx_support_notes (kind, ref_id, actor_owner_id, note, created_at)
    VALUES (?, ?, ?, ?, UNIX_TIMESTAMP())
  ]], { tostring(kind), tonumber(refId), tostring(actorOwnerId), text })

  return true
end

function N.List(kind, refId, limit)
  limit = math.max(1, math.min(tonumber(limit) or 30, 120))
  return DB.Query([[
    SELECT id, actor_owner_id, note, created_at
    FROM gtnx_support_notes
    WHERE kind=? AND ref_id=?
    ORDER BY id DESC
    LIMIT ?
  ]], { tostring(kind), tonumber(refId), limit })
end
