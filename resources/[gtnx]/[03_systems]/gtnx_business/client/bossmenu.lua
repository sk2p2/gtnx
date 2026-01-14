local open = false
local pending = {}
local seq = 0
local activeBizId = nil

local function notify(text, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Boss Menu', text=text, ms=2600 })
  else
    TriggerEvent('chat:addMessage', { args = { '^3Boss', text } })
  end
end

local function newReqId()
  seq = seq + 1
  return ('%d:%d'):format(GetGameTimer(), seq)
end

RegisterNetEvent('gtnx:biz:resp', function(reqId, ok, data, err)
  local p = pending[reqId]
  if not p then return end
  pending[reqId] = nil
  p:resolve({ ok=ok==true, data=data, err=err })
end)

local function request(action, payload)
  local reqId = newReqId()
  local p = promise.new()
  pending[reqId] = p
  TriggerServerEvent('gtnx:biz:req', reqId, action, payload or {})
  return Citizen.Await(p)
end

local function setOpen(state)
  open = state == true
  SetNuiFocus(open, open)
  SendNUIMessage({ type='biz:setOpen', data={ open=open } })
end

RegisterCommand('boss', function(_, args)
  local bizId = tonumber(args[1] or '')
  if not bizId then
    notify('Uso: /boss <bizId>', 'warn')
    return
  end
  activeBizId = bizId
  setOpen(true)
  SendNUIMessage({ type='biz:boot', data={ bizId=bizId } })
end, false)

RegisterNUICallback('biz:close', function(_, cb)
  setOpen(false)
  cb({ ok=true })
end)

RegisterNUICallback('biz:req', function(body, cb)
  body = body or {}
  local action = tostring(body.action or '')
  local payload = body.payload or {}
  if not activeBizId then
    cb({ ok=false, err='no_biz' })
    return
  end
  payload.bizId = activeBizId
  local r = request(action, payload)
  cb(r)
end)
