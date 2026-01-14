exports('GetOverview', function()
  return {
    power = GTNX_OWNER_SRV.GetPowerOverview(),
    economy = GTNX_OWNER_SRV.GetEconomyState(),
    online = GTNX_OWNER_SRV.ListOnline(),
  }
end)
