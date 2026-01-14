local function notify(msg, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Staff', text=msg, ms=2200 })
  else
    TriggerEvent('chat:addMessage', { args = { '^3STAFF', msg } })
  end
end

RegisterNetEvent('gtnx:staff:notify', notify)

RegisterNetEvent('gtnx:staff:teleport', function(coords)
  local ped = PlayerPedId()
  if not coords then return end
  DoScreenFadeOut(200); Wait(220)
  SetEntityCoords(ped, coords.x+0.0, coords.y+0.0, coords.z+0.0, false, false, false, true)
  Wait(120); DoScreenFadeIn(200)
end)

RegisterNetEvent('gtnx:staff:freeze', function(state)
  local ped = PlayerPedId()
  FreezeEntityPosition(ped, state == true)
end)

RegisterNetEvent('gtnx:staff:slap', function(dmg)
  local ped = PlayerPedId()
  ApplyDamageToPed(ped, tonumber(dmg) or 5, false)
end)

RegisterNetEvent('gtnx:staff:heal', function()
  local ped = PlayerPedId()
  SetEntityHealth(ped, GetEntityMaxHealth(ped))
end)

RegisterNetEvent('gtnx:staff:revive', function()
  -- placeholder (si usás un sistema de muerte, conectalo ahí)
  local ped = PlayerPedId()
  ClearPedTasksImmediately(ped)
  SetEntityHealth(ped, GetEntityMaxHealth(ped))
end)

RegisterNetEvent('gtnx:staff:mode', function(on)
  notify(on and 'Staff mode ON' or 'Staff mode OFF', 'success')
end)

RegisterNetEvent('gtnx:staff:notes:list', function(target, rows)
  rows = rows or {}
  notify(('Notas de ID %s: %d'):format(tostring(target), #rows), 'info')
  for _, r in ipairs(rows) do
    notify(('#%d · %s'):format(r.id, r.note), 'info')
  end
end)

-- Jail simple
RegisterNetEvent('gtnx:staff:jail', function(state, data)
  local ped = PlayerPedId()
  if state == true then
    data = data or {}
    if data.bucket then
      -- routing bucket server-side se setea automáticamente por ped? (no)
      -- FiveM routing bucket se setea server-side al jugador; acá solo teleport
    end
    local c = data.coords or { x=0,y=0,z=0,h=0 }
    DoScreenFadeOut(250); Wait(300)
    SetEntityCoords(ped, c.x, c.y, c.z, false, false, false, true)
    SetEntityHeading(ped, c.h or 0.0)
    Wait(200); DoScreenFadeIn(250)
    notify('Estás en jail.', 'error')
  else
    notify('Jail removido.', 'success')
  end
end)
