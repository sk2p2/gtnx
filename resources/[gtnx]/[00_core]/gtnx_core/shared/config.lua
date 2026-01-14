GTNX_CONFIG = GTNX_CONFIG or {}

GTNX_CONFIG.core = {
  debug = (GetConvar('gtnx:debug', '0') == '1'),
  env = GetConvar('gtnx:env', 'prod'), -- dev|stage|prod
  rpcTimeoutMs = tonumber(GetConvar('gtnx:rpcTimeoutMs', '8000')) or 8000,


  maxPayloadBytes = tonumber(GetConvar('gtnx:maxPayloadBytes', '60000')) or 60000,


  rate = {
    rpcPer10s = tonumber(GetConvar('gtnx:rpcPer10s', '30')) or 30,
    netEventPer10s = tonumber(GetConvar('gtnx:netEventPer10s', '60')) or 60,
  },
}
