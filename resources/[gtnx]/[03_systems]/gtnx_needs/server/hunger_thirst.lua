GTNX_NEEDS_SRV = GTNX_NEEDS_SRV or {}
local DB = GTNX_NEEDS_SRV.DB

GTNX_NEEDS_SRV.State = GTNX_NEEDS_SRV.State or {}
local State = GTNX_NEEDS_SRV.State

local function clamp(x)
  x = tonumber(x) or 0
  if x < GTNX_NEEDS.cfg.clamp.min then return GTNX_NEEDS.cfg.clamp.min end
  if x > GTNX_NEEDS.cfg.clamp.max then return GTNX_NEEDS.cfg.clamp.max end
  return x
end

local function ownerId(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if exports.gtnx_audit and exports.gtnx_audit.Write then
    pcall(function() exports.gtnx_audit:Write(event, payload) end)
  end
end

function State.Ensure(src)
  local o = ownerId(src)
  local row = DB.Query('SELECT needs_json FROM gtnx_needs_state WHERE owner_id=?', { o })[1]
  if not row or not row.needs_json then
    local st = {
      hunger = GTNX_NEEDS.cfg.defaults.hunger,
      thirst = GTNX_NEEDS.cfg.defaults.thirst,
      stress = GTNX_NEEDS.cfg.defaults.stress,
      updatedAt = DB.NowUnix(),
    }
    DB.Execute('INSERT INTO gtnx_needs_state (owner_id, needs_json, updated_at) VALUES (?, ?, UNIX_TIMESTAMP())',
      { o, DB.jsonEncode(st) })
    return o, st
  end

  local st = DB.jsonDecode(row.needs_json) or {}
  st.hunger = clamp(st.hunger ~= nil and st.hunger or GTNX_NEEDS.cfg.defaults.hunger)
  st.thirst = clamp(st.thirst ~= nil and st.thirst or GTNX_NEEDS.cfg.defaults.thirst)
  st.stress = clamp(st.stress ~= nil and st.stress or GTNX_NEEDS.cfg.defaults.stress)
  st.updatedAt = DB.NowUnix()
  return o, st
end

function State.Save(owner, st)
  st.updatedAt = DB.NowUnix()
  DB.Execute('UPDATE gtnx_needs_state SET needs_json=?, updated_at=UNIX_TIMESTAMP() WHERE owner_id=?',
    { DB.jsonEncode(st), owner })
end

function State.Get(src)
  local o, st = State.Ensure(src)
  return o, st
end

function State.Modify(src, delta)
  local o, st = State.Get(src)
  delta = delta or {}
  st.hunger = clamp(st.hunger + (tonumber(delta.hunger) or 0))
  st.thirst = clamp(st.thirst + (tonumber(delta.thirst) or 0))
  st.stress = clamp(st.stress + (tonumber(delta.stress) or 0))
  State.Save(o, st)
  audit('needs.modify', { owner_id=o, delta=delta, after=st })
  return st
end

function State.Set(src, v)
  local o, st = State.Get(src)
  v = v or {}
  if v.hunger ~= nil then st.hunger = clamp(v.hunger) end
  if v.thirst ~= nil then st.thirst = clamp(v.thirst) end
  if v.stress ~= nil then st.stress = clamp(v.stress) end
  State.Save(o, st)
  audit('needs.set', { owner_id=o, after=st })
  return st
end

-- Tick drain
CreateThread(function()
  Wait(2500)
  while true do
    Wait((GTNX_NEEDS.cfg.ticks.needsEverySec or 30) * 1000)
    for _, src in ipairs(GetPlayers()) do
      src = tonumber(src)
      if src then
        local o, st = State.Get(src)
        st.hunger = clamp(st.hunger - (GTNX_NEEDS.cfg.drain.hungerPerTick or 0.8))
        st.thirst = clamp(st.thirst - (GTNX_NEEDS.cfg.drain.thirstPerTick or 1.2))
        State.Save(o, st)
      end
    end
  end
end)

-- Autosave loop (extra safety)
CreateThread(function()
  Wait(4000)
  while true do
    Wait((GTNX_NEEDS.cfg.ticks.saveEverySec or 90) * 1000)
    for _, src in ipairs(GetPlayers()) do
      src = tonumber(src)
      if src then
        local o, st = State.Get(src)
        State.Save(o, st)
      end
    end
  end
end)

AddEventHandler('playerDropped', function()
  local src = source
  local o, st = State.Get(src)
  State.Save(o, st)
end)
