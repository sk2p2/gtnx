local spectating = false
local targetServerId = 0
local saved = { coords=nil, heading=nil }

local function notify(msg, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Staff', text=msg, ms=1800 })
  else
    TriggerEvent('chat:addMessage', { args = { '^3STAFF', msg } })
  end
end

local function stopSpectate()
  if not spectating then return end
  spectating = false

  local ped = PlayerPedId()
  NetworkSetInSpectatorMode(false, ped)
  SetEntityVisible(ped, true, false)
  SetEntityCollision(ped, true, true)
  FreezeEntityPosition(ped, false)

  if saved.coords then
    DoScreenFadeOut(200); Wait(220)
    SetEntityCoords(ped, saved.coords.x, saved.coords.y, saved.coords.z, false, false, false, true)
    SetEntityHeading(ped, saved.heading or 0.0)
    Wait(120); DoScreenFadeIn(200)
  end

  saved.coords = nil
  saved.heading = nil
  notify('Spectate OFF', 'success')
end

RegisterNetEvent('gtnx:staff:spectate', function(state, target)
  if state == true then
    if spectating then stopSpectate() end
    targetServerId = tonumber(target) or 0
    local ped = PlayerPedId()
    saved.coords = GetEntityCoords(ped)
    saved.heading = GetEntityHeading(ped)

    local tPed = GetPlayerPed(GetPlayerFromServerId(targetServerId))
    if not tPed or tPed == 0 then
      notify('Target inválido.', 'error')
      return
    end

    spectating = true
    SetEntityVisible(ped, false, false)
    SetEntityCollision(ped, false, false)
    FreezeEntityPosition(ped, true)
    NetworkSetInSpectatorMode(true, tPed)
    notify(('Spectate ON -> ID %d'):format(targetServerId), 'info')

  else
    stopSpectate()
  end
end)

-- ESC para salir de spectate
CreateThread(function()
  while true do
    if not spectating then Wait(400) goto cont end
    Wait(0)
    if IsControlJustPressed(0, 322) then
      stopSpectate()
      TriggerServerEvent('gtnx:staff:server:spectateStop')
    end
    ::cont::
  end
end)
