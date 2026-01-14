exports('OpenShop', function(storeId)
  ExecuteCommand(('%s %s'):format(GTNX_ECO.cfg.shops.command or 'shop', tostring(storeId or '24_7')))
end)
