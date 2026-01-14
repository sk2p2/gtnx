GTNX_DOCS_SRV = GTNX_DOCS_SRV or {}
local DB = GTNX_DOCS_SRV.DB

GTNX_DOCS_SRV.ID = GTNX_DOCS_SRV.ID or {}
local ID = GTNX_DOCS_SRV.ID

local cache = {} -- ownerId -> {data, ts}
local TTL = 15000

local function dbg(msg)
  if GTNX_DOCS.cfg.debug then
    print(('[gtnx_documents][id] %s'):format(tostring(msg)))
  end
end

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

local function defaultFromCharacter(src, ownerId)
  -- Prefer gtnx_core character if present
  if GetResourceState('gtnx_core') == 'started' and exports.gtnx_core and exports.gtnx_core.GetCharacter then
    local ok, ch = pcall(function() return exports.gtnx_core:GetCharacter(src) end)
    if ok and type(ch) == 'table' then
      local first = ch.first_name or ch.firstname or ch.first or 'Nombre'
      local last  = ch.last_name  or ch.lastname  or ch.last  or 'Apellido'
      local dob   = ch.dob or ch.dateofbirth or '1990-01-01'
      local sex   = ch.sex or ch.gender or 'X'
      local nat   = ch.nationality or 'Argentina'
      return {
        owner_id = ownerId,
        first_name = tostring(first),
        last_name = tostring(last),
        dob = tostring(dob),
        sex = tostring(sex),
        nationality = tostring(nat),
        photo_url = '',
      }
    end
  end

  return {
    owner_id = ownerId,
    first_name = GetPlayerName(src) or 'Player',
    last_name = '',
    dob = '1990-01-01',
    sex = 'X',
    nationality = 'Argentina',
    photo_url = '',
  }
end

function ID.Get(ownerId)
  local now = GetGameTimer()
  local c = cache[ownerId]
  if c and (now - c.ts) < TTL then return c.data end

  local rows = DB.Query([[
    SELECT owner_id, first_name, last_name, dob, sex, nationality, photo_url, updated_at
    FROM gtnx_docs_identity
    WHERE owner_id=?
    LIMIT 1
  ]], { ownerId })

  if not rows or #rows == 0 then
    cache[ownerId] = { data=nil, ts=now }
    return nil
  end

  local r = rows[1]
  local data = {
    owner_id = r.owner_id,
    first_name = r.first_name,
    last_name = r.last_name,
    dob = r.dob,
    sex = r.sex,
    nationality = r.nationality,
    photo_url = r.photo_url or '',
    updated_at = tonumber(r.updated_at) or 0,
  }

  cache[ownerId] = { data=data, ts=now }
  return data
end

function ID.EnsureForSrc(src)
  local ownerId = getOwnerIdFromSrc(src)
  local got = ID.Get(ownerId)
  if got then return got end

  local data = defaultFromCharacter(src, ownerId)
  DB.Execute([[
    INSERT INTO gtnx_docs_identity (owner_id, first_name, last_name, dob, sex, nationality, photo_url, created_at, updated_at)
    VALUES (?, ?, ?, ?, ?, ?, ?, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE updated_at=UNIX_TIMESTAMP()
  ]], { data.owner_id, data.first_name, data.last_name, data.dob, data.sex, data.nationality, data.photo_url })

  cache[ownerId] = { data=data, ts=GetGameTimer() }
  audit('docs.identity.ensure', { owner_id=ownerId, src=src })
  return data
end

function ID.Set(actorSrc, ownerId, patch)
  if not hasCap(actorSrc, GTNX_DOCS.cfg.perms.manageIdentity) then
    return false, 'no_perms'
  end
  patch = patch or {}
  local first = tostring(patch.first_name or '')
  local last  = tostring(patch.last_name or '')
  local dob   = tostring(patch.dob or '')
  local sex   = tostring(patch.sex or '')
  local nat   = tostring(patch.nationality or '')
  local photo = tostring(patch.photo_url or '')

  if #first < 1 or #first > 32 then return false, 'bad_first' end
  if #last > 32 then return false, 'bad_last' end
  if #dob < 4 or #dob > 16 then return false, 'bad_dob' end
  if #sex < 1 or #sex > 8 then return false, 'bad_sex' end
  if #nat < 1 or #nat > 32 then return false, 'bad_nat' end
  if #photo > 200 then photo = '' end

  DB.Execute([[
    INSERT INTO gtnx_docs_identity (owner_id, first_name, last_name, dob, sex, nationality, photo_url, created_at, updated_at)
    VALUES (?, ?, ?, ?, ?, ?, ?, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE
      first_name=VALUES(first_name),
      last_name=VALUES(last_name),
      dob=VALUES(dob),
      sex=VALUES(sex),
      nationality=VALUES(nationality),
      photo_url=VALUES(photo_url),
      updated_at=UNIX_TIMESTAMP()
  ]], { ownerId, first, last, dob, sex, nat, photo })

  cache[ownerId] = nil
  audit('docs.identity.set', { actor_src=actorSrc, owner_id=ownerId })
  return true
end

dbg('loaded')
