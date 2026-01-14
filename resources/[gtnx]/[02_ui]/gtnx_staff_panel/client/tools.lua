local frozen = false
local spectating = false
local savedPos = nil

local function notify(text, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_hud') == 'started' and exports.gtnx_hud and exports.gtnx_hud.Notify then
    exports.gtnx_hud:Notify({ type=typ, title='Staff', text=text, ms=2500 })
  else
    TriggerEvent('chat:addMessage', { args = { '^3Staff', text } })
  end
end

RegisterNetEvent('gtnx:staffpanel:freeze', function(state)
  frozen = state == true
  local ped = PlayerPedId()
  FreezeEntityPosition(ped, frozen)
  SetPlayerControl(PlayerId(), not frozen, 0)
  notify(frozen and 'Freeze ON' or 'Freeze OFF', frozen and 'warn' or 'success')
end)

RegisterNetEvent('gtnx:staffpanel:spectate', function(targetSrc)
  local mePed = PlayerPedId()

  if spectating then
    -- stop
    NetworkSetInSpectatorMode(false, mePed)
    spectating = false
    if savedPos then
      SetEntityCoords(mePed, savedPos.x, savedPos.y, savedPos.z, false, false, false, false)
      savedPos = nil
    end
    notify('Spectate OFF', 'success')
    return
  end

  local t = tonumber(targetSrc or -1)
  if not t or t <= 0 then
    notify('Target inválido para spectate', 'error')
    return
  end

  local tPed = GetPlayerPed(GetPlayerFromServerId(t))
  if not tPed or tPed == 0 then
    notify('No se pudo obtener ped del target', 'error')
    return
  end

  savedPos = GetEntityCoords(mePed)
  NetworkSetInSpectatorMode(true, tPed)
  spectating = true
  notify(('Spectate ON -> %d'):format(t), 'warn')
end)
