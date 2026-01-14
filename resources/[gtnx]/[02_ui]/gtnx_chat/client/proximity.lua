-- Por ahora la proximidad la resuelve el server.
-- Acá dejamos helpers por si más adelante querés efectos locales (bubble, 3D text, etc).

GTNX_CHAT_CL = GTNX_CHAT_CL or {}

function GTNX_CHAT_CL.myCoords()
  local ped = PlayerPedId()
  local c = GetEntityCoords(ped)
  return c
end
