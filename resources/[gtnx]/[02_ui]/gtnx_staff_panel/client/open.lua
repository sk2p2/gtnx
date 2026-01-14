local isOpen = false
local lastToggle = 0

local function setOpen(state)
  isOpen = state == true
  SetNuiFocus(isOpen, isOpen)
  SendNUIMessage({ type='staff:setOpen', data={ open=isOpen } })
end

RegisterCommand('+gtnx_staff_panel', function()
  local t = GetGameTimer()
  if (t - lastToggle) < 200 then return end
  lastToggle = t
  TriggerServerEvent('gtnx:staffpanel:requestOpen')
end, false)

RegisterCommand('-gtnx_staff_panel', function() end, false)
RegisterKeyMapping('+gtnx_staff_panel', 'Abrir Staff Panel (GTNX)', 'keyboard', GTNX_STAFFP.cfg.openKey or 'F10')

RegisterNetEvent('gtnx:staffpanel:open', function()
  setOpen(true)
end)

RegisterNetEvent('gtnx:staffpanel:close', function()
  setOpen(false)
end)

CreateThread(function()
  while true do
    Wait(0)
    if isOpen and IsControlJustPressed(0, 322) then -- ESC
      setOpen(false)
    end
  end
end)

exports('Open', function()
  TriggerServerEvent('gtnx:staffpanel:requestOpen')
end)

exports('Close', function()
  setOpen(false)
end)
