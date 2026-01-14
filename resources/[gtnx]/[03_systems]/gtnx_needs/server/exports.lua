GTNX_NEEDS_SRV = GTNX_NEEDS_SRV or {}
local State = GTNX_NEEDS_SRV.State
local Stress = GTNX_NEEDS_SRV.Stress

local function attachInventoryIntegration()
  if not GTNX_NEEDS.cfg.inventoryIntegration.enable then return end
  if GetResourceState('gtnx_inventory') ~= 'started' then return end
  if not exports.gtnx_inventory or not exports.gtnx_inventory.RegisterUsableItem then return end

  for item, eff in pairs(GTNX_NEEDS.cfg.inventoryIntegration.consume or {}) do
    exports.gtnx_inventory:RegisterUsableItem(item, function(src, slotObj)
      -- consumir 1 item
      exports.gtnx_inventory:RemoveItem(src, item, 1, { reason='consume', needs=eff })
      local st = State.Modify(src, { hunger=eff.hunger or 0, thirst=eff.thirst or 0, stress=eff.stress or 0 })
      TriggerClientEvent('gtnx:needs:notify', src, ('Consumiste %s'):format(item), 'success')
      TriggerClientEvent('gtnx:needs:push', src, st)
    end)
  end
end

CreateThread(function()
  Wait(3500)
  attachInventoryIntegration()
end)

-- HUD push loop
CreateThread(function()
  Wait(3000)
  while true do
    Wait((GTNX_NEEDS.cfg.ticks.hudPushEverySec or 5) * 1000)
    for _, src in ipairs(GetPlayers()) do
      src = tonumber(src)
      if src then
        local _, st = State.Get(src)
        TriggerClientEvent('gtnx:needs:push', src, st)
      end
    end
  end
end)

exports('GetNeeds', function(src)
  local _, st = State.Get(src)
  return st
end)

exports('SetNeeds', function(src, v)
  return State.Set(src, v or {})
end)

exports('AddNeeds', function(src, delta)
  return State.Modify(src, delta or {})
end)

exports('AddStress', function(src, amount, reason)
  return Stress.Add(src, amount, reason or 'export')
end)

exports('SubStress', function(src, amount, reason)
  return Stress.Sub(src, amount, reason or 'export')
end)
