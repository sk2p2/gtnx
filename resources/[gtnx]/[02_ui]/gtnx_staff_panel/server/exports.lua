exports('ListOnline', function()
  return GTNX_STAFFP_SRV.ListOnline()
end)

exports('CanOpen', function(src)
  if exports.gtnx_power and exports.gtnx_power.Has then
    local ok, allowed = pcall(function()
      return exports.gtnx_power:Has(src, GTNX_STAFFP.cfg.perms.panel)
    end)
    if ok then return allowed == true end
  end
  return IsPlayerAceAllowed(src, GTNX_STAFFP.cfg.perms.panel)
end)
