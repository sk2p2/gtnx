local function notify(msg, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit')=='started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Llaves', text=msg, ms=1800 })
  else
    TriggerEvent('chat:addMessage', { args = { '^3KEYS', msg } })
  end
end

-- U -> lock/unlock
CreateThread(function()
  while true do
    Wait(0)
    if IsControlJustPressed(0, 303) then -- U
      local ped = PlayerPedId()
      local veh = GetVehiclePedIsIn(ped, false)
      if veh == 0 then
        -- si no está en veh, intenta cerca
        local p = GetEntityCoords(ped)
        veh = GetClosestVehicle(p.x, p.y, p.z, 8.0, 0, 71)
      end
      if veh ~= 0 then
        local lock = GetVehicleDoorLockStatus(veh)
        local newLock = (lock == 1) and 2 or 1
        SetVehicleDoorsLocked(veh, newLock)
        notify(newLock == 2 and 'Cerrado' or 'Abierto', 'info')
      end
    end
  end
end)
