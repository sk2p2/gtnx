GTNX_PHONE_SRV = GTNX_PHONE_SRV or {}
local DB = GTNX_PHONE_SRV.DB
local Auth = GTNX_PHONE_SRV.Auth

GTNX_PHONE_SRV.Dispatch = GTNX_PHONE_SRV.Dispatch or {}
local D = GTNX_PHONE_SRV.Dispatch

local function cleanMsg(s)
  s = tostring(s or ''):gsub('[\r\n\t]', ' ')
  s = s:gsub('%s+', ' '):sub(1, GTNX_PHONE.cfg.dispatch.maxLen or 240)
  return s
end

function D.List(owner)
  local lim = math.max(1, math.min(120, tonumber(GTNX_PHONE.cfg.dispatch.listLimit) or 60))
  return DB.Query([[
    SELECT id, phone_number, channel, body, x, y, z, created_at
    FROM gtnx_phone_dispatch
    WHERE owner_id=?
    ORDER BY id DESC
    LIMIT ?
  ]], { owner, lim })
end

function D.Call(owner, number, channel, body, coords)
  channel = tostring(channel or '911')
  if channel ~= '911' and channel ~= '311' then channel = '911' end

  body = cleanMsg(body)
  if body == '' then return false, 'empty' end
  coords = coords or {}
  local x,y,z = tonumber(coords.x), tonumber(coords.y), tonumber(coords.z)

  DB.Execute([[
    INSERT INTO gtnx_phone_dispatch (owner_id, phone_number, channel, body, x, y, z, created_at)
    VALUES (?, ?, ?, ?, ?, ?, ?, UNIX_TIMESTAMP())
  ]], { owner, number, channel, body, x, y, z })

  -- broadcast opcional a staff/dispatch listeners (más adelante lo conectamos con gtnx_staff)
  TriggerClientEvent('gtnx:phone:push:dispatch', -1, {
    channel=channel, from=number, body=body, x=x, y=y, z=z, created_at=DB.NowUnix()
  })

  return true
end

RegisterNetEvent('gtnx:phone:dispatch:list', function(reqId)
  local src = source
  local o, _, _, err = Auth.Require(src)
  if err then TriggerClientEvent('gtnx:phone:resp', src, reqId, false, nil, err); return end
  local rows = D.List(o)
  TriggerClientEvent('gtnx:phone:resp', src, reqId, true, rows, nil)
end)

RegisterNetEvent('gtnx:phone:dispatch:call', function(body, reqId)
  local src = source
  local o, num, _, err = Auth.Require(src)
  if err then TriggerClientEvent('gtnx:phone:resp', src, reqId, false, nil, err); return end
  body = body or {}
  local ok, e = D.Call(o, num, body.channel, body.body, body.coords)
  TriggerClientEvent('gtnx:phone:resp', src, reqId, ok==true, ok and true or nil, ok and nil or e)
end)
