-- Server-side exports for permission logic (optional for future panels)
exports('CanUseRestricted', function(src)
  if src <= 0 then return true end

  -- Prefer gtnx_power if exists
  if GetResourceState('gtnx_power') == 'started' and exports.gtnx_power and exports.gtnx_power.Has then
    local ok, allowed = pcall(function() return exports.gtnx_power:Has(src, GTNX_EMOTES.cfg.perms.restricted) end)
    if ok then return allowed == true end
  end

  return IsPlayerAceAllowed(src, GTNX_EMOTES.cfg.perms.restricted)
end)
