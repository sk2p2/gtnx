GTNX_JOBS = GTNX_JOBS or {}

GTNX_JOBS.cfg = {
  debug = (GetConvar('gtnx:jobsDebug', '0') == '1'),

  commands = {
    jobs = 'jobs',
  },

  ui = {
    enable = true,
    title = 'Empleos (RP)',
  },

  rateLimit = {
    windowSec = 10,
    maxReq = 22,
  },

  -- si existe gtnx_data:GetJobs() usamos eso
  preferDataResource = true,

  payroll = {
    enabled = true,
    baseIntervalMin = 25, -- sueldos por clock-in, cada X minutos
  },

  xp = {
    enabled = true,
    perTask = 10,
    perClockMinute = 1,
  },

  tasks = {
    enabled = true,
    maxActive = 1,
    cooldownSec = 60,
    maxDistanceToValidate = 8.0,
    stepTimeoutSec = 900, -- 15 min
  },

  -- markers/targets simples (sin depender de target systems)
  client = {
    drawDistance = 25.0,
    interactDistance = 2.0,
  },

  -- fallback jobs (si no hay gtnx_data)
  fallbackJobs = {
    {
      id='delivery',
      label='Delivery (RP)',
      desc='Entregas en ciudad. Fácil de empezar, pago moderado.',
      icon='📦',
      gradeMax=3,
      clockPoints = {
        { id='del_clock_01', label='Central Delivery', coords=vec3(83.1, -1552.2, 29.6), radius=2.0 },
      },
      tasks = {
        {
          id='delivery_drop',
          label='Entrega',
          type='delivery',
          basePay=2200,
          payPerKm=140,
          points = {
            vec3(-46.2, -1757.1, 29.4),
            vec3(255.2, -1012.3, 29.3),
            vec3(1159.6, -326.6, 69.2),
            vec3(-1487.8, -377.9, 40.2),
          }
        }
      }
    },
    {
      id='garbage',
      label='Recolector (RP)',
      desc='Trabajo de recolección. Varias paradas, pago por recorrido.',
      icon='🗑️',
      gradeMax=3,
      clockPoints = {
        { id='gar_clock_01', label='Depósito Recolección', coords=vec3(-321.2, -1545.6, 31.0), radius=2.0 },
      },
      tasks = {
        {
          id='garbage_run',
          label='Recorrido',
          type='collection',
          basePay=2800,
          payPerStop=550,
          stops = {
            vec3(-363.2, -1862.0, 20.5),
            vec3(-1157.2, -1569.2, 4.4),
            vec3(412.1, -2064.6, 21.1),
          }
        }
      }
    },
    {
      id='mechanic',
      label='Mecánico (RP)',
      desc='Servicios de reparación básicos. Pago por tarea.',
      icon='🔧',
      gradeMax=4,
      clockPoints = {
        { id='mec_clock_01', label='Taller', coords=vec3(-347.0, -133.4, 39.0), radius=2.0 },
      },
      tasks = {
        {
          id='mec_service',
          label='Servicio',
          type='service',
          basePay=3500,
          points = {
            vec3(-211.9, -1324.0, 30.9),
            vec3(723.7, -1088.8, 22.2),
            vec3(1179.5, 2640.4, 37.8),
          }
        }
      }
    }
  }
}
