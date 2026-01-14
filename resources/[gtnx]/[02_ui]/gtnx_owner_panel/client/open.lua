local isOpen = false
local lastToggle = 0

local function setOpen(state)
  isOpen = state == true
  SetNuiFocus(isOpen, isOpen)
  SendNUIMessage({ type='owner:setOpen', data={ open=isOpen } })
end

RegisterCommand('+gtnx_owner_panel', function()
  local t = GetGameTimer()
  if (t - lastToggle) < 200 then return end
  lastToggle = t
  TriggerServerEvent('gtnx:owner:requestOpen')
end, false)

RegisterCommand('-gtnx_owner_panel', function() end, false)
RegisterKeyMapping('+gtnx_owner_panel', 'Abrir Owner Panel (GTNX)', 'keyboard', GTNX_OWNER.cfg.openKey or 'F11')

RegisterNetEvent('gtnx:owner:open', function()
  setOpen(true)
end)

RegisterNetEvent('gtnx:owner:close', function()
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
  TriggerServerEvent('gtnx:owner:requestOpen')
end)

exports('Close', function()
  setOpen(false)
end)
