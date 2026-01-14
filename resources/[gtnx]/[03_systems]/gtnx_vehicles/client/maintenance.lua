local C = GTNX_VEH.cfg
local lastTick = GetGameTimer()
local accumMin = 0.0

CreateThread(function()
  while true do
    Wait(1000)
    if not C.maintenance.enable then goto cont end
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 then goto cont end
    if GetPedInVehicleSeat(veh, -1) ~= ped then goto cont end
    if not GetIsVehicleEngineRunning(veh) then goto cont end

    accumMin = accumMin + (1.0/60.0)
    if accumMin >= 1.0 then
      accumMin = accumMin - 1.0
      -- desgaste visual simple (motor health baja un poco)
      local eng = GetVehicleEngineHealth(veh)
      eng = math.max(200.0, eng - (C.maintenance.wearPerMinute or 0.15))
      SetVehicleEngineHealth(veh, eng)
    end

    ::cont::
  end
end)
