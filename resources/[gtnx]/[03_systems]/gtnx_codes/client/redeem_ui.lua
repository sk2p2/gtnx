local open = false
local pending = {}
local seq = 0

local function notify(text, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Códigos', text=text, ms=2600 })
  else
    TriggerEvent('chat:addMessage', { args = { '^3Códigos', text } })
  end
end

local function newReqId()
  seq = seq + 1
  return ('%d:%d'):format(GetGameTimer(), seq)
end

local function setOpen(state)
  open = state == true
  SetNuiFocus(open, open)
  SendNUIMessage({ type='codes:setOpen', data={ open=open } })
end

RegisterCommand(GTNX_CODES.cfg.commandOpen or 'redeem', function()
  setOpen(true)
  SendNUIMessage({ type='codes:boot' })
end, false)

RegisterNUICallback('codes:close', function(_, cb)
  setOpen(false)
  cb({ ok=true })
end)

RegisterNetEvent('gtnx:codes:resp', function(reqId, ok, data, err)
  local p = pending[reqId]
  if not p then return end
  pending[reqId] = nil
  p:resolve({ ok=ok==true, data=data, err=err })
end)

RegisterNUICallback('codes:redeem', function(body, cb)
  body = body or {}
  local code = body.code
  local reqId = newReqId()
  local p = promise.new()
  pending[reqId] = p

  TriggerServerEvent('gtnx:codes:redeem', reqId, code)
  local r = Citizen.Await(p)

  if r.ok then
    notify('Código canjeado correctamente.', 'success')
  else
    notify('Error: '..tostring(r.err or 'failed'), 'error')
  end

  cb(r)
end)

exports('Open', function()
  ExecuteCommand(GTNX_CODES.cfg.commandOpen or 'redeem')
end)
