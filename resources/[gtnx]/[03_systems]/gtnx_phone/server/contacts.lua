GTNX_PHONE_SRV = GTNX_PHONE_SRV or {}
local DB = GTNX_PHONE_SRV.DB
local Auth = GTNX_PHONE_SRV.Auth

GTNX_PHONE_SRV.Contacts = GTNX_PHONE_SRV.Contacts or {}
local C = GTNX_PHONE_SRV.Contacts

local function cleanStr(s, max)
  s = tostring(s or ''):gsub('[\r\n\t]', ' ')
  s = s:gsub('%s+', ' '):sub(1, max or 64)
  return s
end

function C.List(owner)
  return DB.Query('SELECT id, name, number, note, is_favorite, created_at FROM gtnx_phone_contacts WHERE owner_id=? ORDER BY is_favorite DESC, name ASC',
    { owner })
end

function C.Add(owner, name, number, note, fav)
  name = cleanStr(name, 40)
  number = cleanStr(number, 20)
  note = cleanStr(note, 80)
  fav = (fav == true) and 1 or 0

  if name == '' or number == '' then return false, 'bad_params' end

  DB.Execute('INSERT INTO gtnx_phone_contacts (owner_id, name, number, note, is_favorite, created_at) VALUES (?, ?, ?, ?, ?, UNIX_TIMESTAMP())',
    { owner, name, number, note, fav })
  return true
end

function C.Update(owner, id, fields)
  id = tonumber(id)
  if not id then return false, 'bad_id' end
  fields = fields or {}

  local name = fields.name ~= nil and cleanStr(fields.name, 40) or nil
  local number = fields.number ~= nil and cleanStr(fields.number, 20) or nil
  local note = fields.note ~= nil and cleanStr(fields.note, 80) or nil
  local fav = fields.is_favorite ~= nil and ((fields.is_favorite == true) and 1 or 0) or nil

  DB.Execute([[
    UPDATE gtnx_phone_contacts
    SET name=COALESCE(?, name),
        number=COALESCE(?, number),
        note=COALESCE(?, note),
        is_favorite=COALESCE(?, is_favorite)
    WHERE owner_id=? AND id=?
  ]], { name, number, note, fav, owner, id })

  return true
end

function C.Delete(owner, id)
  id = tonumber(id)
  if not id then return false, 'bad_id' end
  DB.Execute('DELETE FROM gtnx_phone_contacts WHERE owner_id=? AND id=?', { owner, id })
  return true
end

-- Net API
RegisterNetEvent('gtnx:phone:contacts:list', function(reqId)
  local src = source
  local o, num, settings, err = Auth.Require(src)
  if err then TriggerClientEvent('gtnx:phone:resp', src, reqId, false, nil, err); return end
  local rows = C.List(o)
  TriggerClientEvent('gtnx:phone:resp', src, reqId, true, rows, nil)
end)

RegisterNetEvent('gtnx:phone:contacts:add', function(body, reqId)
  local src = source
  local o, _, _, err = Auth.Require(src)
  if err then TriggerClientEvent('gtnx:phone:resp', src, reqId, false, nil, err); return end
  body = body or {}
  local ok, e = C.Add(o, body.name, body.number, body.note, body.is_favorite)
  TriggerClientEvent('gtnx:phone:resp', src, reqId, ok==true, ok and true or nil, ok and nil or e)
end)

RegisterNetEvent('gtnx:phone:contacts:update', function(body, reqId)
  local src = source
  local o, _, _, err = Auth.Require(src)
  if err then TriggerClientEvent('gtnx:phone:resp', src, reqId, false, nil, err); return end
  body = body or {}
  local ok, e = C.Update(o, body.id, body.fields or {})
  TriggerClientEvent('gtnx:phone:resp', src, reqId, ok==true, ok and true or nil, ok and nil or e)
end)

RegisterNetEvent('gtnx:phone:contacts:delete', function(body, reqId)
  local src = source
  local o, _, _, err = Auth.Require(src)
  if err then TriggerClientEvent('gtnx:phone:resp', src, reqId, false, nil, err); return end
  body = body or {}
  local ok, e = C.Delete(o, body.id)
  TriggerClientEvent('gtnx:phone:resp', src, reqId, ok==true, ok and true or nil, ok and nil or e)
end)
