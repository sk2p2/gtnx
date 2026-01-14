GTNX_CHAT_SRV = GTNX_CHAT_SRV or {}

local function getCoordsFromSrc(src)
  local ped = GetPlayerPed(src)
  if not ped or ped == 0 then return nil end
  local c = GetEntityCoords(ped)
  return c
end

local function dist(a, b)
  local dx = a.x - b.x
  local dy = a.y - b.y
  local dz = a.z - b.z
  return math.sqrt(dx*dx + dy*dy + dz*dz)
end

local function hasStaffPerm(src)
  -- Prefer gtnx_core -> gtnx_power
  if GetResourceState('gtnx_core') == 'started' and exports.gtnx_core and exports.gtnx_core.HasPermission then
    local ok, allowed = pcall(function()
      return exports.gtnx_core:HasPermission(src, GTNX_CHAT.cfg.perms.staff)
    end)
    if ok then return allowed == true end
  end
  -- fallback ACE
  return IsPlayerAceAllowed(src, GTNX_CHAT.cfg.perms.staff)
end

local function auditStaff(src, msg)
  if not (GTNX_CHAT.cfg.audit and GTNX_CHAT.cfg.audit.enabled) then return end
  if GetResourceState('gtnx_audit') ~= 'started' or not exports.gtnx_audit then return end
  exports.gtnx_audit:Log(GTNX_AUDIT_LEVEL.INFO, GTNX_CHAT.cfg.audit.staffEvent, src, nil, {
    message = msg
  })
end

local function pushToClient(targetSrc, payload)
  TriggerClientEvent('gtnx:chat:push', targetSrc, payload)
end

function GTNX_CHAT_SRV.PushSystem(srcOrAll, text)
  local payload = {
    channel = 'system',
    title = 'Sistema',
    name = 'Sistema',
    msg = text,
    ts = os.time(),
  }

  if srcOrAll == -1 then
    TriggerClientEvent('gtnx:chat:push', -1, payload)
  else
    pushToClient(srcOrAll, payload)
  end
end

function GTNX_CHAT_SRV.Route(src, channel, msg, opts)
  opts = opts or {}
  local name = GetPlayerName(src) or ('ID %d'):format(src)

  local payload = {
    channel = channel,
    name = name,
    title = opts.title or nil,
    msg = msg,
    ts = os.time(),
    meta = opts.meta or {},
  }

  -- STAFF
  if channel == 'staff' then
    if not hasStaffPerm(src) then
      GTNX_CHAT_SRV.PushSystem(src, 'No tenés permiso para usar el chat staff.')
      return
    end

    auditStaff(src, msg)

    for _, pid in ipairs(GetPlayers()) do
      local p = tonumber(pid)
      if p and hasStaffPerm(p) then
        pushToClient(p, payload)
      end
    end
    return
  end

  -- OOC global
  if channel == 'ooc' then
    TriggerClientEvent('gtnx:chat:push', -1, payload)
    return
  end

  -- Proximidad IC
  if channel == 'ic' or channel == 'low' or channel == 'shout' or channel == 'me' or channel == 'do' then
    local c0 = getCoordsFromSrc(src)
    if not c0 then return end

    local radius = GTNX_CHAT.cfg.proximity.normal
    if channel == 'low' then radius = GTNX_CHAT.cfg.proximity.low end
    if channel == 'shout' then radius = GTNX_CHAT.cfg.proximity.shout end
    -- /me y /do: normal
    if channel == 'me' or channel == 'do' then radius = GTNX_CHAT.cfg.proximity.normal end

    for _, pid in ipairs(GetPlayers()) do
      local p = tonumber(pid)
      if p then
        local c1 = getCoordsFromSrc(p)
        if c1 and dist(c0, c1) <= radius then
          pushToClient(p, payload)
        end
      end
    end
    return
  end

  -- default fallback: global
  TriggerClientEvent('gtnx:chat:push', -1, payload)
end
