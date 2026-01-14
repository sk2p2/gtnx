GTNX_DOCS_SRV = GTNX_DOCS_SRV or {}
local DB = GTNX_DOCS_SRV.DB

GTNX_DOCS_SRV.Licenses = GTNX_DOCS_SRV.Licenses or {}
local Licenses = GTNX_DOCS_SRV.Licenses

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

local function hasCap(src, cap)
  if src <= 0 then return true end
  if GetResourceState('gtnx_power') == 'started' and exports.gtnx_power and exports.gtnx_power.Has then
    local ok, allowed = pcall(function() return exports.gtnx_power:Has(src, cap) end)
    if ok then return allowed == true end
  end
  return IsPlayerAceAllowed(src, cap)
end

local function now() return DB.NowUnix() end

local function normKind(kind)
  kind = tostring(kind or ''):lower()
  if kind == '' then return nil end
  if not GTNX_DOCS.cfg.licenseKinds[kind] then return nil end
  return kind
end

function Licenses.List(ownerId)
  local rows = DB.Query([[
    SELECT kind, status, issued_at, expires_at, points, meta_json, updated_at
    FROM gtnx_docs_licenses
    WHERE owner_id=?
    ORDER BY kind ASC
  ]], { ownerId })

  local out = {}
  for _, r in ipairs(rows) do
    out[#out+1] = {
      kind = r.kind,
      label = (GTNX_DOCS.cfg.licenseKinds[r.kind] and GTNX_DOCS.cfg.licenseKinds[r.kind].label) or r.kind,
      status = r.status,
      issued_at = tonumber(r.issued_at) or 0,
      expires_at = tonumber(r.expires_at) or 0,
      points = tonumber(r.points) or 0,
      meta = DB.jsonDecode(r.meta_json) or {},
      updated_at = tonumber(r.updated_at) or 0,
    }
  end
  return out
end

function Licenses.Get(ownerId, kind)
  kind = normKind(kind)
  if not kind then return nil end
  local rows = DB.Query([[
    SELECT kind, status, issued_at, expires_at, points, meta_json, updated_at
    FROM gtnx_docs_licenses
    WHERE owner_id=? AND kind=?
    LIMIT 1
  ]], { ownerId, kind })
  if not rows or #rows == 0 then return nil end
  local r = rows[1]
  return {
    kind = r.kind,
    label = (GTNX_DOCS.cfg.licenseKinds[r.kind] and GTNX_DOCS.cfg.licenseKinds[r.kind].label) or r.kind,
    status = r.status,
    issued_at = tonumber(r.issued_at) or 0,
    expires_at = tonumber(r.expires_at) or 0,
    points = tonumber(r.points) or 0,
    meta = DB.jsonDecode(r.meta_json) or {},
    updated_at = tonumber(r.updated_at) or 0,
  }
end

function Licenses.Grant(actorSrc, ownerId, kind, expiresDays, meta)
  if not hasCap(actorSrc, GTNX_DOCS.cfg.perms.manageLicenses) then
    return false, 'no_perms'
  end
  kind = normKind(kind)
  if not kind then return false, 'bad_kind' end

  local cfg = GTNX_DOCS.cfg.licenseKinds[kind]
  local d = tonumber(expiresDays) or cfg.defaultExpiresDays or 365
  if d < 1 then d = 1 end
  if d > 3650 then d = 3650 end

  local iat = now()
  local eat = iat + (d * 86400)

  DB.Execute([[
    INSERT INTO gtnx_docs_licenses (owner_id, kind, status, issued_at, expires_at, points, meta_json, created_at, updated_at)
    VALUES (?, ?, 'valid', ?, ?, 0, ?, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE
      status='valid',
      issued_at=VALUES(issued_at),
      expires_at=VALUES(expires_at),
      meta_json=VALUES(meta_json),
      updated_at=UNIX_TIMESTAMP()
  ]], { ownerId, kind, iat, eat, DB.jsonEncode(meta or {}) })

  audit('docs.license.grant', { actor_src=actorSrc, owner_id=ownerId, kind=kind, expires_at=eat })
  return true
end

function Licenses.Revoke(actorSrc, ownerId, kind, reason)
  if not hasCap(actorSrc, GTNX_DOCS.cfg.perms.manageLicenses) then
    return false, 'no_perms'
  end
  kind = normKind(kind)
  if not kind then return false, 'bad_kind' end
  reason = tostring(reason or 'revoked')

  DB.Execute([[
    INSERT INTO gtnx_docs_licenses (owner_id, kind, status, issued_at, expires_at, points, meta_json, created_at, updated_at)
    VALUES (?, ?, 'revoked', 0, 0, 0, ?, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE
      status='revoked',
      expires_at=0,
      meta_json=VALUES(meta_json),
      updated_at=UNIX_TIMESTAMP()
  ]], { ownerId, kind, DB.jsonEncode({ reason=reason }) })

  audit('docs.license.revoke', { actor_src=actorSrc, owner_id=ownerId, kind=kind, reason=reason })
  return true
end

function Licenses.AddPoints(actorSrc, ownerId, kind, points)
  if not hasCap(actorSrc, GTNX_DOCS.cfg.perms.manageLicenses) then
    return false, 'no_perms'
  end
  kind = normKind(kind)
  if not kind then return false, 'bad_kind' end

  points = math.floor(tonumber(points) or 0)
  if points == 0 then return true end

  local cfg = GTNX_DOCS.cfg.licenseKinds[kind]
  local maxP = tonumber(cfg.pointsMax or 0)

  DB.Transaction(function(tx)
    local row = tx.Query('SELECT points, status FROM gtnx_docs_licenses WHERE owner_id=? AND kind=? FOR UPDATE', { ownerId, kind })
    if not row or #row == 0 then
      tx.Execute([[
        INSERT INTO gtnx_docs_licenses (owner_id, kind, status, issued_at, expires_at, points, meta_json, created_at, updated_at)
        VALUES (?, ?, 'valid', UNIX_TIMESTAMP(), 0, ?, ?, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
      ]], { ownerId, kind, math.max(0, points), DB.jsonEncode({}) })
      return
    end

    local cur = tonumber(row[1].points) or 0
    local newP = cur + points
    if newP < 0 then newP = 0 end
    if maxP > 0 and newP > maxP then newP = maxP end

    tx.Execute('UPDATE gtnx_docs_licenses SET points=?, updated_at=UNIX_TIMESTAMP() WHERE owner_id=? AND kind=?', { newP, ownerId, kind })
  end)

  audit('docs.license.points', { actor_src=actorSrc, owner_id=ownerId, kind=kind, points=points })
  return true
end
