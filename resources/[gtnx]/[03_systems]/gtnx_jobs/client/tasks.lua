local active = nil
local pending = {}
local seq = 0

local function newReqId()
  seq = seq + 1
  return ('%d:%d'):format(GetGameTimer(), seq)
end

local function notify(text, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Jobs', text=text, ms=2400 })
  end
end

RegisterNetEvent('gtnx:jobs:taskStartResp', function(reqId, ok, data, err)
  local p = pending[reqId]; if not p then return end
  pending[reqId]=nil
  p:resolve({ ok=ok==true, data=data, err=err })
end)

RegisterNetEvent('gtnx:jobs:taskValidateResp', function(reqId, ok, data, err)
  local p = pending[reqId]; if not p then return end
  pending[reqId]=nil
  p:resolve({ ok=ok==true, data=data, err=err })
end)

RegisterNetEvent('gtnx:jobs:setActiveTask', function(st)
  active = st
end)

local function drawMarkerAt(vec)
  DrawMarker(1, vec.x, vec.y, vec.z-1.0, 0.0,0.0,0.0, 0.0,0.0,0.0, 1.0,1.0,1.0, 255,255,255, 120, false,true,2, false,nil,nil,false)
end

CreateThread(function()
  while true do
    Wait(0)
    if active and active.steps and active.step then
      local step = active.steps[active.step]
      if step and step.coords then
        local ped = PlayerPedId()
        local pcoords = GetEntityCoords(ped)
        local dist = #(pcoords - step.coords)

        if dist < (GTNX_JOBS.cfg.client.drawDistance or 25.0) then
          drawMarkerAt(step.coords)
        end

        if dist < (GTNX_JOBS.cfg.client.interactDistance or 2.0) then
          -- validar
          BeginTextCommandDisplayHelp('STRING')
          AddTextComponentSubstringPlayerName('Presiona ~INPUT_CONTEXT~ para completar el paso (RP).')
          EndTextCommandDisplayHelp(0, false, true, 1)

          if IsControlJustPressed(0, 38) then -- E
            local reqId = newReqId()
            pending[reqId] = promise.new()
            TriggerServerEvent('gtnx:jobs:taskValidate', { x=pcoords.x, y=pcoords.y, z=pcoords.z }, reqId)
            local r = Citizen.Await(pending[reqId])

            if r.ok then
              if r.data.finished then
                notify(('Tarea finalizada: +$%d'):format(r.data.pay or 0), 'success')
                active = nil
                TriggerEvent('gtnx:jobs:taskLocalCleared')
              else
                active.step = r.data.step
                notify('Paso completado.', 'success')
              end
              -- actualizamos NUI estado
              SendNUIMessage({ type='jobs:taskUpdate', data=active })
            else
              notify('Error: '..tostring(r.err), 'error')
            end
          end
        end
      end
    end
  end
end)
