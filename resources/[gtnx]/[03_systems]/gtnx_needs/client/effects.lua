local last = { hunger=100.0, thirst=100.0, stress=0.0 }

local function notify(text, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Needs', text=text, ms=2300 })
  end
end

RegisterNetEvent('gtnx:needs:notify', function(msg, typ)
  notify(msg, typ or 'info')
end)

RegisterNetEvent('gtnx:needs:push', function(st)
  last = st or last

  -- Push a gtnx_hud si existe
  if GTNX_NEEDS.cfg.preferHudResource and GetResourceState('gtnx_hud') == 'started' and exports.gtnx_hud then
    pcall(function()
      exports.gtnx_hud:SetStatus({
        hunger = last.hunger,
        thirst = last.thirst,
        stress = last.stress,
      })
    end)
  end
end)

RegisterNetEvent('gtnx:needs:applyDamage', function(amount)
  amount = tonumber(amount) or 0
  if amount <= 0 then return end
  local ped = PlayerPedId()
  local hp = GetEntityHealth(ped)
  SetEntityHealth(ped, math.max(0, hp - math.floor(amount)))
end)

RegisterNetEvent('gtnx:needs:blackout', function(ms)
  ms = tonumber(ms) or 3500
  DoScreenFadeOut(800)
  Wait(900)
  ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.25)
  Wait(ms)
  DoScreenFadeIn(800)
end)

-- Stress effects loop (client-side visuals only)
CreateThread(function()
  while true do
    Wait(700)
    if not GTNX_NEEDS.cfg.stressEffects.enable then goto cont end

    local ped = PlayerPedId()
    local st = tonumber(last.stress) or 0

    if st >= (GTNX_NEEDS.cfg.stressEffects.high or 85) then
      ShakeGameplayCam('HAND_SHAKE', 0.18)
      SetPedMoveRateOverride(ped, 0.95)
    elseif st >= (GTNX_NEEDS.cfg.stressEffects.medium or 70) then
      ShakeGameplayCam('HAND_SHAKE', 0.10)
      SetPedMoveRateOverride(ped, 0.98)
    elseif st >= (GTNX_NEEDS.cfg.stressEffects.mild or 45) then
      SetPedMoveRateOverride(ped, 1.00)
    else
      SetPedMoveRateOverride(ped, 1.00)
    end

    ::cont::
  end
end)

-- Eventos para subir estrés desde gameplay (los vas a llamar desde otros scripts)
RegisterNetEvent('gtnx:needs:stressShot', function()
  TriggerServerEvent('gtnx:needs:stressAdd', GTNX_NEEDS.cfg.modifiers.shooting.stress or 0.8, 'shooting')
end)

RegisterNetEvent('gtnx:needs:stressDamaged', function()
  TriggerServerEvent('gtnx:needs:stressAdd', GTNX_NEEDS.cfg.modifiers.damaged.stress or 0.6, 'damaged')
end)
