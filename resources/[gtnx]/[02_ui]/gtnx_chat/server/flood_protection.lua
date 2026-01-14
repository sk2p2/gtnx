GTNX_CHAT_SRV = GTNX_CHAT_SRV or {}

local buckets = {} -- buckets[src] = {tokens,lastMs}

local function nowMs() return GetGameTimer() end

local function allow(src, per10s, burst)
  per10s = per10s or 12
  burst = burst or 6

  buckets[src] = buckets[src] or { tokens = burst, lastMs = nowMs() }
  local b = buckets[src]

  local t = nowMs()
  local dt = t - (b.lastMs or t)
  if dt > 0 then
    local refillPerMs = per10s / 10000.0
    b.tokens = math.min(burst, (b.tokens or burst) + dt * refillPerMs)
    b.lastMs = t
  end

  if (b.tokens or 0) < 1 then
    return false
  end

  b.tokens = b.tokens - 1
  return true
end

local function trim(s)
  if type(s) ~= 'string' then return '' end
  return (s:gsub('^%s+', ''):gsub('%s+$', ''))
end

local function sanitize(msg)
  msg = trim(msg)
  msg = msg:gsub('[\r\n\t]', ' ')
  -- bloquea caracteres invisibles raros
  msg = msg:gsub('[%z\1-\8\11\12\14-\31]', '')
  return msg
end

function GTNX_CHAT_SRV.CanSend(src, msg)
  if not allow(src, GTNX_CHAT.cfg.rate.per10s, GTNX_CHAT.cfg.rate.burst) then
    return false, 'rate'
  end

  msg = sanitize(msg)
  if msg == '' then return false, 'empty' end

  local maxLen = GTNX_CHAT.cfg.maxMessageLen or 160
  if #msg > maxLen then
    msg = msg:sub(1, maxLen)
  end

  return true, msg
end

AddEventHandler('playerDropped', function()
  buckets[source] = nil
end)

function GTNX_CHAT_SRV.Debug(s)
  if GTNX_CHAT.cfg.debug then
    print('[gtnx_chat] ' .. tostring(s))
  end
end
