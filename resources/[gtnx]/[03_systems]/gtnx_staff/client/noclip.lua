local noclip = false
local speedIndex = 2
local speeds = { 0.6, 1.2, 2.2, 3.6, 6.0 }

local function notify(msg, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Staff', text=msg, ms=1600 })
  else
    TriggerEvent('chat:addMessage', { args = { '^3STAFF', msg } })
  end
end

RegisterNetEvent('gtnx:staff:noclip', function()
  noclip = not noclip
  local ped = PlayerPedId()
  SetEntityInvincible(ped, noclip)
  SetEntityCollision(ped, not noclip, not noclip)
  FreezeEntityPosition(ped, false)
  notify(noclip and ('Noclip ON (speed '..speedIndex..')') or 'Noclip OFF', 'success')
end)

CreateThread(function()
  while true do
    if not noclip then Wait(400) goto cont end
    Wait(0)

    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    local camRot = GetGameplayCamRot(2)
    local camHeading = math.rad(camRot.z)
    local forward = vector3(-math.sin(camHeading), math.cos(camHeading), 0.0)

    local s = speeds[speedIndex] or 1.2
    local move = vector3(0,0,0)

    -- W/S
    if IsControlPressed(0, 32) then move = move + forward end
    if IsControlPressed(0, 33) then move = move - forward end
    -- A/D (strafe)
    local right = vector3(forward.y, -forward.x, 0.0)
    if IsControlPressed(0, 34) then move = move - right end
    if IsControlPressed(0, 35) then move = move + right end
    -- Space / Ctrl
    if IsControlPressed(0, 22) then move = move + vector3(0,0,1) end
    if IsControlPressed(0, 36) then move = move - vector3(0,0,1) end

    -- speed cycle (SHIFT)
    if IsControlJustPressed(0, 21) then
      speedIndex = speedIndex + 1
      if speedIndex > #speeds then speedIndex = 1 end
      notify('Noclip speed '..speedIndex, 'info')
    end

    local newPos = pos + (move * s)
    SetEntityCoordsNoOffset(ped, newPos.x, newPos.y, newPos.z, true, true, true)
    SetEntityVelocity(ped, 0.0, 0.0, 0.0)
    SetEntityCollision(ped, false, false)
    SetEntityInvincible(ped, true)

    ::cont::
  end
end)
