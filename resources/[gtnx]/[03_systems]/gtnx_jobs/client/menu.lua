local open = false
local pending = {}
local seq = 0

local function notify(text, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Jobs', text=text, ms=2500 })
  else
    TriggerEvent('chat:addMessage', { args = { '^5JOBS', text } })
  end
end

local function setOpen(state)
  open = state == true
  SetNuiFocus(open, open)
  SendNUIMessage({ type='jobs:setOpen', data={ open=open } })
end

local function newReqId()
  seq = seq + 1
  return ('%d:%d'):format(GetGameTimer(), seq)
end

RegisterCommand(GTNX_JOBS.cfg.commands.jobs or 'jobs', function()
  if not GTNX_JOBS.cfg.ui.enable then
    notify('UI deshabilitada.', 'error')
    return
  end
  setOpen(true)
  -- pedimos data al server
  TriggerServerEvent('gtnx:jobs:uiOpen')
end, false)

RegisterNUICallback('jobs:close', function(_, cb)
  setOpen(false)
  cb({ ok=true })
end)

RegisterNUICallback('jobs:apply', function(body, cb)
  local reqId = newReqId()
  pending[reqId] = promise.new()
  TriggerServerEvent('gtnx:jobs:apply', tostring(body.jobId or ''), reqId)
  local r = Citizen.Await(pending[reqId])
  pending[reqId]=nil
  if not r.ok then notify('Error: '..tostring(r.err), 'error') else notify('Trabajo asignado.', 'success') end
  cb(r)
end)

RegisterNUICallback('jobs:quit', function(_, cb)
  local reqId = newReqId()
  pending[reqId] = promise.new()
  TriggerServerEvent('gtnx:jobs:quit', reqId)
  local r = Citizen.Await(pending[reqId])
  pending[reqId]=nil
  if not r.ok then notify('Error: '..tostring(r.err), 'error') else notify('Renunciaste.', 'success') end
  cb(r)
end)

RegisterNUICallback('jobs:clockIn', function(_, cb)
  local reqId = newReqId()
  pending[reqId] = promise.new()
  TriggerServerEvent('gtnx:jobs:clockIn', reqId)
  local r = Citizen.Await(pending[reqId])
  pending[reqId]=nil
  if not r.ok then notify('Error: '..tostring(r.err), 'error') else notify('Clock-in OK.', 'success') end
  cb(r)
end)

RegisterNUICallback('jobs:clockOut', function(_, cb)
  local reqId = newReqId()
  pending[reqId] = promise.new()
  TriggerServerEvent('gtnx:jobs:clockOut', reqId)
  local r = Citizen.Await(pending[reqId])
  pending[reqId]=nil
  if r.ok then
    notify(('Clock-out (%d min).'):format((r.data and r.data.minutes) or 0), 'success')
  else
    notify('Error: '..tostring(r.err), 'error')
  end
  cb(r)
end)

RegisterNUICallback('jobs:taskStart', function(_, cb)
  local reqId = newReqId()
  pending[reqId] = promise.new()
  TriggerServerEvent('gtnx:jobs:taskStart', reqId)
  local r = Citizen.Await(pending[reqId])
  pending[reqId]=nil
  if r.ok then notify('Tarea iniciada.', 'success') else notify('Error: '..tostring(r.err), 'error') end
  cb(r)
end)

RegisterNetEvent('gtnx:jobs:resp', function(reqId, ok, data, err)
  local p = pending[reqId]
  if not p then return end
  p:resolve({ ok=ok==true, data=data, err=err })
end)

RegisterNUICallback('jobs:close', function(_, cb)
  setOpen(false)
  cb({ ok=true })
end)

RegisterNUICallback('jobs:apply', function(body, cb)
  local reqId = newReqId()
  pending[reqId] = promise.new()
  TriggerServerEvent('gtnx:jobs:apply', tostring(body.jobId or ''), reqId)
  local r = Citizen.Await(pending[reqId])
  pending[reqId]=nil
  cb(r)
end)

RegisterNUICallback('jobs:quit', function(_, cb)
  local reqId = newReqId()
  pending[reqId] = promise.new()
  TriggerServerEvent('gtnx:jobs:quit', reqId)
  local r = Citizen.Await(pending[reqId])
  pending[reqId]=nil
  cb(r)
end)

RegisterNUICallback('jobs:clockIn', function(_, cb)
  local reqId = newReqId()
  pending[reqId] = promise.new()
  TriggerServerEvent('gtnx:jobs:clockIn', reqId)
  local r = Citizen.Await(pending[reqId])
  pending[reqId]=nil
  cb(r)
end)

RegisterNUICallback('jobs:clockOut', function(_, cb)
  local reqId = newReqId()
  pending[reqId] = promise.new()
  TriggerServerEvent('gtnx:jobs:clockOut', reqId)
  local r = Citizen.Await(pending[reqId])
  pending[reqId]=nil
  cb(r)
end)

RegisterNUICallback('jobs:taskStart', function(_, cb)
  local reqId = newReqId()
  pending[reqId] = promise.new()
  TriggerServerEvent('gtnx:jobs:taskStart', reqId)
  local r = Citizen.Await(pending[reqId])
  pending[reqId]=nil
  if r.ok then
    TriggerEvent('gtnx:jobs:setClientTask', r.data)
    TriggerServerEvent('gtnx:jobs:clientTaskSet', r.data) -- opcional
  end
  cb(r)
end)

AddEventHandler('gtnx:jobs:setClientTask', function(st)
  TriggerEvent('gtnx:jobs:taskLocalCleared')
  TriggerEvent('gtnx:jobs:taskLocalSet', st)
  TriggerEvent('gtnx:jobs:taskUpdateUI', st)
  TriggerEvent('gtnx:jobs:taskSet', st)
end)

AddEventHandler('gtnx:jobs:taskLocalSet', function(st)
  TriggerEvent('gtnx:jobs:taskActive', st)
  TriggerEvent('gtnx:jobs:taskPush', st)
  TriggerEvent('gtnx:jobs:taskClient', st)
  TriggerEvent('gtnx:jobs:taskNow', st)
  TriggerEvent('gtnx:jobs:task', st)
  TriggerEvent('gtnx:jobs:taskSetActive', st)
  TriggerEvent('gtnx:jobs:setActive', st)
  TriggerEvent('gtnx:jobs:active', st)
  TriggerEvent('gtnx:jobs:task-apply', st)
  TriggerEvent('gtnx:jobs:task:apply', st)
  TriggerEvent('gtnx:jobs:task:set', st)
  TriggerEvent('gtnx:jobs:task:setActive', st)
  TriggerEvent('gtnx:jobs:taskSet', st)
  TriggerEvent('gtnx:jobs:task:setActive', st)
  TriggerEvent('gtnx:jobs:taskState', st)
  TriggerEvent('gtnx:jobs:task:setState', st)
  TriggerEvent('gtnx:jobs:taskActiveState', st)
  TriggerEvent('gtnx:jobs:taskActiveChanged', st)
  TriggerEvent('gtnx:jobs:taskClientState', st)
  TriggerEvent('gtnx:jobs:taskClientChanged', st)
  TriggerEvent('gtnx:jobs:taskLocalChanged', st)
  TriggerEvent('gtnx:jobs:setActiveTask', st)
  TriggerEvent('gtnx:jobs:activeTask', st)
  TriggerEvent('gtnx:jobs:taskActive', st)
  TriggerEvent('gtnx:jobs:setActiveTaskState', st)
  TriggerEvent('gtnx:jobs:setActiveTask', st)

  TriggerServerEvent('gtnx:jobs:syncActiveTask', st)
  TriggerServerEvent('gtnx:jobs:sync', st)
  -- lo importante:
  TriggerEvent('gtnx:jobs:taskUI', st)
end)

AddEventHandler('gtnx:jobs:taskUpdateUI', function(st)
  SendNUIMessage({ type='jobs:taskUpdate', data=st })
end)


RegisterNetEvent('gtnx:jobs:uiData', function(payload)
  SendNUIMessage({ type='jobs:load', data=payload })
end)
