GTNX_PHONE_SRV = GTNX_PHONE_SRV or {}
local DB = GTNX_PHONE_SRV.DB
local Auth = GTNX_PHONE_SRV.Auth

GTNX_PHONE_SRV.Twitter = GTNX_PHONE_SRV.Twitter or {}
local Tw = GTNX_PHONE_SRV.Twitter

local function cleanPost(s)
  s = tostring(s or ''):gsub('[\r\n\t]', ' ')
  s = s:gsub('%s+', ' '):sub(1, GTNX_PHONE.cfg.twatter.maxLen or 200)
  return s
end

local function defaultHandle(number)
  return 'user' .. tostring(number or ''):sub(-4)
end

function Tw.GetSettings(owner)
  local row = DB.Query('SELECT settings_json FROM gtnx_phone_users WHERE owner_id=?', { owner })[1]
  local st = row and DB.jsonDecode(row.settings_json) or {}
  return st or {}
end

function Tw.SetHandle(owner, handle)
  handle = tostring(handle or ''):gsub('%s+',''):sub(1, 20)
  if handle == '' then return false, 'bad_handle' end
  if handle:find('[^%w_%.%-]') then return false, 'bad_chars' end

  -- unique
  local exists = DB.Scalar('SELECT owner_id FROM gtnx_phone_users WHERE JSON_EXTRACT(settings_json, "$.handle") = ? LIMIT 1', { handle })
  if exists and tostring(exists) ~= owner then return false, 'handle_taken' end

  local st = Tw.GetSettings(owner)
  st.handle = handle
  DB.Execute('UPDATE gtnx_phone_users SET settings_json=?, updated_at=UNIX_TIMESTAMP() WHERE owner_id=?',
    { DB.jsonEncode(st), owner })
  return true
end

function Tw.Feed(limit)
  limit = math.max(1, math.min(120, tonumber(limit) or (GTNX_PHONE.cfg.twatter.feedLimit or 60)))
  return DB.Query([[
    SELECT id, handle, phone_number, body, created_at
    FROM gtnx_phone_twatter
    ORDER BY id DESC
    LIMIT ?
  ]], { limit })
end

function Tw.Post(owner, number, body)
  body = cleanPost(body)
  if body == '' then return false, 'empty' end

  local st = Tw.GetSettings(owner)
  local handle = st.handle or defaultHandle(number)

  DB.Execute('INSERT INTO gtnx_phone_twatter (owner_id, handle, phone_number, body, created_at) VALUES (?, ?, ?, ?, UNIX_TIMESTAMP())',
    { owner, handle, number, body })

  return true
end

RegisterNetEvent('gtnx:phone:tw:feed', function(reqId)
  local src = source
  local o, _, _, err = Auth.Require(src)
  if err then TriggerClientEvent('gtnx:phone:resp', src, reqId, false, nil, err); return end
  local rows = Tw.Feed(GTNX_PHONE.cfg.twatter.feedLimit)
  TriggerClientEvent('gtnx:phone:resp', src, reqId, true, rows, nil)
end)

RegisterNetEvent('gtnx:phone:tw:handle', function(body, reqId)
  local src = source
  local o, _, _, err = Auth.Require(src)
  if err then TriggerClientEvent('gtnx:phone:resp', src, reqId, false, nil, err); return end
  body = body or {}
  local ok, e = Tw.SetHandle(o, body.handle)
  TriggerClientEvent('gtnx:phone:resp', src, reqId, ok==true, ok and true or nil, ok and nil or e)
end)

RegisterNetEvent('gtnx:phone:tw:post', function(body, reqId)
  local src = source
  local o, num, _, err = Auth.Require(src)
  if err then TriggerClientEvent('gtnx:phone:resp', src, reqId, false, nil, err); return end
  body = body or {}
  local ok, e = Tw.Post(o, num, body.body)
  TriggerClientEvent('gtnx:phone:resp', src, reqId, ok==true, ok and true or nil, ok and nil or e)
end)
