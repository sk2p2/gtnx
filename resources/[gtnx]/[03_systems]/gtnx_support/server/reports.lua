GTNX_SUPPORT_SRV = GTNX_SUPPORT_SRV or {}
local DB = GTNX_SUPPORT_SRV.DB
local SLA = GTNX_SUPPORT_SRV.SLA

GTNX_SUPPORT_SRV.Reports = GTNX_SUPPORT_SRV.Reports or {}
local R = GTNX_SUPPORT_SRV.Reports

local isStaff = GTNX_SUPPORT_SRV.IsStaff
local ownerId = GTNX_SUPPORT_SRV.OwnerId

local function cleanText(s)
  s = tostring(s or ''):gsub('[\r\n\t]', ' ')
  s = s:gsub('%s+',' ')
  return s
end

local function hook(ev, payload)
  if not GTNX_SUPPORT.cfg.hooks.enable then return end
  TriggerEvent('gtnx:support:hook', ev, payload)
end

function R.Create(src, targetId, category, text)
  category = tostring(category or 'other')
  text = cleanText(text)

  local minL = GTNX_SUPPORT.cfg.text.minLen or 8
  local maxL = GTNX_SUPPORT.cfg.text.maxLen or 320
  if #text < minL then return false, 'too_short' end
  if #text > maxL then text = text:sub(1, maxL) end

  local oid = ownerId(src)
  local openCount = DB.Scalar('SELECT COUNT(*) FROM gtnx_support_reports WHERE reporter_owner_id=? AND status IN ("open","review")', { oid }) or 0
  if tonumber(openCount) >= (GTNX_SUPPORT.cfg.reports.maxOpenPerPlayer or 4) then
    return false, 'too_many_open'
  end

  targetId = tonumber(targetId) or 0
  local targetOwner = nil
  if targetId > 0 and GetPlayerName(targetId) ~= nil then
    targetOwner = ownerId(targetId)
  end

  DB.Execute([[
    INSERT INTO gtnx_support_reports
      (reporter_owner_id, reporter_src_last_seen, target_src, target_owner_id,
       category, status, summary, messages_json, assigned_owner_id,
       created_at, updated_at)
    VALUES
      (?, ?, ?, ?, ?, 'open', ?, ?, NULL, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
  ]], {
    oid, tonumber(src),
    targetId > 0 and targetId or nil,
    targetOwner,
    ('Report (%s)'):format(category),
    json.encode({ { by='player', owner_id=oid, text=text, at=DB.NowUnix() } })
  })

  local id = DB.Scalar('SELECT LAST_INSERT_ID()', {})
  hook('report.create', { id=id, reporter_owner_id=oid, category=category, target_src=targetId, text=text })
  return true, tonumber(id)
end

function R.AddMessage(src, id, text)
  id = tonumber(id); if not id then return false, 'bad_id' end
  text = cleanText(text)
  if #text < 2 then return false, 'too_short' end
  if #text > (GTNX_SUPPORT.cfg.text.maxLen or 320) then text = text:sub(1, GTNX_SUPPORT.cfg.text.maxLen or 320) end

  local row = DB.Query('SELECT reporter_owner_id, messages_json, status FROM gtnx_support_reports WHERE id=? LIMIT 1', { id })[1]
  if not row then return false, 'not_found' end

  local oid = ownerId(src)
  local staff = isStaff(src)

  if row.reporter_owner_id ~= oid and not staff then
    return false, 'no_access'
  end

  local msgs = {}
  local ok, decoded = pcall(function() return json.decode(row.messages_json or '[]') end)
  if ok and type(decoded) == 'table' then msgs = decoded end

  msgs[#msgs+1] = {
    by = staff and 'staff' or 'player',
    owner_id = oid,
    text = text,
    at = DB.NowUnix()
  }

  DB.Execute([[
    UPDATE gtnx_support_reports
    SET messages_json=?, status=CASE WHEN status='closed' THEN 'open' ELSE status END,
        updated_at=UNIX_TIMESTAMP(), reporter_src_last_seen=?
    WHERE id=?
  ]], { json.encode(msgs), tonumber(src), id })

  SLA.TouchFirstResponse('gtnx_support_reports', id, staff)
  hook('report.message', { id=id, by=staff and 'staff' or 'player', owner_id=oid, text=text })
  return true
end

function R.SetStatus(staffSrc, id, status)
  if not isStaff(staffSrc) then return false, 'no_perm' end
  id = tonumber(id); if not id then return false, 'bad_id' end
  status = tostring(status or 'open')

  DB.Execute('UPDATE gtnx_support_reports SET status=?, updated_at=UNIX_TIMESTAMP() WHERE id=?', { status, id })
  if status == 'closed' then
    SLA.TouchResolved('gtnx_support_reports', id)
  end
  hook('report.status', { id=id, status=status, by=ownerId(staffSrc) })
  return true
end

function R.Assign(staffSrc, id, staffOwnerId)
  if not isStaff(staffSrc) then return false, 'no_perm' end
  id = tonumber(id); if not id then return false, 'bad_id' end
  staffOwnerId = tostring(staffOwnerId or '')
  if staffOwnerId == '' then return false, 'bad_target' end

  DB.Execute('UPDATE gtnx_support_reports SET assigned_owner_id=?, updated_at=UNIX_TIMESTAMP() WHERE id=?', { staffOwnerId, id })
  hook('report.assign', { id=id, assigned_owner_id=staffOwnerId, by=ownerId(staffSrc) })
  return true
end

function R.ListMine(src)
  local oid = ownerId(src)
  return DB.Query([[
    SELECT id, category, status, summary, target_src, created_at, updated_at, first_staff_reply_at, resolved_at
    FROM gtnx_support_reports
    WHERE reporter_owner_id=?
    ORDER BY id DESC
    LIMIT 25
  ]], { oid })
end

function R.ListOpenForStaff()
  return DB.Query([[
    SELECT id, reporter_owner_id, category, status, summary, target_src, target_owner_id, assigned_owner_id,
           created_at, updated_at, first_staff_reply_at
    FROM gtnx_support_reports
    WHERE status IN ('open','review')
    ORDER BY created_at ASC
    LIMIT 100
  ]], {})
end

function R.Get(staffOrOwnerSrc, id)
  id = tonumber(id); if not id then return nil end
  local row = DB.Query('SELECT * FROM gtnx_support_reports WHERE id=? LIMIT 1', { id })[1]
  if not row then return nil end
  local oid = ownerId(staffOrOwnerSrc)
  if row.reporter_owner_id ~= oid and not isStaff(staffOrOwnerSrc) then return nil end
  return row
end
