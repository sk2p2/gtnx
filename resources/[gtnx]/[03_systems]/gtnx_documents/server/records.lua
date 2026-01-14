GTNX_DOCS_SRV = GTNX_DOCS_SRV or {}
local DB = GTNX_DOCS_SRV.DB

GTNX_DOCS_SRV.Records = GTNX_DOCS_SRV.Records or {}
local Records = GTNX_DOCS_SRV.Records

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

local function hasCap(src, cap)
  if src <= 0 then return true end
  if GetResourceState('gtnx_power') == 'started' and exports.gtnx_power and exports.gtnx_power.Has then
    local ok, allowed = pcall(function() return exports.gtnx_power:Has(src, cap) end)
    if ok then return allowed == true end
  end
  return IsPlayerAceAllowed(src, cap)
end

local function clampText(s, maxLen)
  s = tostring(s or '')
  if #s > maxLen then s = s:sub(1, maxLen) end
  return s
end

function Records.List(ownerId, limit)
  limit = math.floor(math.abs(tonumber(limit) or 50))
  if limit < 1 then limit = 1 end
  if limit > 200 then limit = 200 end

  local rows = DB.Query([[
    SELECT id, rec_type, title, details, created_by, created_by_name, created_at, meta_json
    FROM gtnx_docs_records
    WHERE owner_id=?
    ORDER BY created_at DESC
    LIMIT ?
  ]], { ownerId, limit })

  local out = {}
  for _, r in ipairs(rows) do
    out[#out+1] = {
      id = tonumber(r.id),
      type = r.rec_type,
      title = r.title,
      details = r.details,
      created_by = r.created_by,
      created_by_name = r.created_by_name,
      created_at = tonumber(r.created_at) or 0,
      meta = DB.jsonDecode(r.meta_json) or {},
    }
  end
  return out
end

function Records.Add(actorSrc, ownerId, recType, title, details, meta)
  if not hasCap(actorSrc, GTNX_DOCS.cfg.perms.manageRecords) then
    return nil, 'no_perms'
  end

  local count = tonumber(DB.Scalar('SELECT COUNT(*) FROM gtnx_docs_records WHERE owner_id=?', { ownerId })) or 0
  if count >= (GTNX_DOCS.cfg.records.maxPerOwner or 200) then
    return nil, 'limit_reached'
  end

  recType = tostring(recType or 'police')
  title = clampText(title, 96)
  details = clampText(details, GTNX_DOCS.cfg.records.maxTextLen or 2000)
  meta = meta or {}

  local actorOwner = nil
  for _, id in ipairs(GetPlayerIdentifiers(actorSrc)) do
    if id:find('license:') == 1 then actorOwner = id break end
  end
  actorOwner = actorOwner or GetPlayerIdentifiers(actorSrc)[1]

  DB.Execute([[
    INSERT INTO gtnx_docs_records (owner_id, rec_type, title, details, created_by, created_by_name, created_at, meta_json)
    VALUES (?, ?, ?, ?, ?, ?, UNIX_TIMESTAMP(), ?)
  ]], { ownerId, recType, title, details, actorOwner, GetPlayerName(actorSrc) or 'staff', DB.jsonEncode(meta) })

  local id = tonumber(DB.Scalar('SELECT LAST_INSERT_ID()', {}))
  audit('docs.records.add', { actor_src=actorSrc, owner_id=ownerId, rec_id=id, rec_type=recType, title=title })
  return id
end

function Records.Delete(actorSrc, recId)
  if not hasCap(actorSrc, GTNX_DOCS.cfg.perms.manageRecords) then
    return false, 'no_perms'
  end
  recId = tonumber(recId)
  if not recId then return false, 'bad_id' end

  DB.Execute('DELETE FROM gtnx_docs_records WHERE id=?', { recId })
  audit('docs.records.delete', { actor_src=actorSrc, rec_id=recId })
  return true
end
