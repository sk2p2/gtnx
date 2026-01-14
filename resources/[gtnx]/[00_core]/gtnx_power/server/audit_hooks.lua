GTNX_PWR_AUDIT = {}

local function auditAvailable()
  return GetResourceState('gtnx_audit') == 'started' and exports.gtnx_audit ~= nil
end

function GTNX_PWR_AUDIT.Log(event, actorSrc, targetIdentifier, meta)
  if not auditAvailable() then return end
  exports.gtnx_audit:Log(GTNX_AUDIT_LEVEL.INFO, event, actorSrc, nil, {
    targetIdentifier = targetIdentifier,
    meta = meta or {}
  })
end
