GTNX_SECURITY = {
  strict = GTNX_FLAG('security.strict'),
}

local function sizeofPayload(obj)
  local ok, encoded = pcall(json.encode, obj)
  if not ok then return 9999999 end
  return #encoded
end

function GTNX_SECURITY.ValidatePayload(payload)
  if payload == nil then return false, GTNX_LOCALE.invalid_payload end
  if sizeofPayload(payload) > (GTNX_CONFIG.core.maxPayloadBytes or 60000) then
    return false, 'Payload demasiado grande.'
  end
  return true
end

function GTNX_SECURITY.Debug(msg)
  if GTNX_CONFIG.core.debug then
    print(('[gtnx_core][debug] %s'):format(msg))
  end
end
