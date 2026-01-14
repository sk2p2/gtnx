GTNX_CODES_SRV = GTNX_CODES_SRV or {}
local DB = GTNX_CODES_SRV.DB

local function getOwnerIdFromSrc(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  local ids = GetPlayerIdentifiers(src)
  return ids[1]
end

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

local function normCode(code)
  code = tostring(code or ''):gsub('%s+', '')
  code = code:upper()
  if #code < (GTNX_CODES.cfg.normalize.minLen or 4) or #code > (GTNX_CODES.cfg.normalize.maxLen or 32) then
    return nil, 'bad_len'
  end
  if not code:match(GTNX_CODES.cfg.normalize.allowedPattern or '^[A-Z0-9%-%_]+$') then
    return nil, 'bad_chars'
  end
  return code
end

local function createCode(src, code, kind, payload, maxUses, expiresHours, oncePerOwner)
  if not hasCap(src, GTNX_CODES.cfg.perms.manage) then
    return nil, 'no_perms'
  end

  local c, err = normCode(code)
  if not c then return nil, err end

  kind = tostring(kind or 'money')
  payload = payload or {}
  maxUses = math.floor(math.abs(tonumber(maxUses) or 1))
  if maxUses == 0 then maxUses = 1 end
  if maxUses > 1_000_000 then maxUses = 1_000_000 end

  local now = DB.NowUnix()
  local expiresAt = 0
  local h = tonumber(expiresHours) or 0
  if h > 0 then
    if h > (24*365) then h = (24*365) end
    expiresAt = now + math.floor(h * 3600)
  end

  local exists = DB.Scalar('SELECT 1 FROM gtnx_codes WHERE code=? LIMIT 1', { c })
  if exists ~= nil then return nil, 'code_taken' end

  local ownerId = getOwnerIdFromSrc(src)

  DB.Execute([[
    INSERT INTO gtnx_codes
      (code, kind, payload_json, enabled, max_uses, uses, expires_at, once_per_owner, created_by, created_at, updated_at)
    VALUES (?, ?, ?, 1, ?, 0, ?, ?, ?, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
  ]], {
    c, kind, DB.jsonEncode(payload),
    maxUses, expiresAt,
    (oncePerOwner and 1 or 0),
    ownerId
  })

  local id = tonumber(DB.Scalar('SELECT LAST_INSERT_ID()', {}))
  audit('codes.create', { code=c, code_id=id, kind=kind, max_uses=maxUses, expires_at=expiresAt, once_per_owner=oncePerOwner==true, actor_src=src, actor_owner=ownerId })
  return id
end

local function disableCode(src, code)
  if not hasCap(src, GTNX_CODES.cfg.perms.manage) then
    return false, 'no_perms'
  end
  local c, err = normCode(code)
  if not c then return false, err end

  DB.Execute('UPDATE gtnx_codes SET enabled=0, updated_at=UNIX_TIMESTAMP() WHERE code=?', { c })
  audit('codes.disable', { code=c, actor_src=src })
  return true
end

local function listCodes(src, limit)
  if not hasCap(src, GTNX_CODES.cfg.perms.manage) then
    return nil, 'no_perms'
  end
  limit = math.floor(math.abs(tonumber(limit) or 20))
  if limit < 1 then limit = 1 end
  if limit > 100 then limit = 100 end

  local rows = DB.Query([[
    SELECT code, kind, enabled, max_uses, uses, expires_at, once_per_owner, updated_at
    FROM gtnx_codes
    ORDER BY updated_at DESC
    LIMIT ?
  ]], { limit })

  return rows or {}
end

-- Commands (staff)
-- /codecreate CODE money 50000 50 0  -> code, kind, amount, maxUses, expiresHours, oncePerOwner
-- /codecreate CODE vip gold 30 10 0  -> payload tier/days
-- /codecreate CODE item water 5 100 0 -> payload item/qty
RegisterCommand('codecreate', function(src, args)
  if src == 0 then return end
  local code = args[1]
  local kind = tostring(args[2] or 'money')

  local payload = {}
  local maxUses = tonumber(args[5] or 1) or 1
  local expiresHours = tonumber(args[6] or 0) or 0
  local oncePerOwner = (tostring(args[7] or '1') == '1' or tostring(args[7] or '') == 'true')

  if kind == 'money' then
    payload.amount = tonumber(args[3] or 0) or 0
    maxUses = tonumber(args[4] or 1) or 1
  elseif kind == 'vip' then
    payload.tier = tostring(args[3] or GTNX_CODES.cfg.reward.defaultVipTier or 'bronze')
    payload.days = tonumber(args[4] or 30) or 30
    maxUses = tonumber(args[5] or 1) or 1
  elseif kind == 'item' then
    payload.item = tostring(args[3] or ''):lower()
    payload.qty = tonumber(args[4] or 1) or 1
    maxUses = tonumber(args[5] or 1) or 1
  else
    TriggerClientEvent('chat:addMessage', src, { args = { '^1Codes', 'kind inválido (money/vip/item/bundle).' } })
    return
  end

  local id, err = createCode(src, code, kind, payload, maxUses, expiresHours, oncePerOwner)
  if not id then
    TriggerClientEvent('chat:addMessage', src, { args = { '^1Codes', 'Error: '..tostring(err) } })
    return
  end
  TriggerClientEvent('chat:addMessage', src, { args = { '^2Codes', ('Creado #%d (%s)'):format(id, tostring(code):upper()) } })
end, false)

RegisterCommand('codedisable', function(src, args)
  if src == 0 then return end
  local ok, err = disableCode(src, args[1])
  TriggerClientEvent('chat:addMessage', src, { args = { ok and '^2Codes' or '^1Codes', ok and 'Deshabilitado.' or ('Error: '..tostring(err)) } })
end, false)

RegisterCommand('codelist', function(src, args)
  if src == 0 then return end
  local rows, err = listCodes(src, args[1])
  if not rows then
    TriggerClientEvent('chat:addMessage', src, { args = { '^1Codes', 'Error: '..tostring(err) } })
    return
  end
  TriggerClientEvent('chat:addMessage', src, { args = { '^3Codes', 'Últimos códigos:' } })
  for _, r in ipairs(rows) do
    local exp = tonumber(r.expires_at) or 0
    local expTxt = (exp > 0) and os.date('!%Y-%m-%d %H:%M UTC', exp) or 'no'
    TriggerClientEvent('chat:addMessage', src, {
      args = {
        '^3Codes',
        ('%s | %s | enabled=%s | uses=%d/%d | exp=%s | once=%s'):format(
          r.code, r.kind, tostring(tonumber(r.enabled)==1), tonumber(r.uses) or 0, tonumber(r.max_uses) or 0, expTxt, tostring(tonumber(r.once_per_owner)==1)
        )
      }
    })
  end
end, false)
