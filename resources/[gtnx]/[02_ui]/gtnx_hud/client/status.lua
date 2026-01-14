GTNX_HUD_STATE = GTNX_HUD_STATE or {
  needs = { hunger = 100, thirst = 100, stress = 0 },
  money = { cash = nil, bank = nil }, -- opcional
}

local function clamp01(x)
  if x < 0 then return 0 end
  if x > 1 then return 1 end
  return x
end

local function pct(x)
  x = tonumber(x) or 0
  if x < 0 then x = 0 end
  if x > 100 then x = 100 end
  return math.floor(x + 0.5)
end

-- API para que otros resources seteen needs sin depender de ESX
RegisterNetEvent('gtnx:needs:update', function(needs)
  if type(needs) ~= 'table' then return end
  if type(needs.hunger) == 'number' then GTNX_HUD_STATE.needs.hunger = needs.hunger end
  if type(needs.thirst) == 'number' then GTNX_HUD_STATE.needs.thirst = needs.thirst end
  if type(needs.stress) == 'number' then GTNX_HUD_STATE.needs.stress = needs.stress end
end)

-- Compat ESX Status (si existe). No rompe si no existe.
RegisterNetEvent('esx_status:onTick', function(data)
  if type(data) ~= 'table' then return end
  local hunger, thirst, stress

  for _, v in pairs(data) do
    if v.name == 'hunger' then hunger = (v.percent ~= nil) and v.percent or hunger end
    if v.name == 'thirst' then thirst = (v.percent ~= nil) and v.percent or thirst end
    if v.name == 'stress' then stress = (v.percent ~= nil) and v.percent or stress end
  end

  if hunger ~= nil then GTNX_HUD_STATE.needs.hunger = hunger end
  if thirst ~= nil then GTNX_HUD_STATE.needs.thirst = thirst end
  if stress ~= nil then GTNX_HUD_STATE.needs.stress = stress end
end)

-- Money (opcional): para que gtnx_accounts o ESX te lo empuje
RegisterNetEvent('gtnx:money:update', function(m)
  if type(m) ~= 'table' then return end
  if m.cash ~= nil then GTNX_HUD_STATE.money.cash = tonumber(m.cash) end
  if m.bank ~= nil then GTNX_HUD_STATE.money.bank = tonumber(m.bank) end
end)

local last = {}

local function buildPayload()
  local ped = PlayerPedId()
  local health = 0
  local armor = 0
  local stamina = 0

  if ped and ped ~= 0 then
    health = GetEntityHealth(ped)
    -- GTA base: 100-200 (depende). Normalizamos a 0..100 con 200 max.
    local hp = clamp01((health - 100) / 100.0)
    health = math.floor(hp * 100 + 0.5)

    armor = math.floor(clamp01(GetPedArmour(ped) / 100.0) * 100 + 0.5)

    local st = 1.0 - (GetPlayerSprintStaminaRemaining(PlayerId()) / 100.0)
    stamina = math.floor(clamp01(st) * 100 + 0.5)
  end

  local n = GTNX_HUD_STATE.needs

  return {
    health = health,
    armor = armor,
    stamina = stamina,

    hunger = pct(n.hunger),
    thirst = pct(n.thirst),
    stress = pct(n.stress),

    cash = GTNX_HUD_STATE.money.cash,
    bank = GTNX_HUD_STATE.money.bank,

    -- voice se completa en voice.lua
    voice = last.voice or { talking=false, radio=false, range='normal', rangeIdx=2 },
  }
end

CreateThread(function()
  while true do
    Wait(350)

    local p = buildPayload()

    -- voice lo actualiza voice.lua en `last.voice`
    if last.voice then p.voice = last.voice end

    -- Actualiza solo si cambia
    if json.encode(p) ~= json.encode(last.payload or {}) then
      last.payload = p
      GTNX_HUD.Push(p)
    end
  end
end)

-- puente para voice.lua
RegisterNetEvent('gtnx:hud:voice', function(v)
  last.voice = v
end)
