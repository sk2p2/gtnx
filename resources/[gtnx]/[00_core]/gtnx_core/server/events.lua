GTNX_EVENTS = {}

-- Wrapper para registrar net events con rate-limit y payload validation
function GTNX_EVENTS.Register(name, opts, handler)
  opts = opts or {}
  local key = opts.key or name
  local limit = opts.per10s or GTNX_CONFIG.core.rate.netEventPer10s

  RegisterNetEvent(name, function(payload)
    local src = source

    if not GTNX_RATELIMIT.Allow(src, key, limit) then
      return
    end

    local okPayload = true
    if opts.validate ~= false then
      okPayload = select(1, GTNX_SECURITY.ValidatePayload(payload))
    end
    if not okPayload then return end

    handler(src, payload)
  end)
end
