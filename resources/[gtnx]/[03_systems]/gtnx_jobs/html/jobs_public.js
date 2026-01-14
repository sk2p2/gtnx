const app = document.getElementById('app');
const outEl = document.getElementById('out');
const titleEl = document.getElementById('title');

const tabs = Array.from(document.querySelectorAll('.tab'));
const tabJobs = document.getElementById('tabJobs');
const tabMe = document.getElementById('tabMe');
const tabTask = document.getElementById('tabTask');

const qEl = document.getElementById('q');
const jobsEl = document.getElementById('jobs');
const meEl = document.getElementById('me');
const statsEl = document.getElementById('stats');
const taskEl = document.getElementById('task');

const btnClose = document.getElementById('close');
const btnClockIn = document.getElementById('clockIn');
const btnClockOut = document.getElementById('clockOut');
const btnQuit = document.getElementById('quit');
const btnTaskStart = document.getElementById('taskStart');

let payload = null;

function setOut(t){ outEl.textContent = t || ''; }

async function nui(endpoint, data){
  const url = `https://${GetParentResourceName()}/${endpoint}`;
  const res = await fetch(url, {
    method:'POST',
    headers:{ 'Content-Type':'application/json' },
    body: JSON.stringify(data || {})
  }).catch(()=>null);
  if(!res) return { ok:false, err:'fetch_failed' };
  return await res.json().catch(()=>({ ok:false, err:'json_failed' }));
}

function showTab(name){
  tabs.forEach(t => t.classList.toggle('active', t.dataset.tab === name));
  tabJobs.classList.toggle('hidden', name !== 'jobs');
  tabMe.classList.toggle('hidden', name !== 'me');
  tabTask.classList.toggle('hidden', name !== 'task');
}

tabs.forEach(t => t.addEventListener('click', ()=> showTab(t.dataset.tab)));

btnClose.addEventListener('click', async ()=> { await nui('jobs:close', {}); });
btnClockIn.addEventListener('click', async ()=> { const r=await nui('jobs:clockIn', {}); setOut(r.ok?'Clock-in OK':'Error: '+(r.err||'fail')); });
btnClockOut.addEventListener('click', async ()=> { const r=await nui('jobs:clockOut', {}); setOut(r.ok?('Clock-out '+(r.data?.minutes||0)+' min'):'Error: '+(r.err||'fail')); });
btnQuit.addEventListener('click', async ()=> { const r=await nui('jobs:quit', {}); setOut(r.ok?'Renunciaste':'Error: '+(r.err||'fail')); });
btnTaskStart.addEventListener('click', async ()=> { const r=await nui('jobs:taskStart', {}); setOut(r.ok?'Tarea iniciada':'Error: '+(r.err||'fail')); });

qEl.addEventListener('input', ()=>renderJobs());

function renderJobs(){
  jobsEl.innerHTML = '';
  const query = (qEl.value||'').trim().toLowerCase();
  const jobs = payload?.jobs || {};
  const keys = Object.keys(jobs);

  const filtered = keys.filter(k=>{
    const j = jobs[k];
    const s = (j.label||k).toLowerCase();
    return !query || s.includes(query) || k.toLowerCase().includes(query);
  }).sort((a,b)=>(jobs[a].label||a).localeCompare(jobs[b].label||b));

  if(filtered.length === 0){
    jobsEl.innerHTML = `<div class="row"><div class="k"><b>Sin resultados</b><div class="small">Probá otro texto</div></div></div>`;
    return;
  }

  for(const k of filtered){
    const j = jobs[k];
    const row = document.createElement('div');
    row.className = 'row';

    const isMe = payload?.me?.jobId === k;
    row.innerHTML = `<div class="k">
      <b>${j.icon || '💼'} ${j.label || k}${isMe?' (TU JOB)':''}</b>
      <div class="small">${j.desc || ''}</div>
    </div>
    <button class="btn">${isMe?'Actual':'Aplicar'}</button>`;

    row.querySelector('button').onclick = async ()=>{
      if(isMe) return;
      const r = await nui('jobs:apply', { jobId:k });
      setOut(r.ok?'Trabajo asignado':'Error: '+(r.err||'fail'));
    };

    jobsEl.appendChild(row);
  }
}

function renderMe(){
  meEl.innerHTML = '';
  const me = payload?.me || {};
  const jobs = payload?.jobs || {};
  const job = me.jobId ? jobs[me.jobId] : null;

  const row = document.createElement('div');
  row.className = 'row';
  row.innerHTML = `<div class="k">
    <b>${job ? (job.icon||'💼')+' '+job.label : 'Sin trabajo'}</b>
    <div class="small">grade: ${me.grade||0} · clocked: ${me.isClockedIn?'SI':'NO'}</div>
  </div>`;
  meEl.appendChild(row);
}

function renderStats(){
  statsEl.innerHTML = '';
  const s = payload?.stats || null;
  if(!s){
    statsEl.innerHTML = `<div class="row"><div class="k"><b>Sin stats</b><div class="small">Asignate un job</div></div></div>`;
    return;
  }
  const add = (k,v)=>{
    const row = document.createElement('div');
    row.className='row';
    row.innerHTML = `<div class="k"><b>${k}</b><div class="small">${v}</div></div>`;
    statsEl.appendChild(row);
  };
  add('XP', s.xp || 0);
  add('Tareas', s.tasks_done || 0);
  add('Minutos', s.minutes_clocked || 0);
  add('Ganado', '$' + (s.money_earned || 0));
}

function renderTask(){
  taskEl.innerHTML = '';
  const t = payload?.activeTask || null;
  if(!t){
    taskEl.innerHTML = `<div class="row"><div class="k"><b>Sin tarea</b><div class="small">Iniciá una tarea</div></div></div>`;
    return;
  }
  const step = (t.steps && t.step) ? t.steps[t.step] : null;
  const row = document.createElement('div');
  row.className='row';
  row.innerHTML = `<div class="k">
    <b>${t.label || t.taskId}</b>
    <div class="small">Paso ${t.step}/${(t.steps||[]).length} · Pago: $${t.pay||0}</div>
    <div class="small">${step ? ('Objetivo: '+(step.label||'Paso')) : ''}</div>
  </div>`;
  taskEl.appendChild(row);
}

window.addEventListener('message', (event)=>{
  const m = event.data || {};
  if(m.type === 'jobs:setOpen'){
    const open = !!(m.data && m.data.open);
    app.classList.toggle('hidden', !open);
    if(open) setOut('');
  }
  if(m.type === 'jobs:load'){
    payload = m.data || null;
    titleEl.textContent = payload?.title || 'Empleos (RP)';
    showTab('jobs');
    renderJobs();
    renderMe();
    renderStats();
    renderTask();
  }
  if(m.type === 'jobs:taskUpdate'){
    payload.activeTask = m.data || null;
    renderTask();
  }
});
