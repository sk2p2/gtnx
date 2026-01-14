GTNX_NEEDS_SRV = GTNX_NEEDS_SRV or {}
local DB = GTNX_NEEDS_SRV.DB
local State = GTNX_NEEDS_SRV.State

GTNX_NEEDS_SRV.Stress = GTNX_NEEDS_SRV.Stress or {}
local Stress = GTNX_NEEDS_SRV.Stress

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

function Stress.Add(src, amount, reason)
  local st = State.Modify(src, { stress = tonumber(amount) or 0 })
  audit('needs.stress.add', { owner_id=ownerId(src), amount=amount, reason=reason, after=st })
  return st
end

function Stress.Sub(src, amount, reason)
  local st = State.Modify(src, { stress = -(tonumber(amount) or 0) })
  audit('needs.stress.sub', { owner_id=ownerId(src), amount=amount, reason=reason, after=st })
  return st
end

-- Passive stress tick
CreateThread(function()
  Wait(2500)
  while true do
    Wait((GTNX_NEEDS.cfg.ticks.stressEverySec or 20) * 1000)
    for _, src in ipairs(GetPlayers()) do
      src = tonumber(src)
      if src then
        local o, st = State.Get(src)
        st.stress = math.min(GTNX_NEEDS.cfg.clamp.max, st.stress + (GTNX_NEEDS.cfg.drain.stressPerTick or 0.2))
        State.Save(o, st)
      end
    end
  end
end)

-- Hooks desde otros scripts (events)
RegisterNetEvent('gtnx:needs:stressAdd', function(amount, reason)
  Stress.Add(source, amount, reason or 'event')
end)

RegisterNetEvent('gtnx:needs:stressSub', function(amount, reason)
  Stress.Sub(source, amount, reason or 'event')
end)
