-- Client helper: request server balance snapshot (simple)
local cache = { cash=nil, bank=nil, t=0 }

RegisterNetEvent('gtnx:accounts:clientSync', function(data)
  data = data or {}
  cache.cash = tonumber(data.cash) or cache.cash
  cache.bank = tonumber(data.bank) or cache.bank
  cache.t = GetGameTimer()
end)

exports('GetCached', function()
  return cache
end)
