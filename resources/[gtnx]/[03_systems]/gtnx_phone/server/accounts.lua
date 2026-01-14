GTNX_PHONE_SRV = GTNX_PHONE_SRV or {}
local DB = GTNX_PHONE_SRV.DB

GTNX_PHONE_SRV.Auth = GTNX_PHONE_SRV.Auth or {}
local Auth = GTNX_PHONE_SRV.Auth

local rl = {} -- src -> {ts,c}

local function rateLimit(src)
  local now = DB.NowUnix()
  local w = tonumber(GTNX_PHONE.cfg.rateLimit.windowSec) or 10
  local m = tonumber(GTNX_PHONE.cfg.rateLimit.maxReq) or 28
  rl[src] = rl[src] or {ts=now,c=0}
  local a = rl[src]
  if (now - a.ts) > w then a.ts=now a.c=0 end
  a.c = a.c + 1
  return a.c <= m
end

local function ownerId(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if exports.gtnx_audit and exports.gtnx_audit.Write then
    pcall(function() exports.gtnx_audit:Write(event, payload) end)
  end
end

local function genNumber()
  local min = tonumber(GTNX_PHONE.cfg.numbers.min) or 1000000
  local max = tonumber(GTNX_PHONE.cfg.numbers.max) or 9999999
  local prefix = tostring(GTNX_PHONE.cfg.numbers.countryPrefix or '54')
  local raw = math.random(min, max)
  return prefix .. tostring(raw)
end

function Auth.EnsureUser(src)
  local o = ownerId(src)
  local row = DB.Query('SELECT phone_number, settings_json FROM gtnx_phone_users WHERE owner_id=?', { o })[1]

  if row and row.phone_number then
    return o, tostring(row.phone_number), DB.jsonDecode(row.settings_json) or { handle=nil }
  end

  -- generate unique number
  local num = genNumber()
  local tries = 0
  while tries < 25 do
    local exists = DB.Scalar('SELECT owner_id FROM gtnx_phone_users WHERE phone_number=? LIMIT 1', { num })
    if not exists then break end
    num = genNumber()
    tries = tries + 1
  end

  local settings = { handle = nil }
  DB.Execute('INSERT INTO gtnx_phone_users (owner_id, phone_number, settings_json, created_at, updated_at) VALUES (?, ?, ?, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())',
    { o, num, DB.jsonEncode(settings) })
  audit('phone.user.create', { owner_id=o, phone_number=num })
  return o, num, settings
end

function Auth.Require(src)
  if not rateLimit(src) then return nil, nil, nil, 'rate_limited' end
  local o, num, settings = Auth.EnsureUser(src)
  return o, num, settings, nil
end

function Auth.GetOwnerId(src) return ownerId(src) end

RegisterNetEvent('gtnx:phone:uiOpen', function()
  local src = source
  local o, num, settings, err = Auth.Require(src)
  if err then
    TriggerClientEvent('gtnx:phone:notify', src, 'Rate limit.', 'error')
    return
  end

  local contacts = GTNX_PHONE_SRV.Contacts.List(o)
  local threads = GTNX_PHONE_SRV.SMS.Threads(o)
  local tw = GTNX_PHONE_SRV.Twitter.Feed(GTNX_PHONE.cfg.twatter.feedLimit)
  local ads = GTNX_PHONE_SRV.Ads.List()
  local dispatch = GTNX_PHONE_SRV.Dispatch.List(o)

  TriggerClientEvent('gtnx:phone:uiData', src, {
    title = GTNX_PHONE.cfg.ui.title,
    me = { number=num, handle=(settings and settings.handle) or '' },
    contacts = contacts,
    threads = threads,
    tw = tw,
    ads = ads,
    dispatch = dispatch,
  })
end)


AddEventHandler('playerDropped', function()
  rl[source] = nil
end)
