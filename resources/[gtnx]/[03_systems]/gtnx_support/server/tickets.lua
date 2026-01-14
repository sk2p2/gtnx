GTNX_SUPPORT_SRV = GTNX_SUPPORT_SRV or {}
local DB = GTNX_SUPPORT_SRV.DB
local SLA = GTNX_SUPPORT_SRV.SLA

GTNX_SUPPORT_SRV.Tickets = GTNX_SUPPORT_SRV.Tickets or {}
local T = GTNX_SUPPORT_SRV.Tickets

local function ownerId(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

local function cleanText(s)
  s = tostring(s or ''):gsub('[\r\n\t]', ' ')
  s = s:gsub('%s+',' ')
  return s
end

local function isStaff(src)
  if GetResourceState('gtnx_staff') == 'started' and exports.gtnx_staff then
    local ok, has = pcall(function() return exports.gtnx_staff:HasPerm(src, 'staff_mode') end)
    if ok and has == true then return true end
  end
  if GetResourceState('gtnx_power') == 'started' and exports.gtnx_power then
    local ok, has = pcall(function() return exports.gtnx_power:HasPermission(src, 'support.staff') end)
    if ok and has == true then return true end
  end
  return IsPlayerAceAllowed(src, GTNX_SUPPORT.cfg.permissions.aceStaff)
end

local function audit(ev, payload)
  if GetResourceState('gtnx_audit') ~= 'started' or not exports.gtnx_audit then return end
  pcall(function() exports.gtnx_audit:Write(ev, payload) end)
end

local function hook(ev, payload)
  if not GTNX_SUPPORT.cfg.hooks.enable then return end
  TriggerEvent('gtnx:support:hook', ev, payload)
end

function T.Create(src, category, priority, text)
  category = tostring(category or 'ooc')
  priority = tostring(priority or 'normal')
  text = cleanText(text)

  local minL = GTNX_SUPPORT.cfg.text.minLen or 8
  local maxL = GTNX_SUPPORT.cfg.text.maxLen or 320
  if #text < minL then return false, 'too_short' end
  if #text > maxL then text = text:sub(1, maxL) end

  -- max open
  local oid = ownerId(src)
  local openCount = DB.Scalar('SELECT COUNT(*) FROM gtnx_support_tickets WHERE owner_id=? AND status IN ("open","waiting")', { oid }) or 0
  if tonumber(openCount) >= (GTNX_SUPPORT.cfg.tickets.maxOpenPerPlayer or 3) then
    return false, 'too_many_open'
  end

  DB.Execute([[
    INSERT INTO gtnx_support_tickets
      (owner_id, src_last_seen, category, priority, status, subject, messages_json, assigned_owner_id,
       created_at, updated_at)
    VALUES
      (?, ?, ?, ?, 'open', ?, ?, NULL, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
  ]], {
    oid, tonumber(src),
    category, priority,
    ('Ticket (%s)'):format(category),
    json.encode({ { by='player', owner_id=oid, text=text, at=DB.NowUnix() } })
  })

  local id = DB.Scalar('SELECT LAST_INSERT_ID()', {})
  audit('support.ticket.create', { id=id, owner_id=oid, category=category, priority=priority })
  hook('ticket.create', { id=id, owner_id=oid, category=category, priority=priority, text=text })
  return true, tonumber(id)
end

function T.AddMessage(src, id, text)
  id = tonumber(id)
  if not id then return false, 'bad_id' end
  text = cleanText(text)

  local minL = 2
  local maxL = GTNX_SUPPORT.cfg.text.maxLen or 320
  if #text < minL then return false, 'too_short' end
  if #text > maxL then text = text:sub(1, maxL) end

  local row = DB.Query('SELECT owner_id, messages_json, status, assigned_owner_id FROM gtnx_support_tickets WHERE id=? LIMIT 1', { id })[1]
  if not row then return false, 'not_found' end

  local oid = ownerId(src)
  local staff = isStaff(src)

  if (row.owner_id ~= oid) and not staff then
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
    UPDATE gtnx_support_tickets
    SET messages_json=?, status=CASE WHEN status='closed' THEN 'open' ELSE status END,
        updated_at=UNIX_TIMESTAMP(), src_last_seen=?
    WHERE id=?
  ]], { json.encode(msgs), tonumber(src), id })

  SLA.TouchFirstResponse('gtnx_support_tickets', id, staff)

  hook('ticket.message', { id=id, by=staff and 'staff' or 'player', owner_id=oid, text=text })
  return true
end

function T.SetStatus(staffSrc, id, status)
  if not isStaff(staffSrc) then return false, 'no_perm' end
  id = tonumber(id)
  status = tostring(status or 'open')
  if not id then return false, 'bad_id' end

  DB.Execute('UPDATE gtnx_support_tickets SET status=?, updated_at=UNIX_TIMESTAMP() WHERE id=?', { status, id })
  if status == 'closed' then
    SLA.TouchResolved('gtnx_support_tickets', id)
  end
  hook('ticket.status', { id=id, status=status, by=ownerId(staffSrc) })
  return true
end

function T.Assign(staffSrc, id, targetStaffOwnerId)
  if not isStaff(staffSrc) then return false, 'no_perm' end
  id = tonumber(id); if not id then return false, 'bad_id' end
  targetStaffOwnerId = tostring(targetStaffOwnerId or '')
  if targetStaffOwnerId == '' then return false, 'bad_target' end

  DB.Execute([[
    UPDATE gtnx_support_tickets
    SET assigned_owner_id=?, updated_at=UNIX_TIMESTAMP()
    WHERE id=?
  ]], { targetStaffOwnerId, id })

  hook('ticket.assign', { id=id, assigned_owner_id=targetStaffOwnerId, by=ownerId(staffSrc) })
  return true
end

function T.ListForPlayer(src)
  local oid = ownerId(src)
  return DB.Query([[
    SELECT id, category, priority, status, subject, assigned_owner_id, created_at, updated_at,
           first_staff_reply_at, resolved_at
    FROM gtnx_support_tickets
    WHERE owner_id=?
    ORDER BY id DESC
    LIMIT 25
  ]], { oid })
end

function T.ListOpenForStaff()
  return DB.Query([[
    SELECT id, owner_id, category, priority, status, subject, assigned_owner_id, created_at, updated_at,
           first_staff_reply_at
    FROM gtnx_support_tickets
    WHERE status IN ('open','waiting')
    ORDER BY
      CASE priority
        WHEN 'urgent' THEN 1
        WHEN 'high' THEN 2
        WHEN 'normal' THEN 3
        ELSE 4
      END,
      created_at ASC
    LIMIT 100
  ]], {})
end

function T.Get(staffOrOwnerSrc, id)
  id = tonumber(id); if not id then return nil end
  local row = DB.Query('SELECT * FROM gtnx_support_tickets WHERE id=? LIMIT 1', { id })[1]
  if not row then return nil end
  local oid = ownerId(staffOrOwnerSrc)
  if row.owner_id ~= oid and not isStaff(staffOrOwnerSrc) then return nil end
  return row
end

GTNX_SUPPORT_SRV.IsStaff = isStaff
GTNX_SUPPORT_SRV.OwnerId = ownerId
