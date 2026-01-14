const app = document.getElementById('app');
const nav = document.getElementById('nav');
const page = document.getElementById('page');
const crumb = document.getElementById('crumb');
const statusEl = document.getElementById('status');
const btnClose = document.getElementById('btnClose');

const ROUTES = [
  { id:'dashboard',   label:'Dashboard',   file:'pages/dashboard.html',   css:'pages/dashboard.css',   js:'pages/dashboard.js' },
  { id:'reports',     label:'Reports',     file:'pages/reports.html',     css:'pages/reports.css',     js:'pages/reports.js' },
  { id:'punishments', label:'Punishments', file:'pages/punishments.html', css:'pages/punishments.css', js:'pages/punishments.js' },
  { id:'players',     label:'Players',     file:'pages/players.html',     css:'pages/players.css',     js:'pages/players.js' },
  { id:'properties',  label:'Properties',  file:'pages/properties.html',  css:'pages/properties.css',  js:'pages/properties.js' },
  { id:'vehicles',    label:'Vehicles',    file:'pages/vehicles.html',    css:'pages/vehicles.css',    js:'pages/vehicles.js' },
  { id:'economy',     label:'Economy',     file:'pages/economy.html',     css:'pages/economy.css',     js:'pages/economy.js' },
  { id:'taxes',       label:'Taxes',       file:'pages/taxes.html',       css:'pages/taxes.css',       js:'pages/taxes.js' },
  { id:'audit',       label:'Audit',       file:'pages/audit.html',       css:'pages/audit.css',       js:'pages/audit.js' },
];

let current = null;
let cssLoaded = new Set();

function setStatus(t){ statusEl.textContent = t || 'Listo'; }

async function nui(endpoint, payload){
  const url = `https://${GetParentResourceName()}/${endpoint}`;
  const res = await fetch(url, {
    method:'POST',
    headers:{ 'Content-Type':'application/json' },
    body: JSON.stringify(payload || {})
  }).catch(()=>null);
  if(!res) return { ok:false };
  return await res.json().catch(()=>({ ok:false }));
}

function buildNav(){
  nav.innerHTML = ROUTES.map(r => `<button class="navBtn" data-id="${r.id}">${r.label}</button>`).join('');
  nav.addEventListener('click', (e) => {
    const b = e.target.closest('.navBtn');
    if(!b) return;
    loadRoute(b.dataset.id);
  });
}

async function loadRoute(id){
  const r = ROUTES.find(x=>x.id===id) || ROUTES[0];
  current = r.id;

  for(const b of nav.querySelectorAll('.navBtn')){
    b.classList.toggle('active', b.dataset.id === current);
  }

  crumb.textContent = r.label;
  setStatus('Cargando…');

  if(!cssLoaded.has(r.css)){
    const link = document.createElement('link');
    link.rel = 'stylesheet';
    link.href = r.css;
    document.head.appendChild(link);
    cssLoaded.add(r.css);
  }

  const html = await fetch(r.file).then(x=>x.text());
  page.innerHTML = html;

  const prev = document.getElementById('routeScript');
  if(prev) prev.remove();

  const s = document.createElement('script');
  s.id = 'routeScript';
  s.src = r.js;
  document.body.appendChild(s);

  setStatus('Listo');
}

btnClose.addEventListener('click', async () => {
  await nui('staff:close', {});
});

window.addEventListener('message', (event) => {
  const m = event.data || {};
  if(m.type === 'staff:setOpen'){
    const open = !!(m.data && m.data.open);
    app.classList.toggle('hidden', !open);
    if(open) loadRoute('dashboard');
  }
});

buildNav();
loadRoute('dashboard');
