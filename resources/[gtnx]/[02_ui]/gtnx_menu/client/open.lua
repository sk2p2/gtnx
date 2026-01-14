local open = false
local last = 0

local function setOpen(state)
  open = state == true
  SetNuiFocus(open, open)
  SendNUIMessage({ type='menu:setOpen', data={ open=open } })
end

RegisterCommand('+gtnx_menu', function()
  local t = GetGameTimer()
  if (t - last) < 200 then return end
  last = t
  setOpen(true)
end, false)

RegisterCommand('-gtnx_menu', function() end, false)

RegisterKeyMapping('+gtnx_menu', 'Abrir menú GTNX', 'keyboard', 'F1')

-- ESC cierra
CreateThread(function()
  while true do
    Wait(0)
    if open and IsControlJustPressed(0, 322) then
      setOpen(false)
    end
  end
end)

RegisterNetEvent('gtnx:menu:open', function()
  setOpen(true)
end)

RegisterNetEvent('gtnx:menu:close', function()
  setOpen(false)
end)

exports('Open', function() setOpen(true) end)
exports('Close', function() setOpen(false) end)
exports('IsOpen', function() return open end)
