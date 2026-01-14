GTNX_CHAR = {}

-- Setea el characterId actual del player (lo va a usar esx_identity o nuestro sistema después)
function GTNX_CHAR.SetActive(src, characterId)
  local p = GTNX_PLAYERS.Upsert(src)
  p.characterId = characterId

  if GTNX_FLAG('audit.enabled') and exports.gtnx_audit then
    exports.gtnx_audit:Log(GTNX_AUDIT_LEVEL.INFO, GTNX_AUDIT_EVENTS.CHARACTER_SELECT, src, nil, {
      characterId = characterId
    })
  end
end

function GTNX_CHAR.GetActive(src)
  local p = GTNX_PLAYERS.Get(src)
  return p and p.characterId or nil
end
