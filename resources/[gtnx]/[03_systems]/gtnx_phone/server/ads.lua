GTNX_PHONE_SRV = GTNX_PHONE_SRV or {}
local DB = GTNX_PHONE_SRV.DB
local Auth = GTNX_PHONE_SRV.Auth

GTNX_PHONE_SRV.Ads = GTNX_PHONE_SRV.Ads or {}
local Ads = GTNX_PHONE_SRV.Ads

local function cleanAd(s)
  s = tostring(s or ''):gsub('[\r\n\t]', ' ')
  s = s:gsub('%s+', ' '):sub(1, GTNX_PHONE.cfg.ads.maxLen or 220)
  return s
end

local function purgeExpired()
  local ttl = tonumber(GTNX_PHONE.cfg.ads.ttlHours) or 12
  DB.Execute('DELETE FROM gtnx_phone_ads WHERE created_at < (UNIX_TIMESTAMP() - (? * 3600))', { ttl })
end

function Ads.List()
  purgeExpired()
  local lim = math.max(1, math.min(120, tonumber(GTNX_PHONE.cfg.ads.listLimit) or 60))
  return DB.Query([[
    SELECT id, phone_number, body, created_at
    FROM gtnx_phone_ads
    ORDER BY id DESC
    LIMIT ?
  ]], { lim })
end

function Ads.Post(owner, number, body)
  body = cleanAd(body)
  if body == '' then return false, 'empty' end
  DB.Execute('INSERT INTO gtnx_phone_ads (owner_id, phone_number, body, created_at) VALUES (?, ?, ?, UNIX_TIMESTAMP())',
    { owner, number, body })
  return true
end

RegisterNetEvent('gtnx:phone:ads:list', function(reqId)
  local src = source
  local _, _, _, err = Auth.Require(src)
  if err then TriggerClientEvent('gtnx:phone:resp', src, reqId, false, nil, err); return end
  local rows = Ads.List()
  TriggerClientEvent('gtnx:phone:resp', src, reqId, true, rows, nil)
end)

RegisterNetEvent('gtnx:phone:ads:post', function(body, reqId)
  local src = source
  local o, num, _, err = Auth.Require(src)
  if err then TriggerClientEvent('gtnx:phone:resp', src, reqId, false, nil, err); return end
  body = body or {}
  local ok, e = Ads.Post(o, num, body.body)
  TriggerClientEvent('gtnx:phone:resp', src, reqId, ok==true, ok and true or nil, ok and nil or e)
end)
