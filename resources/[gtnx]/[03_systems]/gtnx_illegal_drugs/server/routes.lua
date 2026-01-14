GTNX_DRUGS_SRV = GTNX_DRUGS_SRV or {}
local DB = GTNX_DRUGS_SRV.DB

GTNX_DRUGS_SRV.Routes = GTNX_DRUGS_SRV.Routes or {}
local Routes = GTNX_DRUGS_SRV.Routes

local active = {}   -- ownerId -> {routeId, step, startedAt}
local cooldown = {} -- ownerId -> unix

local function hasAccounts()
  return GetResourceState('gtnx_accounts') == 'started' and exports.gtnx_accounts ~= nil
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
  return GetPlayerIdentifiers(src)[1]
end

local function randInt(a,b)
  a = tonumber(a) or 0
  b = tonumber(b) or a
  if b < a then a,b=b,a end
  return math.random(a,b)
end

local function inCooldown(ownerId)
  local now = DB.NowUnix()
  local cd = GTNX_DRUGS.cfg.routes.cooldownSec or 180
  local last = cooldown[ownerId] or 0
  return (now - last) < cd
end

local function setCooldown(ownerId)
  cooldown[ownerId] = DB.NowUnix()
end

local function heatRoll(src, kind, routeId)
  if not GTNX_DRUGS.cfg.heat.enabled then return false, 0.0 end

  local ownerId = getOwnerIdFromSrc(src)
  local rows = DB.Query('SELECT heat FROM gtnx_drugs_heat WHERE owner_id=?', { ownerId })
  local heat = tonumber(rows[1] and rows[1].heat) or 0

  local chance = (GTNX_DRUGS.cfg.heat.baseChance or 0.03) + (heat * (GTNX_DRUGS.cfg.heat.chancePerPoint or 0.002))
  if chance > 0.85 then chance = 0.85 end

  local triggered = (math.random() < chance)

  -- add heat
  heat = math.min(GTNX_DRUGS.cfg.heat.max or 120, heat + (kind == 'route' and (GTNX_DRUGS.cfg.heat.gainOnRoute or 2) or 1))
  DB.Execute([[
    INSERT INTO gtnx_drugs_heat (owner_id, heat, updated_at)
    VALUES (?, ?, UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE heat=VALUES(heat), updated_at=UNIX_TIMESTAMP()
  ]], { ownerId, heat })

  if triggered and GTNX_DRUGS.cfg.heat.alertEvent then
    local ped = GetPlayerPed(src)
    local coords = ped ~= 0 and GetEntityCoords(ped) or vector3(0,0,0)
    TriggerEvent('gtnx:drugs:alert', {
      kind = kind,
      routeId = routeId,
      owner_id = ownerId,
      src = src,
      coords = { x=coords.x, y=coords.y, z=coords.z },
      chance = chance
    })
    audit('drugs.alert', { owner_id=ownerId, kind=kind, routeId=routeId, chance=chance })
  end

  return triggered, chance
end

function Routes.List()
  return GTNX_DRUGS.cfg.routes.jobs or {}
end

function Routes.Start(src, routeId)
  if not (GTNX_DRUGS.cfg.routes and GTNX_DRUGS.cfg.routes.enabled) then return false, 'disabled' end
  if not hasAccounts() then return false, 'no_accounts' end

  local ownerId = getOwnerIdFromSrc(src)
  if active[ownerId] then return false, 'already_active' end
  if inCooldown(ownerId) then return false, 'cooldown' end

  local route
  for _, r in ipairs(GTNX_DRUGS.cfg.routes.jobs or {}) do
    if r.id == routeId then route = r break end
  end
  if not route then return false, 'route_not_found' end

  active[ownerId] = { routeId=routeId, step=1, startedAt=DB.NowUnix() }
  setCooldown(ownerId)

  DB.Execute([[
    INSERT INTO gtnx_drugs_tx (owner_id, tx_type, amount, meta_json, created_at)
    VALUES (?, 'route_start', 0, ?, UNIX_TIMESTAMP())
  ]], { ownerId, DB.jsonEncode({ routeId=routeId }) })

  audit('drugs.route.start', { src=src, owner_id=ownerId, routeId=routeId })

  return true, { route=route, step=1 }
end

function Routes.Advance(src)
  local ownerId = getOwnerIdFromSrc(src)
  local st = active[ownerId]
  if not st then return false, 'no_active' end

  local route
  for _, r in ipairs(GTNX_DRUGS.cfg.routes.jobs or {}) do
    if r.id == st.routeId then route = r break end
  end
  if not route then active[ownerId]=nil return false, 'route_missing' end

  st.step = st.step + 1
  if st.step > #(route.steps or {}) then
    -- finish & reward
    local reward = randInt(route.rewardDirtyMin or 8000, route.rewardDirtyMax or 12000)
    exports.gtnx_accounts:EnsureDefaults(ownerId)
    exports.gtnx_accounts:AddMoney(ownerId, GTNX_DRUGS.cfg.payments.dirtyWallet, reward, 'route_reward', { routeId=route.id })

    local alert, chance = heatRoll(src, 'route', route.id)

    DB.Execute([[
      INSERT INTO gtnx_drugs_tx (owner_id, tx_type, amount, meta_json, created_at)
      VALUES (?, 'route_finish', ?, ?, UNIX_TIMESTAMP())
    ]], { ownerId, reward, DB.jsonEncode({ routeId=route.id, reward=reward, alert=alert, chance=chance }) })

    audit('drugs.route.finish', { src=src, owner_id=ownerId, routeId=route.id, reward=reward, alert=alert, chance=chance })

    active[ownerId] = nil
    return true, { finished=true, reward=reward, alert=alert, chance=chance }
  end

  return true, { finished=false, step=st.step, next=route.steps[st.step] }
end

RegisterNetEvent('gtnx:drugs:routeStart', function(routeId, reqId)
  local src = source
  local ok, dataOrErr = Routes.Start(src, tostring(routeId or ''))
  TriggerClientEvent('gtnx:drugs:routeStartResp', src, reqId, ok==true, ok and dataOrErr or nil, ok and nil or dataOrErr)
end)

RegisterNetEvent('gtnx:drugs:routeAdvance', function(reqId)
  local src = source
  local ok, dataOrErr = Routes.Advance(src)
  TriggerClientEvent('gtnx:drugs:routeAdvanceResp', src, reqId, ok==true, ok and dataOrErr or nil, ok and nil or dataOrErr)
end)

-- Heat decay
CreateThread(function()
  Wait(1600)
  while true do
    Wait((GTNX_DRUGS.cfg.heat.decayIntervalMin or 25) * 60 * 1000)
    if not GTNX_DRUGS.cfg.heat.enabled then goto cont end
    local rows = DB.Query('SELECT owner_id, heat FROM gtnx_drugs_heat WHERE heat > 0', {})
    for _, r in ipairs(rows) do
      local h = tonumber(r.heat) or 0
      if h > 0 then
        local newH = math.max(GTNX_DRUGS.cfg.heat.min or 0, h - (GTNX_DRUGS.cfg.heat.decayAmount or 1))
        DB.Execute('UPDATE gtnx_drugs_heat SET heat=?, updated_at=UNIX_TIMESTAMP() WHERE owner_id=?', { newH, r.owner_id })
      end
    end
    ::cont::
  end
end)
