GTNX_IDENT = {}

function GTNX_IDENT.GetAll(src)
  local out = { license=nil, discord=nil, fivem=nil, steam=nil, ip=nil }
  if not src then return out end

  for _, v in ipairs(GetPlayerIdentifiers(src)) do
    if v:sub(1,7) == 'license' then out.license = v end
    if v:sub(1,8) == 'discord:' then out.discord = v end
    if v:sub(1,6) == 'fivem:' then out.fivem = v end
    if v:sub(1,6) == 'steam:' then out.steam = v end
  end

  out.ip = GetPlayerEndpoint(src)
  return out
end

function GTNX_IDENT.Primary(src)
  local ids = GTNX_IDENT.GetAll(src)
  return ids.license or ids.fivem or ids.discord or ids.steam
end
