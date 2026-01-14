local open = false
local pending = {}
local seq = 0

local function notify(text, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Documentos', text=text, ms=2600 })
  else
    TriggerEvent('chat:addMessage', { args = { '^3Docs', text } })
  end
end

local function newReqId()
  seq = seq + 1
  return ('%d:%d'):format(GetGameTimer(), seq)
end

local function setOpen(state)
  open = state == true
  SetNuiFocus(open, open)
  SendNUIMessage({ type='docs:setOpen', data={ open=open } })
end

RegisterNetEvent('gtnx:docs:toast', function(msg, typ)
  notify(msg, typ or 'info')
end)

RegisterNetEvent('gtnx:docs:openMyDocs', function(payload)
  setOpen(true)
  SendNUIMessage({ type='docs:load', data=payload })
end)

RegisterNetEvent('gtnx:docs:openViewer', function(token, docType)
  setOpen(true)
  SendNUIMessage({ type='docs:token', data={ token=token, docType=docType } })
  -- request token data from server
  CreateThread(function()
    local reqId = newReqId()
    local p = promise.new()
    pending[reqId] = p
    TriggerServerEvent('gtnx:docs:reqToken', reqId, token)
    local r = Citizen.Await(p)
    if not r.ok then
      notify('No se pudo abrir: '..tostring(r.err or 'token'), 'error')
      setOpen(false)
      return
    end
    SendNUIMessage({ type='docs:load', data=r.data })
  end)
end)

RegisterNetEvent('gtnx:docs:respToken', function(reqId, ok, data, err)
  local p = pending[reqId]
  if not p then return end
  pending[reqId] = nil
  p:resolve({ ok=ok==true, data=data, err=err })
end)

RegisterNUICallback('docs:close', function(_, cb)
  setOpen(false)
  cb({ ok=true })
end)
