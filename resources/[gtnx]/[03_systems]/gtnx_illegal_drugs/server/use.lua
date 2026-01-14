GTNX_DRUGS_SRV = GTNX_DRUGS_SRV or {}
local DB = GTNX_DRUGS_SRV.DB
local Effects = GTNX_DRUGS_SRV.Effects

GTNX_DRUGS_SRV.Use = GTNX_DRUGS_SRV.Use or {}
local Use = GTNX_DRUGS_SRV.Use

local rl = {} -- src -> {tsStart,count}

local function rateLimit(src)
  local now = DB.NowUnix()
  local cfg = GTNX_DRUGS.cfg.rateLimit
  local w = tonumber(cfg.windowSec) or 10
  local m = tonumber(cfg.maxReq) or 18
  rl[src] = rl[src] or {tsStart=now,count=0}
  local a = rl[src]
  if (now - a.tsStart) > w then a.tsStart=now a.count=0 end
  a.count = a.count + 1
  return a.count <= m
end

local function hasInv()
  return GetResourceState('gtnx_inventory') == 'started' and exports.gtnx_inventory ~= nil
end

local function consumeItem(src, item, qty)
  if not hasInv() then return false, 'no_inventory' end
  local ok, err = pcall(function()
    return exports.gtnx_inventory:RemoveItem(src, item, qty or 1, { reason='drug_use' })
  end)
  if not ok then return false, 'inv_fail' end
  if err == false then return false, 'no_item' end
  return true
end

function Use.TryUse(src, drugKey)
  if not rateLimit(src) then return false, 'rate_limited' end

  drugKey = tostring(drugKey or '')
  local d = (GTNX_DRUGS.cfg.drugs or {})[drugKey]
  if not d or not d.use or not d.use.item then return false, 'drug_not_found' end

  local item = tostring(d.use.item):lower()

  local okConsume, err = consumeItem(src, item, 1)
  if not okConsume then return false, err end

  local okFx, errFx = Effects.ApplyUse(src, drugKey, item, d.use.effects or {})
  if not okFx then
    -- best effort refund (if effect denied)
    if hasInv() then
      pcall(function() exports.gtnx_inventory:GiveItem(src, item, 1, { reason='drug_refund' }) end)
    end
    return false, errFx
  end

  return true
end

RegisterNetEvent('gtnx:drugs:use', function(drugKey, reqId)
  local src = source
  local ok, err = Use.TryUse(src, drugKey)
  TriggerClientEvent('gtnx:drugs:useResp', src, reqId, ok==true, ok and true or nil, ok and nil or err)
end)
