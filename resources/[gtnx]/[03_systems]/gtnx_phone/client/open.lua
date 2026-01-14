GTNX_PHONE_SRV = GTNX_PHONE_SRV or {}
local Auth = GTNX_PHONE_SRV.Auth
local DB = GTNX_PHONE_SRV.DB

exports('GetNumber', function(src)
  local _, num = Auth.EnsureUser(src)
  return num
end)

exports('GetOwnerByNumber', function(number)
  local owner = DB.Scalar('SELECT owner_id FROM gtnx_phone_users WHERE phone_number=? LIMIT 1', { tostring(number or '') })
  return owner and tostring(owner) or nil
end)

exports('SendSMS', function(fromSrc, toNumber, body)
  local fromOwner, fromNumber = Auth.EnsureUser(fromSrc)
  return GTNX_PHONE_SRV.SMS.Send(fromOwner, fromNumber, tostring(toNumber or ''), tostring(body or ''))
end)

exports('PostTwatter', function(src, body)
  local o, num = Auth.EnsureUser(src)
  return GTNX_PHONE_SRV.Twitter.Post(o, num, body)
end)

CreateThread(function()
  while true do
    Wait(0)
    if IsControlJustPressed(0, 322) then -- ESC
      -- si el telefono está abierto
      -- (si querés, guardá un flag open en este script)
      SendNUIMessage({ type='phone:setOpen', data={ open=false } })
      SetNuiFocus(false, false)
    end
  end
end)
