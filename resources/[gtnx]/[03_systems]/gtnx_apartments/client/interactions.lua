local open = false
local pending = {}
local seq = 0

local function notify(text, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Apartments', text=text, ms=2600 })
  else
    TriggerEvent('chat:addMessage', { args = { '^3Apartments', text } })
  end
end

local function newReqId()
  seq = seq + 1
  return ('%d:%d'):format(GetGameTimer(), seq)
end

local function requestServer(action, payload)
  local reqId = newReqId()
  local p = promise.new()
  pending[reqId] = p
  TriggerServerEvent('gtnx:apts:req', reqId, action, payload or {})
  local r = Citizen.Await(p)
  return r
end

RegisterNetEvent('gtnx:apts:resp', function(reqId, ok, data, err)
  local p = pending[reqId]
  if not p then return end
  pending[reqId] = nil
  p:resolve({ ok=ok==true, data=data, err=err })
end)

local function setOpen(state)
  open = state == true
  SetNuiFocus(open, open)
  SendNUIMessage({ type='apts:setOpen', data={ open=open } })
end

RegisterCommand('apartments', function()
  setOpen(true)
  SendNUIMessage({ type='apts:boot' })
end, false)

RegisterNUICallback('apts:close', function(_, cb)
  setOpen(false)
  cb({ ok=true })
end)

RegisterNUICallback('apts:req', function(body, cb)
  body = body or {}
  local action = tostring(body.action or '')
  local payload = body.payload or {}
  local r

  if action == 'catalog' or action == 'myUnit' or action == 'stats' then
    r = requestServer(action, payload)
    cb(r)
    return
  end

  if action == 'buy' then
    local reqId = newReqId()
    local p = promise.new()
    pending[reqId] = p
    TriggerServerEvent('gtnx:apts:buy', reqId, payload.unitId)
    cb(Citizen.Await(p))
    return
  end

  if action == 'rent' then
    local reqId = newReqId()
    local p = promise.new()
    pending[reqId] = p
    TriggerServerEvent('gtnx:apts:rent', reqId, payload.unitId)
    cb(Citizen.Await(p))
    return
  end

  if action == 'keysList' then
    local reqId = newReqId()
    local p = promise.new()
    pending[reqId] = p
    TriggerServerEvent('gtnx:apts:keysList', reqId, payload.unitId)
    cb(Citizen.Await(p))
    return
  end

  if action == 'keyGrant' then
    local reqId = newReqId()
    local p = promise.new()
    pending[reqId] = p
    TriggerServerEvent('gtnx:apts:keyGrant', reqId, payload.unitId, payload.targetOwnerId, payload.role)
    cb(Citizen.Await(p))
    return
  end

  if action == 'keyRevoke' then
    local reqId = newReqId()
    local p = promise.new()
    pending[reqId] = p
    TriggerServerEvent('gtnx:apts:keyRevoke', reqId, payload.unitId, payload.targetOwnerId)
    cb(Citizen.Await(p))
    return
  end

  if action == 'storageOpen' then
    local reqId = newReqId()
    local p = promise.new()
    pending[reqId] = p
    TriggerServerEvent('gtnx:apts:storageOpen', reqId, payload.unitId)
    cb(Citizen.Await(p))
    return
  end

  cb({ ok=false, err='unknown_action' })
end)

-- Feedback map errors -> user friendly
RegisterNetEvent('gtnx:apts:toast', function(msg, typ)
  notify(msg, typ or 'info')
end)

exports('OpenUI', function()
  ExecuteCommand('apartments')
end)
