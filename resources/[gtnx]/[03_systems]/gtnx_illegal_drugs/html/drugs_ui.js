const app = document.getElementById('app');
const outEl = document.getElementById('out');
const titleEl = document.getElementById('title');

const tabs = Array.from(document.querySelectorAll('.tab'));
const tabMain = document.getElementById('tabMain');
const tabDealers = document.getElementById('tabDealers');
const tabRoutes = document.getElementById('tabRoutes');
const tabEffects = document.getElementById('tabEffects');

const qEl = document.getElementById('q');
const drugsEl = document.getElementById('drugs');
const actionsEl = document.getElementById('actions');
const dealersEl = document.getElementById('dealers');
const routesEl = document.getElementById('routes');
const effectsEl = document.getElementById('effects');

const btnClose = document.getElementById('close');
const btnRouteAdvance = document.getElementById('routeAdvance');

let payload = null;
let selectedDrugKey = null;
let effectsState = [];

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
  tabMain.classList.toggle('hidden', name !== 'main');
  tabDealers.classList.toggle('hidden', name !== 'dealers');
  tabRoutes.classList.toggle('hidden', name !== 'routes');
  tabEffects.classList.toggle('hidden', name !== 'effects');
}

tabs.forEach(t => t.addEventListener('click', ()=> showTab(t.dataset.tab)));

btnClose.addEventListener('click', async () => {
  await nui('drugs:close', {});
});

btnRouteAdvance.addEventListener('click', async () => {
  const r = await nui('drugs:routeAdvance', {});
  if(r.ok) setOut(r.data?.finished ? 'Ruta finalizada.' : 'Ruta: paso avanzado.')
  else setOut('Error: ' + (r.err||'fail'));
});

qEl.addEventListener('input', () => renderDrugs());

function renderDrugs(){
  drugsEl.innerHTML = '';
  const query = (qEl.value || '').trim().toLowerCase();
  const drugs = payload?.drugs || {};
  const keys = Object.keys(drugs);

  const filtered = keys.filter(k => {
    const d = drugs[k];
    const s = (d.label || k).toLowerCase();
    return !query || s.includes(query) || k.toLowerCase().includes(query);
  }).sort((a,b)=> (drugs[a].label||a).localeCompare(drugs[b].label||b));

  if(filtered.length === 0){
    drugsEl.innerHTML = `<div class="row"><div class="k"><b>Sin resultados</b><div class="small">Probá otro texto</div></div></div>`;
    return;
  }

  for(const k of filtered){
    const d = drugs[k];
    const row = document.createElement('div');
    row.className = 'row';
    row.innerHTML = `<div class="k"><b>${d.label || k}</b>
      <div class="small">raw: ${d.rawItem} · proc: ${d.processedItem} · pack: ${d.packagedItem}</div></div>
      <div class="small">▶</div>`;
    row.onclick = () => {
      selectedDrugKey = k;
      renderActions();
      setOut('');
    };
    drugsEl.appendChild(row);
  }
}

function renderActions(){
  actionsEl.innerHTML = '';
  if(!selectedDrugKey){
    actionsEl.innerHTML = `<div class="row"><div class="k"><b>Elegí un producto</b><div class="small">Para ver acciones</div></div></div>`;
    return;
  }
  const d = payload.drugs[selectedDrugKey];

  const mkBtn = (label, onClick) => {
    const row = document.createElement('div');
    row.className = 'row';
    row.innerHTML = `<div class="k"><b>${label}</b><div class="small">${selectedDrugKey}</div></div><div class="small">▶</div>`;
    row.onclick = onClick;
    return row;
  };

  actionsEl.appendChild(mkBtn('Usar (consumir)', async ()=>{
    const r = await nui('drugs:use', { drugKey: selectedDrugKey });
    setOut(r.ok ? 'Uso enviado.' : 'Error: ' + (r.err||'fail'));
  }));

  actionsEl.appendChild(mkBtn('Procesar (recipe)', async ()=>{
    const r = await nui('drugs:craft', { drugKey: selectedDrugKey, kind:'process' });
    setOut(r.ok ? `Craft iniciado (~${r.data.seconds}s)` : 'Error: ' + (r.err||'fail'));
  }));

  actionsEl.appendChild(mkBtn('Empaquetar (recipe)', async ()=>{
    const r = await nui('drugs:craft', { drugKey: selectedDrugKey, kind:'package' });
    setOut(r.ok ? `Craft iniciado (~${r.data.seconds}s)` : 'Error: ' + (r.err||'fail'));
  }));

  const eff = (((d.use||{}).effects)||[]).map(e=>`${e.label} (${e.durationSec}s)`).join(' · ');
  const info = document.createElement('div');
  info.className = 'row';
  info.innerHTML = `<div class="k"><b>Efectos</b><div class="small">${eff || '—'}</div></div>`;
  actionsEl.appendChild(info);
}

function renderDealers(){
  dealersEl.innerHTML = '';
  const dealers = payload?.dealers?.npcs || [];
  if(dealers.length === 0){
    dealersEl.innerHTML = `<div class="row"><div class="k"><b>Sin dealers</b><div class="small">Deshabilitado</div></div></div>`;
    return;
  }

  for(const d of dealers){
    const row = document.createElement('div');
    row.className = 'row';
    row.innerHTML = `<div class="k"><b>${d.label || d.id}</b><div class="small">${d.id} · items: ${(d.stock||[]).length}</div></div><div class="small">▶</div>`;
    row.onclick = async () => {
      if(!d.stock || d.stock.length === 0) return;
      const s = d.stock[0];
      const r = await nui('drugs:dealerBuy', { dealerId: d.id, item: s.item, qty: 1 });
      setOut(r.ok ? 'Compra dealer enviada.' : 'Error: ' + (r.err||'fail'));
    };
    dealersEl.appendChild(row);
  }
}

function renderRoutes(){
  routesEl.innerHTML = '';
  const routes = payload?.routes?.jobs || [];
  if(routes.length === 0){
    routesEl.innerHTML = `<div class="row"><div class="k"><b>Sin rutas</b><div class="small">Deshabilitado</div></div></div>`;
    return;
  }

  for(const r of routes){
    const row = document.createElement('div');
    row.className = 'row';
    row.innerHTML = `<div class="k"><b>${r.label || r.id}</b><div class="small">${r.id} · steps: ${(r.steps||[]).length}</div></div><div class="small">▶</div>`;
    row.onclick = async () => {
      const rr = await nui('drugs:routeStart', { routeId: r.id });
      setOut(rr.ok ? 'Ruta iniciada.' : 'Error: ' + (rr.err||'fail'));
    };
    routesEl.appendChild(row);
  }
}

function renderEffects(){
  effectsEl.innerHTML = '';
  if(!effectsState || effectsState.length === 0){
    effectsEl.innerHTML = `<div class="row"><div class="k"><b>Sin efectos</b><div class="small">—</div></div></div>`;
    return;
  }
  const now = Date.now();
  for(const e of effectsState){
    const row = document.createElement('div');
    row.className = 'row';
    row.innerHTML = `<div class="k"><b>${e.label}</b><div class="small">id: ${e.id}</div></div><div class="small">…</div>`;
    effectsEl.appendChild(row);
  }
}

window.addEventListener('message', (event) => {
  const m = event.data || {};
  if(m.type === 'drugs:setOpen'){
    const open = !!(m.data && m.data.open);
    app.classList.toggle('hidden', !open);
    if(open) setOut('');
  }
  if(m.type === 'drugs:load'){
    payload = m.data || null;
    titleEl.textContent = payload?.title || 'Contrabando (RP)';
    selectedDrugKey = null;
    qEl.value = '';
    showTab('main');
    renderDrugs();
    renderActions();
    renderDealers();
    renderRoutes();
    renderEffects();
    setOut('');
  }
  if(m.type === 'drugs:effectsState'){
    effectsState = m.data?.active || [];
    renderEffects();
  }
});
