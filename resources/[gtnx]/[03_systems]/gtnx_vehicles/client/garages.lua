local C = GTNX_VEH.cfg
local currentGarage = nil
local reqSeq = 0

local function notify(msg, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit')=='started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Garage', text=msg, ms=2200 })
  else
    TriggerEvent('chat:addMessage', { args = { '^3GARAGE', msg } })
  end
end

RegisterNetEvent('gtnx:veh:notify', notify)

local function near(x,y,z,dist)
  local p = GetEntityCoords(PlayerPedId())
  return #(p - vector3(x,y,z)) <= dist
end

local function getClosestGarage()
  local p = GetEntityCoords(PlayerPedId())
  local best, bd = nil, 99999.0
  for _, g in ipairs(C.garages.list or {}) do
    local d = #(p - vector3(g.x,g.y,g.z))
    if d < bd then bd = d; best = g end
  end
  if best and bd <= 40.0 then return best end
  return nil
end

local function requestList(garageId)
  reqSeq = reqSeq + 1
  TriggerServerEvent('gtnx:vehicles:garage:list', garageId, reqSeq)
end

RegisterNetEvent('gtnx:vehicles:garage:list:resp', function(reqId, ok, rows)
  if reqId ~= reqSeq then return end
  if not ok then notify('No se pudo listar.', 'error'); return end
  rows = rows or {}
  notify(('Vehículos en garage: %d'):format(#rows), 'info')
  for _, v in ipairs(rows) do
    local st = (tonumber(v.impounded)==1 and 'IMPOUND') or ((tonumber(v.stored)==1) and 'GUARDADO' or 'EN CALLE')
    notify(('%s · %s · %s · cond %d%%'):format(v.plate, v.model, st, tonumber(v.condition_pct) or 100), 'info')
  end
  notify('Para spawnear: /vehspawn PLATE', 'info')
end)

RegisterCommand('garage', function()
  local g = getClosestGarage()
  if not g then notify('No estás cerca de un garage.', 'error'); return end
  currentGarage = g.id
  requestList(g.id)
end, false)

-- spawn básico por comando (después lo reemplazamos por UI)
RegisterCommand('vehspawn', function(_, args)
  local plate = tostring(args[1] or '')
  if plate == '' then notify('Uso: /vehspawn PLATE', 'error'); return end
  local g = getClosestGarage()
  if not g then notify('Acercate a un garage.', 'error'); return end

  reqSeq = reqSeq + 1
  TriggerServerEvent('gtnx:vehicles:spawn:request', plate, g.id, reqSeq)
end, false)

RegisterNetEvent('gtnx:vehicles:spawn:resp', function(reqId, ok, dataOrErr)
  if reqId ~= reqSeq then return end
  if not ok then
    notify(('No se pudo spawnear: %s'):format(tostring(dataOrErr)), 'error')
    return
  end

  local data = dataOrErr or {}
  local model = joaat(data.model or 'blista')
  RequestModel(model)
  while not HasModelLoaded(model) do Wait(0) end

  local g = getClosestGarage()
  local spawn = vector3(g.x, g.y, g.z)
  local heading = g.h or 0.0

  local ped = PlayerPedId()
  local veh = CreateVehicle(model, spawn.x, spawn.y, spawn.z, heading, true, false)
  SetPedIntoVehicle(ped, veh, -1)

  SetVehicleNumberPlateText(veh, data.plate or 'TEMP')
  if data.props then
    -- mínimo: solo setea plate; props avanzados después
  end

  SetModelAsNoLongerNeeded(model)
  notify('Vehículo retirado.', 'success')
end)

-- store: parate cerca del garage con el veh y /vehstore
RegisterCommand('vehstore', function()
  local g = getClosestGarage()
  if not g then notify('Acercate a un garage.', 'error'); return end

  local ped = PlayerPedId()
  local veh = GetVehiclePedIsIn(ped, false)
  if veh == 0 then notify('Tenés que estar en un vehículo.', 'error'); return end

  local plate = GetVehicleNumberPlateText(veh)
  local eng = GetVehicleEngineHealth(veh)
  local body = GetVehicleBodyHealth(veh)
  local cond = math.max(5, math.min(100, math.floor(((eng + body) / 2.0) / 10.0)))

  TriggerServerEvent('gtnx:vehicles:store', plate, g.id, {}, cond, 100)
  DeleteVehicle(veh)
end, false)
