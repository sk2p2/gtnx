local cfg = GTNX_DRUGS.cfg

local open = false
local pending = {}
local seq = 0

local active = {} -- effectId -> { endsAtMs, mods }

local function nowMs() return GetGameTimer() end

local function notify(text, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Contrabando', text=text, ms=2600 })
  else
    TriggerEvent('chat:addMessage', { args = { '^1Drugs', text } })
  end
end

RegisterNetEvent('gtnx:drugs:notify', function(msg, typ)
  notify(msg, typ or 'info')
end)

local function setOpen(state)
  open = state == true
  SetNuiFocus(open, open)
  SendNUIMessage({ type='drugs:setOpen', data={ open=open } })
end

local function newReqId()
  seq = seq + 1
  return ('%d:%d'):format(GetGameTimer(), seq)
end

local function mergeModifiers()
  local mods = {
    speed = 1.0,
    stamina = 1.0,
    melee = 1.0,
    recoil = 1.0,
    damageTaken = 1.0,
    armorAdd = 0,
    stress = 0.0,
    screenfx = nil,
  }

  for _, e in pairs(active) do
    local m = e.mods or {}
    if m.speed then mods.speed = math.max(0.75, math.min(cfg.effects.maxIntensity or 2.0, mods.speed * m.speed)) end
    if m.stamina then mods.stamina = math.max(0.75, math.min(cfg.effects.maxIntensity or 2.0, mods.stamina * m.stamina)) end
    if m.melee then mods.melee = math.max(0.75, math.min(cfg.effects.maxIntensity or 2.0, mods.melee * m.melee)) end
    if m.recoil then mods.recoil = math.max(0.5, math.min(1.25, mods.recoil * m.recoil)) end
    if m.damageTaken then mods.damageTaken = math.max(0.70, math.min(1.15, mods.damageTaken * m.damageTaken)) end
    if m.armor then mods.armorAdd = math.max(mods.armorAdd, tonumber(m.armor) or 0) end
    if m.stress then mods.stress = mods.stress + (tonumber(m.stress) or 0.0) end
    if m.screenfx then mods.screenfx = m.screenfx end
  end

  return mods
end

local function applyToPed()
  local pid = PlayerId()
  local ped = PlayerPedId()
  if ped == 0 then return end

  local mods = mergeModifiers()

  -- Speed: sprint multiplier
  SetRunSprintMultiplierForPlayer(pid, mods.speed)

  -- Melee damage
  SetPlayerMeleeWeaponDamageModifier(pid, mods.melee)

  -- "Damage taken" approximation: defense modifier (IN-GAME)
  SetPlayerWeaponDefenseModifier(pid, 1.0 / mods.damageTaken)

  -- Recoil: we approximate by disabling some camera shake; strict recoil control depends on gun scripts
  ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.0)

  -- Armor
  if mods.armorAdd > 0 then
    local cur = GetPedArmour(ped)
    local add = mods.armorAdd
    if cur < 100 then
      SetPedArmour(ped, math.min(100, cur + add))
    end
  end

  -- Stress hook (if you have gtnx_needs with exports)
  if mods.stress ~= 0.0 and GetResourceState('gtnx_needs') == 'started' and exports.gtnx_needs and exports.gtnx_needs.AddStress then
    pcall(function() exports.gtnx_needs:AddStress(mods.stress) end)
  end

  -- Screen FX
  if mods.screenfx then
    StartScreenEffect(mods.screenfx, 0, true)
  else
    StopAllScreenEffects()
  end

  SendNUIMessage({ type='drugs:effectsState', data={ active = (function()
    local out = {}
    for id, e in pairs(active) do
      out[#out+1] = { id=id, label=e.label, endsAt=e.endsAtMs }
    end
    table.sort(out, function(a,b) return a.endsAt < b.endsAt end)
    return out
  end)() }})
end

local function tickExpire()
  local t = nowMs()
  local expired = 0
  for id, e in pairs(active) do
    if e.endsAtMs <= t then
      active[id] = nil
      expired = expired + 1
    end
  end
  if expired > 0 then
    TriggerServerEvent('gtnx:drugs:effectExpired')
    applyToPed()
  end
end

CreateThread(function()
  while true do
    Wait(500)
    if next(active) ~= nil then
      tickExpire()
      applyToPed()
    end
  end
end)

-- Receive effects from server
RegisterNetEvent('gtnx:drugs:applyEffects', function(payload)
  payload = payload or {}
  local list = payload.effects or {}
  if #list == 0 then return end

  for _, e in ipairs(list) do
    local id = tostring(e.id or '')
    if id ~= '' then
      local policy = tostring(e.policy or cfg.effects.defaultPolicy or 'refresh')
      local duration = math.floor(tonumber(e.durationSec) or 60) * 1000

      if active[id] then
        if policy == 'deny' then
          -- keep existing
        elseif policy == 'stack' then
          active[id].endsAtMs = math.max(active[id].endsAtMs, nowMs()) + duration
        else -- refresh
          active[id].endsAtMs = nowMs() + duration
        end
      else
        active[id] = {
          label = tostring(e.label or id),
          endsAtMs = nowMs() + duration,
          mods = e.modifiers or {},
        }
      end
    end
  end

  notify('Efectos aplicados (RP).', 'success')
  applyToPed()
end)

-- UI
RegisterCommand(cfg.commands.ui or 'drugs', function()
  if not cfg.ui.enable then
    notify('UI deshabilitada.', 'error')
    return
  end
  local payload = {
    title = cfg.ui.title or 'Contrabando (RP)',
    drugs = cfg.drugs or {},
    stations = cfg.stations or {},
    dealers = cfg.dealers or {},
    routes = cfg.routes or {},
  }
  setOpen(true)
  SendNUIMessage({ type='drugs:load', data=payload })
end, false)

RegisterNUICallback('drugs:close', function(_, cb)
  setOpen(false)
  cb({ ok=true })
end)

-- Requests to server
RegisterNetEvent('gtnx:drugs:useResp', function(reqId, ok, data, err)
  local p = pending[reqId]; if not p then return end
  pending[reqId]=nil
  p:resolve({ ok=ok==true, data=data, err=err })
end)

RegisterNUICallback('drugs:use', function(body, cb)
  body = body or {}
  local drugKey = tostring(body.drugKey or '')
  local reqId = newReqId()
  local p = promise.new()
  pending[reqId]=p
  TriggerServerEvent('gtnx:drugs:use', drugKey, reqId)
  local r = Citizen.Await(p)
  if not r.ok then notify('Error: '..tostring(r.err), 'error') end
  cb(r)
end)

RegisterNetEvent('gtnx:drugs:craftResp', function(reqId, ok, data, err)
  local p = pending[reqId]; if not p then return end
  pending[reqId]=nil
  p:resolve({ ok=ok==true, data=data, err=err })
end)

RegisterNUICallback('drugs:craft', function(body, cb)
  body = body or {}
  local drugKey = tostring(body.drugKey or '')
  local kind = tostring(body.kind or '')
  local reqId = newReqId()
  local p = promise.new()
  pending[reqId]=p
  TriggerServerEvent('gtnx:drugs:craft', drugKey, kind, reqId)
  local r = Citizen.Await(p)
  if r.ok then notify(('Craft iniciado (~%ds)'):format(r.data.seconds or 0), 'success')
  else notify('Error: '..tostring(r.err), 'error') end
  cb(r)
end)

RegisterNetEvent('gtnx:drugs:dealerBuyResp', function(reqId, ok, data, err)
  local p = pending[reqId]; if not p then return end
  pending[reqId]=nil
  p:resolve({ ok=ok==true, data=data, err=err })
end)

RegisterNUICallback('drugs:dealerBuy', function(body, cb)
  body = body or {}
  local reqId = newReqId()
  local p = promise.new()
  pending[reqId]=p
  TriggerServerEvent('gtnx:drugs:dealerBuy', body.dealerId, body.item, body.qty, reqId)
  local r = Citizen.Await(p)
  if r.ok then notify(('Compra dealer: $%d'):format(r.data.total or 0), 'success')
  else notify('Error: '..tostring(r.err), 'error') end
  cb(r)
end)

RegisterNetEvent('gtnx:drugs:routeStartResp', function(reqId, ok, data, err)
  local p = pending[reqId]; if not p then return end
  pending[reqId]=nil
  p:resolve({ ok=ok==true, data=data, err=err })
end)

RegisterNetEvent('gtnx:drugs:routeAdvanceResp', function(reqId, ok, data, err)
  local p = pending[reqId]; if not p then return end
  pending[reqId]=nil
  p:resolve({ ok=ok==true, data=data, err=err })
end)

RegisterNUICallback('drugs:routeStart', function(body, cb)
  body = body or {}
  local reqId = newReqId()
  local p = promise.new()
  pending[reqId]=p
  TriggerServerEvent('gtnx:drugs:routeStart', tostring(body.routeId or ''), reqId)
  local r = Citizen.Await(p)
  if r.ok then notify('Ruta iniciada (RP).', 'success') else notify('Error: '..tostring(r.err), 'error') end
  cb(r)
end)

RegisterNUICallback('drugs:routeAdvance', function(_, cb)
  local reqId = newReqId()
  local p = promise.new()
  pending[reqId]=p
  TriggerServerEvent('gtnx:drugs:routeAdvance', reqId)
  local r = Citizen.Await(p)
  if r.ok and r.data.finished then
    notify(('Ruta completada: +$%d (dirty)'):format(r.data.reward or 0), 'success')
    if r.data.alert then notify('⚠️ Sentís que te vieron… (alerta RP)', 'error') end
  elseif not r.ok then
    notify('Error: '..tostring(r.err), 'error')
  end
  cb(r)
end)
