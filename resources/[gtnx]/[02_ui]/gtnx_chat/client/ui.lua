local isOpen = false
local lastOpen = 0

local function setOpen(state)
  isOpen = state == true
  SetNuiFocus(isOpen, isOpen)
  SendNUIMessage({ type='chat:setOpen', open=isOpen })
end

local function pushMessage(payload)
  SendNUIMessage({ type='chat:push', data=payload })
end

RegisterNetEvent('gtnx:chat:push', function(payload)
  pushMessage(payload)
end)

RegisterNUICallback('chat:send', function(data, cb)
  local channel = data and data.channel or 'ic'
  local msg = data and data.msg or ''
  TriggerServerEvent('gtnx:chat:send', channel, msg)
  cb({ ok = true })
end)

RegisterNUICallback('chat:close', function(_, cb)
  setOpen(false)
  cb({ ok = true })
end)

-- Tecla T abre input
RegisterCommand('+gtnx_chat_open', function()
  local t = GetGameTimer()
  if (t - lastOpen) < 200 then return end
  lastOpen = t
  setOpen(true)
end, false)

RegisterCommand('-gtnx_chat_open', function() end, false)

RegisterKeyMapping('+gtnx_chat_open', 'Abrir chat GTNX', 'keyboard', 't')

-- Escape cierra
CreateThread(function()
  while true do
    Wait(0)
    if isOpen and IsControlJustPressed(0, 322) then -- ESC
      setOpen(false)
    end
  end
end)

-- Mensaje inicial (opcional)
CreateThread(function()
  Wait(1500)
  pushMessage({
    channel='system',
    name='Sistema',
    msg='Chat GTNX cargado. /ooc /low /s /me /do /sc',
    ts=os.time(),
  })
end)
