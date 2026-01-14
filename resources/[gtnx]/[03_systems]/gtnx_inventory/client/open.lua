local open = false
local pending = {}
local seq = 0

local function notify(text, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Inventario', text=text, ms=2400 })
  else
    TriggerEvent('chat:addMessage', { args = { '^2INV', text } })
  end
end

RegisterNetEvent('gtnx:inv:notify', function(msg, typ)
  notify(msg, typ or 'info')
end)

local function setOpen(state)
  open = state == true
  SetNuiFocus(open, open)
  SendNUIMessage({ type='inv:setOpen', data={ open=open } })
end

local function newReqId()
  seq = seq + 1
  return ('%d:%d'):format(GetGameTimer(), seq)
end

RegisterCommand(GTNX_INV.cfg.commands.inv or 'inv', function()
  if not GTNX_INV.cfg.ui.enable then
    notify('UI deshabilitada.', 'error')
    return
  end
  TriggerServerEvent('gtnx:inv:open')
end, false)

RegisterNetEvent('gtnx:inv:openClient', function()
  ExecuteCommand(GTNX_INV.cfg.commands.inv or 'inv')
end)

RegisterNetEvent('gtnx:inv:state', function(state)
  setOpen(true)
  SendNUIMessage({ type='inv:load', data=state })
end)

RegisterNetEvent('gtnx:inv:containerState', function(state)
  -- for future: show container tab; for now we just display it as secondary inventory
  SendNUIMessage({ type='inv:container', data=state })
end)

RegisterNetEvent('gtnx:inv:actionResp', function(reqId, ok, data, err)
  local p = pending[reqId]
  if not p then return end
  pending[reqId] = nil
  p:resolve({ ok=ok==true, data=data, err=err })
end)

RegisterNetEvent('gtnx:inv:craftResp', function(reqId, ok, data, err)
  local p = pending[reqId]
  if not p then return end
  pending[reqId] = nil
  p:resolve({ ok=ok==true, data=data, err=err })
end)

RegisterNUICallback('inv:close', function(_, cb)
  setOpen(false)
  cb({ ok=true })
end)

RegisterNUICallback('inv:action', function(body, cb)
  body = body or {}
  local reqId = newReqId()
  local p = promise.new()
  pending[reqId] = p
  TriggerServerEvent('gtnx:inv:action', body.action, body.data, reqId)
  local r = Citizen.Await(p)
  cb(r)
end)

RegisterNUICallback('inv:craft', function(body, cb)
  body = body or {}
  local reqId = newReqId()
  local p = promise.new()
  pending[reqId] = p
  TriggerServerEvent('gtnx:inv:craft', tostring(body.recipeId or ''), reqId)
  local r = Citizen.Await(p)
  if r.ok then notify(('Craft iniciado (~%ds)'):format(r.data.seconds or 0), 'success')
  else notify('Error: '..tostring(r.err), 'error') end
  cb(r)
end)

-- Simple drop visual (client side)
RegisterNetEvent('gtnx:inv:spawnDrop', function(drop)
  -- placeholder: you can later spawn prop + 3D text
  notify(('Tiraste %dx %s'):format(drop.qty or 1, drop.item or 'item'), 'info')
end)
