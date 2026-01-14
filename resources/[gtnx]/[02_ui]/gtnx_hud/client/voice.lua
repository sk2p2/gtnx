local lastVoice = {
  talking = false,
  radio = false,
  range = 'normal',
  rangeIdx = 2, -- 1 whisper/low, 2 normal, 3 shout
}

local function push()
  TriggerEvent('gtnx:hud:voice', lastVoice)
end

local function mapRangeToLabel(r)
  if type(r) == 'number' then
    if r <= 1 then return 'low', 1 end
    if r == 2 then return 'normal', 2 end
    return 'shout', 3
  end
  if type(r) == 'string' then
    local s = r:lower()
    if s:find('whisper') or s:find('low') then return 'low', 1 end
    if s:find('shout') or s:find('yell') then return 'shout', 3 end
    return 'normal', 2
  end
  return 'normal', 2
end

-- pma-voice suele usar LocalPlayer.state
CreateThread(function()
  while true do
    Wait(200)

    local st = LocalPlayer and LocalPlayer.state or nil
    if st then
      local talking = (st.isTalking == true) or (st['isTalking'] == true) or false
      local radio = (st.radioActive == true) or (st['radioActive'] == true) or false

      local rangeRaw = st['voice:range'] or st['proximity'] or st['voiceRange'] or nil
      local rangeLbl, rangeIdx = mapRangeToLabel(rangeRaw)

      local changed = false
      if lastVoice.talking ~= talking then lastVoice.talking = talking changed = true end
      if lastVoice.radio ~= radio then lastVoice.radio = radio changed = true end
      if lastVoice.range ~= rangeLbl then lastVoice.range = rangeLbl changed = true end
      if lastVoice.rangeIdx ~= rangeIdx then lastVoice.rangeIdx = rangeIdx changed = true end

      if changed then push() end
    end
  end
end)

-- Fallback: si no hay state, detectamos por NetworkIsPlayerTalking
CreateThread(function()
  while true do
    Wait(250)
    if not (LocalPlayer and LocalPlayer.state) then
      local t = NetworkIsPlayerTalking(PlayerId()) == 1
      if lastVoice.talking ~= t then
        lastVoice.talking = t
        push()
      end
    end
  end
end)

-- Hooks comunes (no rompen si no existen)
RegisterNetEvent('pma-voice:radioActive', function(active)
  active = active == true
  if lastVoice.radio ~= active then
    lastVoice.radio = active
    push()
  end
end)

RegisterNetEvent('pma-voice:setTalkingMode', function(mode)
  local lbl, idx = mapRangeToLabel(mode)
  if lastVoice.range ~= lbl or lastVoice.rangeIdx ~= idx then
    lastVoice.range = lbl
    lastVoice.rangeIdx = idx
    push()
  end
end)
