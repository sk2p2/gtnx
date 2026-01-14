local cfg = GTNX_EMOTES.cfg

local current = {
  name = nil,
  startedAt = 0,
  props = {},
}

local lastUse = 0
local function nowMs() return GetGameTimer() end

local function dbg(msg)
  if cfg.debug then
    print(('[gtnx_emotes] %s'):format(tostring(msg)))
  end
end

local function notify(text, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Emotes', text=text, ms=2400 })
  else
    TriggerEvent('chat:addMessage', { args = { '^3Emotes', text } })
  end
end

local function hasPermRestricted()
  -- Prefer gtnx_power if exists
  if GetResourceState('gtnx_power') == 'started' and exports.gtnx_power and exports.gtnx_power.Has then
    local ok, allowed = pcall(function() return exports.gtnx_power:Has(PlayerId(), cfg.perms.restricted) end)
    if ok then return allowed == true end
  end
  return IsPlayerAceAllowed(PlayerId(), cfg.perms.restricted)
end

local function requestAnimDict(dict)
  if not dict or dict == '' then return false end
  RequestAnimDict(dict)
  local t = nowMs()
  while not HasAnimDictLoaded(dict) do
    Wait(0)
    if (nowMs() - t) > 2500 then return false end
  end
  return true
end

local function loadModel(model)
  local hash = model
  if type(model) == 'string' then hash = joaat(model) end
  if not IsModelInCdimage(hash) then return false end
  RequestModel(hash)
  local t = nowMs()
  while not HasModelLoaded(hash) do
    Wait(0)
    if (nowMs() - t) > 2500 then return false end
  end
  return hash
end

local function clearProps()
  for _, ent in ipairs(current.props) do
    if DoesEntityExist(ent) then
      DeleteEntity(ent)
    end
  end
  current.props = {}
end

local function flagsToTaskFlags(flags)
  flags = flags or {}
  local taskFlags = 0

  -- GTA task flags: common combos
  -- 1 = repeat, 16 = upper body only, 32 = enable player control (move)
  if flags.loop then taskFlags = taskFlags + 1 end
  if flags.upper then taskFlags = taskFlags + 16 end
  if flags.move then taskFlags = taskFlags + 32 end

  return taskFlags
end

local function stopEmote(silent)
  local ped = PlayerPedId()
  ClearPedTasks(ped)
  ClearPedSecondaryTask(ped)
  ClearFacialIdleAnimOverride(ped)
  ResetPedMovementClipset(ped, 0.2)
  clearProps()

  current.name = nil
  current.startedAt = 0

  if not silent then notify('Emote cancelado.', 'info') end
end

local function attachProp(ped, pdef)
  if not pdef or not pdef.model then return nil end
  local hash = loadModel(pdef.model)
  if not hash then return nil end

  local x,y,z = 0.0,0.0,0.0
  local rx,ry,rz = 0.0,0.0,0.0
  if pdef.pos then x,y,z = pdef.pos[1] or 0.0, pdef.pos[2] or 0.0, pdef.pos[3] or 0.0 end
  if pdef.rot then rx,ry,rz = pdef.rot[1] or 0.0, pdef.rot[2] or 0.0, pdef.rot[3] or 0.0 end
  local bone = tonumber(pdef.bone) or 18905

  local ent = CreateObject(hash, 0.0, 0.0, 0.0, true, true, false)
  SetEntityCollision(ent, false, false)
  SetEntityCompletelyDisableCollision(ent, true, true)
  AttachEntityToEntity(ent, ped, GetPedBoneIndex(ped, bone), x, y, z, rx, ry, rz, true, true, false, true, 1, true)
  SetModelAsNoLongerNeeded(hash)

  return ent
end

local function isValidName(name)
  if type(name) ~= 'string' then return false end
  name = name:gsub('%s+', '')
  if #name < 1 or #name > 32 then return false end
  return name:match('^[%w%-%_]+$') ~= nil
end

local function getEmotes()
  -- Prefer gtnx_data emotes
  if cfg.preferDataResource and GetResourceState('gtnx_data') == 'started' and exports.gtnx_data and exports.gtnx_data.GetEmotes then
    local ok, data = pcall(function() return exports.gtnx_data:GetEmotes() end)
    if ok and type(data) == 'table' then return data end
  end
  return cfg.emotes or {}
end

local function playEmote(name)
  if (nowMs() - lastUse) < (cfg.antiSpam.cooldownMs or 800) then
    return false, 'cooldown'
  end
  lastUse = nowMs()

  if name == 'c' or name == 'cancel' or name == 'stop' then
    stopEmote(true)
    return true
  end

  if not isValidName(name) then return false, 'bad_name' end
  local emotes = getEmotes()
  local e = emotes[name]
  if not e then return false, 'not_found' end

  if e.restricted and not hasPermRestricted() then
    return false, 'restricted'
  end

  local ped = PlayerPedId()
  if IsPedInAnyVehicle(ped, false) and not e.allowInVehicle then
    return false, 'in_vehicle'
  end
  if IsEntityDead(ped) then return false, 'dead' end

  stopEmote(true)

  current.name = name
  current.startedAt = nowMs()

  local etype = tostring(e.type or 'anim')

  if etype == 'scenario' then
    local scen = tostring(e.scenario or '')
    if scen == '' then stopEmote(true) return false, 'bad_scenario' end
    TaskStartScenarioInPlace(ped, scen, 0, true)

  elseif etype == 'anim' or etype == 'anim_prop' then
    local dict = tostring(e.dict or '')
    local anim = tostring(e.anim or '')
    if dict == '' or anim == '' then stopEmote(true) return false, 'bad_anim' end

    if not requestAnimDict(dict) then stopEmote(true) return false, 'dict_fail' end

    local taskFlags = flagsToTaskFlags(e.flags)
    local blendIn = tonumber(e.blendIn) or 2.0
    local blendOut = tonumber(e.blendOut) or 2.0
    local dur = tonumber(e.durationMs) or -1

    TaskPlayAnim(ped, dict, anim, blendIn, blendOut, dur, taskFlags, 0.0, false, false, false)
    RemoveAnimDict(dict)

    if etype == 'anim_prop' then
      local p1 = attachProp(ped, e.prop)
      if p1 then table.insert(current.props, p1) end
      local p2 = attachProp(ped, e.prop2)
      if p2 then table.insert(current.props, p2) end
    end
  else
    stopEmote(true)
    return false, 'bad_type'
  end

  return true
end

-- Commands
RegisterCommand(cfg.commands.quick or 'e', function(_, args)
  local name = tostring(args[1] or '')
  if name == '' then
    notify('Uso: /e <emote>  |  /e c (cancel)', 'info')
    return
  end
  local ok, err = playEmote(name)
  if not ok then
    if err == 'not_found' then notify('Emote no encontrado.', 'error')
    elseif err == 'restricted' then notify('No tenés permiso para ese emote.', 'error')
    elseif err == 'cooldown' then notify('Muy rápido.', 'error')
    elseif err == 'in_vehicle' then notify('No se puede en vehículo.', 'error')
    else notify('Error: '..tostring(err), 'error') end
  end
end, false)

RegisterCommand(cfg.commands.menu or 'emotes', function()
  if not cfg.ui.enable then
    notify('UI deshabilitada.', 'error')
    return
  end
  SetNuiFocus(true, true)
  SendNUIMessage({ type='emotes:open', data = {
    title = cfg.ui.title or 'Emotes',
    canRestricted = hasPermRestricted(),
    list = (function()
      local emotes = getEmotes()
      local out = {}
      local count = 0
      for k, v in pairs(emotes) do
        count = count + 1
        if count > (cfg.ui.maxList or 600) then break end
        out[#out+1] = {
          name = k,
          label = v.label or k,
          type = v.type or 'anim',
          restricted = v.restricted == true,
        }
      end
      table.sort(out, function(a,b) return a.label < b.label end)
      return out
    end)()
  }})
end, false)

-- Stop key
CreateThread(function()
  while true do
    Wait(0)
    if current.name ~= nil then
      if IsControlJustPressed(0, cfg.controls.stopKey or 177) then
        stopEmote(false)
      end
    end
  end
end)

-- NUI callbacks
RegisterNUICallback('emotes:close', function(_, cb)
  SetNuiFocus(false, false)
  cb({ ok=true })
end)

RegisterNUICallback('emotes:play', function(body, cb)
  body = body or {}
  local name = tostring(body.name or '')
  local ok, err = playEmote(name)
  cb({ ok=ok==true, err=err })
end)

RegisterNUICallback('emotes:stop', function(_, cb)
  stopEmote(true)
  cb({ ok=true })
end)

-- Expose to other scripts via event
RegisterNetEvent('gtnx:emotes:play', function(name)
  playEmote(tostring(name or ''))
end)

RegisterNetEvent('gtnx:emotes:stop', function()
  stopEmote(true)
end)
