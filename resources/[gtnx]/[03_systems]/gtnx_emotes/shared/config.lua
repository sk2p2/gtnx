GTNX_EMOTES = GTNX_EMOTES or {}

GTNX_EMOTES.cfg = {
  debug = (GetConvar('gtnx:emotesDebug', '0') == '1'),

  commands = {
    quick = 'e',
    menu  = 'emotes',
  },

  controls = {
    -- stop emote key (BACKSPACE)
    stopKey = 177,
  },

  antiSpam = {
    cooldownMs = 800,
  },

  -- Permissions (if gtnx_power exists, we try that first; else ACE)
  perms = {
    restricted = 'gtnx.emotes.restricted', -- allows restricted emotes
  },

  ui = {
    enable = true,
    title = 'Emotes',
    maxList = 600,
  },

  -- If gtnx_data has emotes: exports.gtnx_data:GetEmotes()
  preferDataResource = true,

  -- Fallback emotes list (sample; vos lo expandís después)
  emotes = {
    -- Simple anims
    wave = {
      label = 'Saludar',
      type = 'anim',
      dict = 'friends@frj@ig_1',
      anim = 'wave_a',
      flags = { loop=false, upper=true, move=false },
    },

    handsup = {
      label = 'Manos arriba',
      type = 'anim',
      dict = 'random@mugging3',
      anim = 'handsup_standing_base',
      flags = { loop=true, upper=true, move=false },
    },

    sit = {
      label = 'Sentarse (escenario)',
      type = 'scenario',
      scenario = 'WORLD_HUMAN_PICNIC',
      flags = { loop=true },
    },

    clipboard = {
      label = 'Portapapeles',
      type = 'anim_prop',
      dict = 'missheistdockssetup1clipboard@base',
      anim = 'base',
      flags = { loop=true, upper=true, move=false },
      prop = {
        model = 'prop_cs_clipboard',
        bone  = 18905, -- hand
        pos   = { 0.10, 0.02, 0.08 },
        rot   = { -80.0, 0.0, 0.0 },
      }
    },

    notepad = {
      label = 'Anotar',
      type = 'anim_prop',
      dict = 'missheistdockssetup1clipboard@base',
      anim = 'base',
      flags = { loop=true, upper=true, move=false },
      prop = {
        model = 'prop_notepad_01',
        bone  = 18905,
        pos   = { 0.10, 0.02, 0.08 },
        rot   = { -80.0, 0.0, 0.0 },
      },
      prop2 = {
        model = 'prop_pencil_01',
        bone  = 58866, -- fingers
        pos   = { 0.04, 0.00, 0.00 },
        rot   = { 0.0, 0.0, 0.0 },
      }
    },

    -- Example restricted emote
    salute = {
      label = 'Saludo militar (restringido)',
      type = 'anim',
      dict = 'anim@mp_player_intuppersalute',
      anim = 'idle_a',
      flags = { loop=false, upper=true, move=false },
      restricted = true
    },
  }
}
