GTNX_PLAYERS = {
  bySrc = {},
}

local function mkPlayer(src)
  local ids = GTNX_IDENT.GetAll(src)
  return {
    src = src,
    name = GetPlayerName(src),
    ids = ids,
    joinedAt = os.time(),
    characterId = nil,
  }
end

function GTNX_PLAYERS.Get(src)
  return GTNX_PLAYERS.bySrc[src]
end

function GTNX_PLAYERS.Upsert(src)
  GTNX_PLAYERS.bySrc[src] = GTNX_PLAYERS.bySrc[src] or mkPlayer(src)
  -- refresh name
  GTNX_PLAYERS.bySrc[src].name = GetPlayerName(src)
  return GTNX_PLAYERS.bySrc[src]
end

function GTNX_PLAYERS.Remove(src)
  GTNX_PLAYERS.bySrc[src] = nil
end

AddEventHandler('playerJoining', function()
  local src = source
  GTNX_PLAYERS.Upsert(src)

  if GTNX_FLAG('audit.enabled') and exports.gtnx_audit then
    exports.gtnx_audit:Log(GTNX_AUDIT_LEVEL.INFO, GTNX_AUDIT_EVENTS.PLAYER_CONNECT, src, nil, {
      name = GetPlayerName(src),
      ids = GTNX_IDENT.GetAll(src),
    })
  end
end)

AddEventHandler('playerDropped', function(reason)
  local src = source
  local p = GTNX_PLAYERS.Get(src)

  if GTNX_FLAG('audit.enabled') and exports.gtnx_audit then
    exports.gtnx_audit:Log(GTNX_AUDIT_LEVEL.INFO, GTNX_AUDIT_EVENTS.PLAYER_DISCONNECT, src, nil, {
      reason = reason,
      characterId = p and p.characterId or nil,
    })
  end

  GTNX_PLAYERS.Remove(src)
end)
