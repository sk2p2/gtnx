GTNX_DOCS_SRV = GTNX_DOCS_SRV or {}
local DB = GTNX_DOCS_SRV.DB
local ID = GTNX_DOCS_SRV.ID
local Licenses = GTNX_DOCS_SRV.Licenses
local Records = GTNX_DOCS_SRV.Records

GTNX_DOCS_SRV.API = GTNX_DOCS_SRV.API or {}
local API = GTNX_DOCS_SRV.API

local tokens = {}   -- token -> {ownerId, targetSrc, createdAt, data}
local cooldown = {} -- src -> lastShowUnix
local rl = {}       -- src -> {tsStart, count}

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

local function getOwnerIdFromSrc(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  local ids = GetPlayerIdentifiers(src)
  return ids[1]
end

local function hasCap(src, cap)
  if src <= 0 then return true end
  if GetResourceState('gtnx_power') == 'started' and exports.gtnx_power and exports.gtnx_power.Has then
    local ok, allowed = pcall(function() return exports.gtnx_power:Has(src, cap) end)
    if ok then return allowed == true end
  end
  return IsPlayerAceAllowed(src, cap)
end

local function rateLimit(src)
  local now = DB.NowUnix()
  local cfg = GTNX_DOCS.cfg.rateLimit
  local w = tonumber(cfg.windowSec) or 10
  local m = tonumber(cfg.maxRequests) or 12

  rl[src] = rl[src] or { tsStart = now, count = 0 }
  local a = rl[src]
  if (now - a.tsStart) > w then
    a.tsStart = now
    a.count = 0
  end
  a.count = a.count + 1
  if a.count > m then return false end
  return true
end

local function canViewRecords(viewerSrc, ownerId)
  -- si es el dueño, puede ver
  local viewerOwner = getOwnerIdFromSrc(viewerSrc)
  if viewerOwner == ownerId then return true end
  -- si tiene permiso viewRecords, puede ver
  return hasCap(viewerSrc, GTNX_DOCS.cfg.perms.viewRecords)
end

function API.Build(ownerId, viewerSrc, docType, extra)
  docType = tostring(docType or 'id') -- id, licenses, full
  local identity = ID.Get(ownerId) or { owner_id=ownerId }
  local licenses = Licenses.List(ownerId)

  local payload = {
    type = docType,
    owner_id = ownerId,
    identity = identity,
    licenses = licenses,
    records = {},
    generated_at = DB.NowUnix(),
    extra = extra or {},
  }

  if docType == 'full' then
    if canViewRecords(viewerSrc, ownerId) then
      payload.records = Records.List(ownerId, 50)
    end
  end

  return payload
end

local function genToken()
  local r = tostring(math.random(100000,999999)) .. tostring(math.random(100000,999999)) .. tostring(DB.NowUnix())
  return ('DOC-%s'):format(r)
end

function API.ShowToTarget(fromSrc, targetSrc, docType)
  if not rateLimit(fromSrc) then return false, 'rate_limited' end

  local now = DB.NowUnix()
  local last = cooldown[fromSrc] or 0
  local cd = tonumber(GTNX_DOCS.cfg.show.cooldownSec) or 2
  if (now - last) < cd then return false, 'cooldown' end
  cooldown[fromSrc] = now

  targetSrc = tonumber(targetSrc)
  if not targetSrc or targetSrc <= 0 then return false, 'bad_target' end
  if GetPlayerName(targetSrc) == nil then return false, 'target_offline' end

  local fromPed = GetPlayerPed(fromSrc)
  local toPed = GetPlayerPed(targetSrc)
  if fromPed == 0 or toPed == 0 then return false, 'bad_ped' end

  local fc = GetEntityCoords(fromPed)
  local tc = GetEntityCoords(toPed)
  local dist = #(fc - tc)
  if dist > (GTNX_DOCS.cfg.show.maxDistance or 3.0) then
    return false, 'too_far'
  end

  local ownerId = getOwnerIdFromSrc(fromSrc)
  ID.EnsureForSrc(fromSrc)

  local data = API.Build(ownerId, targetSrc, docType, { shown_by = fromSrc })

  local token = genToken()
  tokens[token] = {
    ownerId = ownerId,
    targetSrc = targetSrc,
    createdAt = now,
    data = data
  }

  TriggerClientEvent('gtnx:docs:openViewer', targetSrc, token, docType)
  audit('docs.show', { from_src=fromSrc, to_src=targetSrc, owner_id=ownerId, doc_type=docType, token=token })
  return true
end

RegisterNetEvent('gtnx:docs:reqToken', function(reqId, token)
  local src = source
  if not rateLimit(src) then
    TriggerClientEvent('gtnx:docs:respToken', src, reqId, false, nil, 'rate_limited')
    return
  end

  token = tostring(token or '')
  local t = tokens[token]
  if not t then
    TriggerClientEvent('gtnx:docs:respToken', src, reqId, false, nil, 'token_invalid')
    return
  end

  local now = DB.NowUnix()
  local ttl = tonumber(GTNX_DOCS.cfg.show.tokenTtlSec) or 12
  if (now - (t.createdAt or 0)) > ttl then
    tokens[token] = nil
    TriggerClientEvent('gtnx:docs:respToken', src, reqId, false, nil, 'token_expired')
    return
  end

  if src ~= t.targetSrc then
    TriggerClientEvent('gtnx:docs:respToken', src, reqId, false, nil, 'token_forbidden')
    return
  end

  -- one-time consume
  tokens[token] = nil
  TriggerClientEvent('gtnx:docs:respToken', src, reqId, true, t.data, nil)
end)

-- Commands
RegisterCommand(GTNX_DOCS.cfg.command.showId or 'showid', function(src, args)
  if src == 0 then return end
  local target = tonumber(args[1] or '')
  local ok, err = API.ShowToTarget(src, target, 'id')
  if not ok then TriggerClientEvent('gtnx:docs:toast', src, 'Error: '..tostring(err), 'error') end
end, false)

RegisterCommand(GTNX_DOCS.cfg.command.showLic or 'showlic', function(src, args)
  if src == 0 then return end
  local target = tonumber(args[1] or '')
  local ok, err = API.ShowToTarget(src, target, 'licenses')
  if not ok then TriggerClientEvent('gtnx:docs:toast', src, 'Error: '..tostring(err), 'error') end
end, false)

RegisterCommand(GTNX_DOCS.cfg.command.openMyDocs or 'docs', function(src)
  if src == 0 then return end
  local ownerId = getOwnerIdFromSrc(src)
  ID.EnsureForSrc(src)
  local data = API.Build(ownerId, src, 'full', { self=true })
  TriggerClientEvent('gtnx:docs:openMyDocs', src, data)
end, false)
