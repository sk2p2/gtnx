GTNX_VIP_SRV = GTNX_VIP_SRV or {}
local DB = GTNX_VIP_SRV.DB

GTNX_VIP_SRV.VIP = GTNX_VIP_SRV.VIP or {}
local V = GTNX_VIP_SRV.VIP

local C = GTNX_VIP.cfg

local function ownerIdFromSrc(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

local function audit(ev, payload)
  if GetResourceState('gtnx_audit') ~= 'started' or not exports.gtnx_audit then return end
  pcall(function() exports.gtnx_audit:Write(ev, payload) end)
end

local function metric(name, v)
  if GetResourceState('gtnx_metrics') ~= 'started' or not exports.gtnx_metrics then return end
  pcall(function() exports.gtnx_metrics:Inc('vip.'..name, v or 1) end)
end

local function isStaff(src)
  if GetResourceState('gtnx_staff')=='started' and exports.gtnx_staff then
    local ok, has = pcall(function() return exports.gtnx_staff:HasPerm(src,'staff_mode') end)
    if ok and has then return true end
  end
  return IsPlayerAceAllowed(src, C.security.staffAce) or IsPlayerAceAllowed(src, C.security.staffAce..'.*')
end

function V.GetByOwnerId(ownerId)
  local row = DB.Query([[
    SELECT tier, expires_at, updated_at
    FROM gtnx_vip
    WHERE owner_id=?
    LIMIT 1
  ]], { tostring(ownerId) })[1]

  if not row then
    return { tier='none', expires_at=nil, active=false }
  end

  local now = DB.NowUnix()
  local exp = row.expires_at and tonumber(row.expires_at) or nil
  local active = exp and (exp > now) and (row.tier ~= 'none')
  return { tier=row.tier, expires_at=exp, active=active }
end

function V.Get(src)
  return V.GetByOwnerId(ownerIdFromSrc(src))
end

function V.SetTier(actorSrcOr0, targetOwnerId, tier, days, reason)
  tier = tostring(tier or 'none')
  if not GTNX_VIP.TIERS[tier] then return false, 'bad_tier' end

  local actorSrc = tonumber(actorSrcOr0) or 0
  if actorSrc ~= 0 and not isStaff(actorSrc) then return false, 'no_perm' end

  days = tonumber(days) or C.durations[tier] or 30
  days = math.max(0, math.min(days, C.limits.maxGrantDays or 365))
  local now = DB.NowUnix()
  local expires = (tier == 'none' or days == 0) and nil or (now + (days * 86400))

  DB.Execute([[
    INSERT INTO gtnx_vip (owner_id, tier, expires_at, updated_at)
    VALUES (?, ?, ?, UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE tier=VALUES(tier), expires_at=VALUES(expires_at), updated_at=UNIX_TIMESTAMP()
  ]], { tostring(targetOwnerId), tier, expires })

  DB.Execute([[
    INSERT INTO gtnx_vip_history (owner_id, actor_owner_id, tier, days, reason, created_at)
    VALUES (?, ?, ?, ?, ?, UNIX_TIMESTAMP())
  ]], {
    tostring(targetOwnerId),
    actorSrc == 0 and 'console' or ownerIdFromSrc(actorSrc),
    tier, days, tostring(reason or 'manual')
  })

  audit('vip.set', { owner_id=targetOwnerId, tier=tier, days=days, reason=reason, actor=actorSrc })
  metric('set', 1)
  return true, expires
end

function V.Extend(actorSrcOr0, targetOwnerId, addDays, reason)
  local actorSrc = tonumber(actorSrcOr0) or 0
  if actorSrc ~= 0 and not isStaff(actorSrc) then return false, 'no_perm' end

  addDays = math.max(1, math.min(tonumber(addDays) or 30, C.limits.maxGrantDays or 365))
  local cur = V.GetByOwnerId(targetOwnerId)
  local now = DB.NowUnix()

  local tier = cur.tier or 'none'
  if tier == 'none' then return false, 'no_tier' end

  local base = (cur.expires_at and cur.expires_at > now) and cur.expires_at or now
  local expires = base + (addDays * 86400)

  DB.Execute('UPDATE gtnx_vip SET expires_at=?, updated_at=UNIX_TIMESTAMP() WHERE owner_id=?', { expires, tostring(targetOwnerId) })
  DB.Execute([[
    INSERT INTO gtnx_vip_history (owner_id, actor_owner_id, tier, days, reason, created_at)
    VALUES (?, ?, ?, ?, ?, UNIX_TIMESTAMP())
  ]], { tostring(targetOwnerId), actorSrc==0 and 'console' or ownerIdFromSrc(actorSrc), tier, addDays, tostring(reason or 'extend') })

  audit('vip.extend', { owner_id=targetOwnerId, tier=tier, addDays=addDays, actor=actorSrc })
  metric('extend', 1)
  return true, expires
end

function V.OwnerIdFromSrc(src) return ownerIdFromSrc(src) end
function V.IsStaff(src) return isStaff(src) end
