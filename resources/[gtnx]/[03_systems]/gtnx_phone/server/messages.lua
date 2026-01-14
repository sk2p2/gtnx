GTNX_PHONE_SRV = GTNX_PHONE_SRV or {}
local DB = GTNX_PHONE_SRV.DB
local Auth = GTNX_PHONE_SRV.Auth

GTNX_PHONE_SRV.SMS = GTNX_PHONE_SRV.SMS or {}
local SMS = GTNX_PHONE_SRV.SMS

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if exports.gtnx_audit and exports.gtnx_audit.Write then
    pcall(function() exports.gtnx_audit:Write(event, payload) end)
  end
end

local function cleanMsg(s)
  s = tostring(s or ''):gsub('[\r\n\t]', ' ')
  s = s:gsub('%s+', ' '):sub(1, GTNX_PHONE.cfg.sms.maxLen or 240)
  return s
end

local function findOwnerByNumber(number)
  number = tostring(number or '')
  if number == '' then return nil end
  local owner = DB.Scalar('SELECT owner_id FROM gtnx_phone_users WHERE phone_number=? LIMIT 1', { number })
  if owner then return tostring(owner) end
  return nil
end

local function onlineSrcByOwner(ownerId)
  for _, s in ipairs(GetPlayers()) do
    s = tonumber(s)
    if s then
      local o = Auth.GetOwnerId(s)
      if o == ownerId then return s end
    end
  end
  return nil
end

local function threadId(a, b)
  a = tostring(a); b = tostring(b)
  if a < b then return a .. '|' .. b end
  return b .. '|' .. a
end

function SMS.Threads(owner)
  local lim = math.max(1, math.min(100, tonumber(GTNX_PHONE.cfg.sms.maxPerThread) or 200))
  return DB.Query([[
    SELECT t.thread_id, t.peer_number, t.last_message, t.last_at, t.unread
    FROM gtnx_phone_threads t
    WHERE t.owner_id=?
    ORDER BY t.last_at DESC
    LIMIT ?
  ]], { owner, lim })
end

function SMS.Messages(owner, thread)
  local lim = 120
  return DB.Query([[
    SELECT id, thread_id, sender_number, receiver_number, body, created_at
    FROM gtnx_phone_messages
    WHERE owner_id=? AND thread_id=?
    ORDER BY id DESC
    LIMIT ?
  ]], { owner, thread, lim })
end

local function upsertThread(owner, tId, peerNumber, lastMsg, ts, unreadDelta)
  unreadDelta = tonumber(unreadDelta) or 0
  DB.Execute([[
    INSERT INTO gtnx_phone_threads (owner_id, thread_id, peer_number, last_message, last_at, unread)
    VALUES (?, ?, ?, ?, ?, ?)
    ON DUPLICATE KEY UPDATE
      peer_number=VALUES(peer_number),
      last_message=VALUES(last_message),
      last_at=VALUES(last_at),
      unread = GREATEST(0, unread + VALUES(unread))
  ]], { owner, tId, peerNumber, lastMsg, ts, unreadDelta })
end

function SMS.Send(fromOwner, fromNumber, toNumber, body)
  body = cleanMsg(body)
  toNumber = tostring(toNumber or '')
  if body == '' or toNumber == '' then return false, 'bad_params' end

  local toOwner = findOwnerByNumber(toNumber)
  if not toOwner then return false, 'number_not_found' end

  local tId = threadId(fromNumber, toNumber)
  local ts = DB.NowUnix()

  -- Guardamos 2 copias: en inbox del sender y del receiver (owner_id diferente)
  DB.Execute([[
    INSERT INTO gtnx_phone_messages (owner_id, thread_id, sender_number, receiver_number, body, created_at)
    VALUES (?, ?, ?, ?, ?, UNIX_TIMESTAMP())
  ]], { fromOwner, tId, fromNumber, toNumber, body })

  DB.Execute([[
    INSERT INTO gtnx_phone_messages (owner_id, thread_id, sender_number, receiver_number, body, created_at)
    VALUES (?, ?, ?, ?, ?, UNIX_TIMESTAMP())
  ]], { toOwner, tId, fromNumber, toNumber, body })

  upsertThread(fromOwner, tId, toNumber, body, ts, 0)
  upsertThread(toOwner, tId, fromNumber, body, ts, 1)

  audit('phone.sms.send', { from_owner=fromOwner, from=fromNumber, to=toNumber })

  -- realtime push al receptor si está online
  local toSrc = onlineSrcByOwner(toOwner)
  if toSrc then
    TriggerClientEvent('gtnx:phone:push:sms', toSrc, {
      thread_id=tId, from=fromNumber, to=toNumber, body=body, created_at=ts
    })
  end

  return true
end

function SMS.MarkRead(owner, tId)
  DB.Execute('UPDATE gtnx_phone_threads SET unread=0 WHERE owner_id=? AND thread_id=?', { owner, tId })
  return true
end

-- Net
RegisterNetEvent('gtnx:phone:sms:threads', function(reqId)
  local src = source
  local o, num, _, err = Auth.Require(src)
  if err then TriggerClientEvent('gtnx:phone:resp', src, reqId, false, nil, err); return end
  local rows = SMS.Threads(o)
  TriggerClientEvent('gtnx:phone:resp', src, reqId, true, rows, nil)
end)

RegisterNetEvent('gtnx:phone:sms:messages', function(body, reqId)
  local src = source
  local o, _, _, err = Auth.Require(src)
  if err then TriggerClientEvent('gtnx:phone:resp', src, reqId, false, nil, err); return end
  body = body or {}
  local tId = tostring(body.thread_id or '')
  if tId == '' then TriggerClientEvent('gtnx:phone:resp', src, reqId, false, nil, 'bad_thread'); return end
  local rows = SMS.Messages(o, tId)
  TriggerClientEvent('gtnx:phone:resp', src, reqId, true, rows, nil)
end)

RegisterNetEvent('gtnx:phone:sms:send', function(body, reqId)
  local src = source
  local o, num, _, err = Auth.Require(src)
  if err then TriggerClientEvent('gtnx:phone:resp', src, reqId, false, nil, err); return end
  body = body or {}
  local ok, e = SMS.Send(o, num, body.to, body.body)
  TriggerClientEvent('gtnx:phone:resp', src, reqId, ok==true, ok and true or nil, ok and nil or e)
end)

RegisterNetEvent('gtnx:phone:sms:read', function(body, reqId)
  local src = source
  local o, _, _, err = Auth.Require(src)
  if err then TriggerClientEvent('gtnx:phone:resp', src, reqId, false, nil, err); return end
  body = body or {}
  local ok, e = SMS.MarkRead(o, tostring(body.thread_id or ''))
  TriggerClientEvent('gtnx:phone:resp', src, reqId, ok==true, ok and true or nil, ok and nil or e)
end)
