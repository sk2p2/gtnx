local open = false
local payload = nil
local pending = {}
local seq = 0

local function notify(text, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Blackmarket', text=text, ms=2600 })
  else
    TriggerEvent('chat:addMessage', { args = { '^1BM', text } })
  end
end

RegisterNetEvent('gtnx:blackmarket:notify', function(msg, typ)
  notify(msg, typ or 'info')
end)

local function setOpen(state)
  open = state == true
  SetNuiFocus(open, open)
  SendNUIMessage({ type='bm:setOpen', data={ open=open } })
end

local function newReqId()
  seq = seq + 1
  return ('%d:%d'):format(GetGameTimer(), seq)
end

RegisterCommand(GTNX_BM.cfg.commands.open or 'bm', function()
  TriggerServerEvent('gtnx:blackmarket:open')
end, false)

RegisterCommand(GTNX_BM.cfg.commands.launder or 'launder', function(_, args)
  local amt = tonumber(args[1] or '')
  if not amt then
    notify('Uso: /launder <monto>', 'info')
    return
  end
  local reqId = newReqId()
  local p = promise.new()
  pending[reqId] = p
  TriggerServerEvent('gtnx:blackmarket:launder', amt, reqId)
  local r = Citizen.Await(p)
  if r.ok then
    notify(('Lavado iniciado: $%d (tarda ~%ds)'):format(r.data.amount, r.data.seconds), 'success')
  else
    notify('Error: '..tostring(r.err), 'error')
  end
end, false)

RegisterNetEvent('gtnx:blackmarket:payload', function(p)
  payload = p
  setOpen(true)
  SendNUIMessage({ type='bm:load', data=p })
end)

RegisterNetEvent('gtnx:blackmarket:buyResp', function(reqId, ok, data, err)
  local p = pending[reqId]
  if not p then return end
  pending[reqId] = nil
  p:resolve({ ok=ok==true, data=data, err=err })
end)

RegisterNetEvent('gtnx:blackmarket:launderResp', function(reqId, ok, data, err)
  local p = pending[reqId]
  if not p then return end
  pending[reqId] = nil
  p:resolve({ ok=ok==true, data=data, err=err })
end)

RegisterNUICallback('bm:close', function(_, cb)
  setOpen(false)
  cb({ ok=true })
end)

RegisterNUICallback('bm:buy', function(body, cb)
  body = body or {}
  local cart = body.cart
  if type(cart) ~= 'table' then cb({ ok=false, err='bad_cart' }) return end

  local reqId = newReqId()
  local p = promise.new()
  pending[reqId] = p
  TriggerServerEvent('gtnx:blackmarket:buy', cart, reqId)
  local r = Citizen.Await(p)

  if r.ok then
    notify(('Compra OK (sucio): $%d'):format(r.data.total or 0), 'success')
    if r.data.alert then
      notify('⚠️ Sentís que te vieron… (alerta RP)', 'error')
    end
  else
    notify('Error: '..tostring(r.err), 'error')
  end

  cb(r)
end)

RegisterNUICallback('bm:launder', function(body, cb)
  body = body or {}
  local amt = tonumber(body.amount or '')
  if not amt then cb({ ok=false, err='bad_amount' }) return end

  local reqId = newReqId()
  local p = promise.new()
  pending[reqId] = p
  TriggerServerEvent('gtnx:blackmarket:launder', amt, reqId)
  local r = Citizen.Await(p)

  if r.ok then
    notify(('Lavado iniciado: neto ~$%d'):format(r.data.net or 0), 'success')
  else
    notify('Error: '..tostring(r.err), 'error')
  end

  cb(r)
end)
