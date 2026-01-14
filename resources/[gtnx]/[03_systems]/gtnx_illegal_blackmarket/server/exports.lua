GTNX_BM_SRV = GTNX_BM_SRV or {}
local Market = GTNX_BM_SRV.Market
local Launder = GTNX_BM_SRV.Launder
local Risk = GTNX_BM_SRV.Risk

exports('OpenPayload', function(src) return Market.BuildPayload(src) end)
exports('Purchase', function(src, cart) return Market.Purchase(src, cart) end)
exports('StartLaunder', function(src, amount) return Launder.Start(src, amount) end)

exports('GetHeat', function(ownerId) return Risk.GetHeat(ownerId) end)
exports('AddHeat', function(ownerId, delta) return Risk.AddHeat(ownerId, delta) end)
