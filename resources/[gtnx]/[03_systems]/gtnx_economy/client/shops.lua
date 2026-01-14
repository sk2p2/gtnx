local open = false
local pending = {}
local seq = 0
local current = nil

local function notify(text, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Economía', text=text, ms=2600 })
  else
    TriggerEvent('chat:addMessage', { args = { '^3Eco', text } })
  end
end

RegisterNetEvent('gtnx:economy:notify', function(msg, typ)
  notify(msg, typ or 'info')
end)

local function setOpen(state)
  open = state == true
  SetNuiFocus(open, open)
  SendNUIMessage({ type='shop:setOpen', data={ open=open } })
end

local function newReqId()
  seq = seq + 1
  return ('%d:%d'):format(GetGameTimer(), seq)
end

RegisterCommand(GTNX_ECO.cfg.shops.command or 'shop', function(_, args)
  local storeId = tostring(args[1] or '24_7')
  TriggerServerEvent('gtnx:economy:openShop', storeId)
end, false)

RegisterNetEvent('gtnx:economy:shopPayload', function(payload)
  current = payload
  setOpen(true)
  SendNUIMessage({ type='shop:load', data=payload })
end)

RegisterNetEvent('gtnx:economy:buyResp', function(reqId, ok, data, err)
  local p = pending[reqId]
  if not p then return end
  pending[reqId] = nil
  p:resolve({ ok=ok==true, data=data, err=err })
end)

RegisterNUICallback('shop:close', function(_, cb)
  setOpen(false)
  cb({ ok=true })
end)

RegisterNUICallback('shop:buy', function(body, cb)
  body = body or {}
  if not current then cb({ ok=false, err='no_store' }) return end

  local cart = body.cart
  local reqId = newReqId()
  local p = promise.new()
  pending[reqId] = p

  TriggerServerEvent('gtnx:economy:buy', current.storeId, cart, reqId)
  local r = Citizen.Await(p)

  if r.ok then
    notify(('Compra realizada: $%d'):format(r.data.total or 0), 'success')
  else
    notify('Error: '..tostring(r.err or 'failed'), 'error')
  end

  cb(r)
end)
