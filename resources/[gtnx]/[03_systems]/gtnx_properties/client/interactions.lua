local list = {}
local inside = { active=false, propertyId=nil, exit=nil, entrance=nil, stash=nil }
local lastNear = nil

local function notify(msg, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Propiedades', text=msg, ms=2200 })
  else
    TriggerEvent('chat:addMessage', { args = { '^3PROPS', msg } })
  end
end

RegisterNetEvent('gtnx:properties:notify', notify)

RegisterNetEvent('gtnx:properties:setList', function(rows)
  list = rows or {}
end)

RegisterNetEvent('gtnx:properties:myprops', function(rows)
  rows = rows or {}
  notify(('Tenés %d propiedades.'):format(#rows), 'info')
  for _, p in ipairs(rows) do
    notify(('#%d %s (%s)'):format(p.id, p.label, p.status), 'info')
  end
end)

local function drawHelp(text)
  BeginTextCommandDisplayHelp("STRING")
  AddTextComponentSubstringPlayerName(text)
  EndTextCommandDisplayHelp(0, false, true, 1)
end

local function dist(a,b)
  local dx=a.x-b.x; local dy=a.y-b.y; local dz=a.z-b.z
  return math.sqrt(dx*dx+dy*dy+dz*dz)
end

local function getCoords()
  local ped = PlayerPedId()
  local c = GetEntityCoords(ped)
  return { x=c.x, y=c.y, z=c.z }
end

CreateThread(function()
  while true do
    Wait(250)
    if inside.active then
      lastNear = nil
    else
      local c = getCoords()
      local best, bestD = nil, 999999
      for _, p in ipairs(list) do
        local e = p.entrance
        local d = dist(c, e)
        if d < bestD then bestD=d; best=p end
      end
      if best and bestD <= (GTNX_PROPERTIES.cfg.marker.drawDist or 35.0) then
        lastNear = { prop=best, dist=bestD }
      else
        lastNear = nil
      end
    end
  end
end)

CreateThread(function()
  while true do
    Wait(0)
    if not GTNX_PROPERTIES.cfg.marker.enable then goto cont end

    if inside.active then
      local ped = PlayerPedId()
      local c = GetEntityCoords(ped)

      if inside.exit then
        local ex = vector3(inside.exit.x, inside.exit.y, inside.exit.z)
        local d = #(c - ex)
        DrawMarker(1, ex.x, ex.y, ex.z-1.0, 0,0,0, 0,0,0, 1.2,1.2,1.0, 255,255,255, 120, false,true,2, false,nil,nil,false)
        if d <= 1.6 then
          drawHelp('~INPUT_CONTEXT~ Salir')
          if IsControlJustPressed(0, 38) then
            TriggerServerEvent('gtnx:properties:exit', inside.propertyId)
          end
        end
      end

      if inside.stash then
        local sx = vector3(inside.stash.x, inside.stash.y, inside.stash.z)
        local d = #(c - sx)
        DrawMarker(1, sx.x, sx.y, sx.z-1.0, 0,0,0, 0,0,0, 1.0,1.0,1.0, 255,255,255, 80, false,true,2, false,nil,nil,false)
        if d <= 1.4 then
          drawHelp('~INPUT_CONTEXT~ Stash (demo)')
          if IsControlJustPressed(0, 38) then
            TriggerEvent('gtnx:properties:stash:open', inside.propertyId)
          end
        end
      end

    else
      if lastNear then
        local p = lastNear.prop
        local e = vector3(p.entrance.x, p.entrance.y, p.entrance.z)
        DrawMarker(1, e.x, e.y, e.z-1.0, 0,0,0, 0,0,0, 1.2,1.2,1.0, 255,255,255, 100, false,true,2, false,nil,nil,false)

        if lastNear.dist <= (GTNX_PROPERTIES.cfg.marker.interactDist or 1.6) then
          drawHelp('~INPUT_CONTEXT~ Entrar  |  ~INPUT_DETONATE~ Comprar  |  ~INPUT_VEH_HORN~ Alquilar')
          if IsControlJustPressed(0, 38) then
            TriggerServerEvent('gtnx:properties:enter', p.id)
          end
          if IsControlJustPressed(0, 47) then
            TriggerServerEvent('gtnx:properties:buy', p.id)
          end
          if IsControlJustPressed(0, 86) then
            TriggerServerEvent('gtnx:properties:rent', p.id, 7)
          end
        end
      end
    end

    ::cont::
  end
end)

RegisterNetEvent('gtnx:properties:enter', function(payload)
  inside.active = true
  inside.propertyId = payload.property_id
  inside.exit = payload.exit
  inside.entrance = payload.entrance
  inside.stash = payload.stash

  local ent = payload.entry
  DoScreenFadeOut(300); Wait(350)
  SetEntityCoords(PlayerPedId(), ent.x, ent.y, ent.z, false, false, false, true)
  SetEntityHeading(PlayerPedId(), ent.h or 0.0)
  Wait(250); DoScreenFadeIn(300)
  notify(('Entraste a: %s'):format(payload.label or 'Propiedad'), 'success')
end)

RegisterNetEvent('gtnx:properties:exit', function(payload)
  inside.active = false
  inside.propertyId = nil
  inside.exit = nil
  inside.stash = nil

  local e = payload.entrance
  DoScreenFadeOut(300); Wait(350)
  SetEntityCoords(PlayerPedId(), e.x, e.y, e.z, false, false, false, true)
  SetEntityHeading(PlayerPedId(), e.h or 0.0)
  Wait(250); DoScreenFadeIn(300)
  notify('Saliste.', 'info')
end)

-- Demo stash: guarda JSON simple
local stashOpen = false
local stashReq = 0

RegisterNetEvent('gtnx:properties:storage:resp', function(reqId, ok, data, err)
  if reqId ~= stashReq then return end
  if not ok then notify(err or 'error', 'error'); return end
  if type(data) == 'table' and data.items then
    notify(('Stash items (demo): %s'):format(json.encode(data.items)), 'info')
  else
    notify('Stash guardado.', 'success')
  end
end)

AddEventHandler('gtnx:properties:stash:open', function(propertyId)
  stashReq = GetGameTimer()
  TriggerServerEvent('gtnx:properties:storage:get', propertyId, stashReq)

  -- Demo: guardar algo random con tecla secundaria
  notify('Stash demo: apretá G para guardar un item ficticio.', 'info')

  CreateThread(function()
    local t0 = GetGameTimer()
    while (GetGameTimer() - t0) < 5000 do
      Wait(0)
      if IsControlJustPressed(0, 47) then
        local items = { apple = math.random(1,3), water = math.random(0,2) }
        stashReq = GetGameTimer()
        TriggerServerEvent('gtnx:properties:storage:set', propertyId, items, stashReq)
        return
      end
    end
  end)
end)

local staffOpen = false
local pending = {}
local seq = 0

RegisterNetEvent('gtnx:properties:staff:open', function(state)
  staffOpen = state == true
  SetNuiFocus(staffOpen, staffOpen)
  SendNUIMessage({ type='staff:setOpen', open=staffOpen })
end)

RegisterNUICallback('close', function(_, cb)
  staffOpen = false
  SetNuiFocus(false, false)
  SendNUIMessage({ type='staff:setOpen', open=false })
  cb({ ok=true })
end)

RegisterNUICallback('staff:req', function(body, cb)
  body = body or {}
  seq = seq + 1
  local reqId = body.reqId or (('%d:%d'):format(GetGameTimer(), seq))

  local p = promise.new()
  pending[reqId] = p
  TriggerServerEvent('gtnx:properties:staff:req', { op=body.op, data=body.data }, reqId)

  local res = Citizen.Await(p)
  cb(res)
end)

RegisterNetEvent('gtnx:properties:staff:resp', function(reqId, ok, data, err)
  local p = pending[reqId]
  if not p then return end
  pending[reqId] = nil
  p:resolve({ ok=ok==true, data=data, err=err })
end)
