local C = GTNX_SECURITY.cfg

RegisterNetEvent('gtnx:security:challenge')
AddEventHandler('gtnx:security:challenge', function(payload)
  if not (C.integrity and C.integrity.enable) then return end
  payload = payload or {}

  local resp = {
    nonce = payload.nonce,
    client = {
      build = GetConvarInt('sv_enforceGameBuild', 0),
      name  = GetPlayerName(PlayerId()),
      -- podés agregar flags tuyos, pero no mandes cosas sensibles
    }
  }
  TriggerServerEvent('gtnx:security:challengeResp', resp)
end)
