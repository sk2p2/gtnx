local req = 0
local opened = false

local function notify(msg, typ)
  typ = typ or 'info'
  if GTNX_VIP.cfg.ui.useUiKitIfPresent and GetResourceState('gtnx_ui_kit')=='started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='VIP', text=msg, ms=2200 })
  else
    TriggerEvent('chat:addMessage', { args = { '^3VIP', msg } })
  end
end

RegisterNetEvent('gtnx:vip:notify', notify)

local function openVip()
  req = req + 1
  TriggerServerEvent('gtnx:vip:request', req)
end

RegisterCommand(GTNX_VIP.cfg.commands.vip, function()
  openVip()
end, false)

RegisterNetEvent('gtnx:vip:resp', function(reqId, ok, data)
  if reqId ~= req then return end
  if not ok then notify('No se pudo abrir VIP.', 'error'); return end
  SetNuiFocus(true, true)
  opened = true
  SendNUIMessage({ type='vip:open', data=data })
end)

RegisterNUICallback('vip:close', function(_, cb)
  SetNuiFocus(false, false)
  opened = false
  cb(true)
end)

CreateThread(function()
  while true do
    Wait(0)
    if opened and IsControlJustPressed(0, 322) then -- ESC
      SetNuiFocus(false,false)
      opened = false
      SendNUIMessage({ type='vip:close' })
    end
  end
end)
