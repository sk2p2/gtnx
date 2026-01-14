const app = document.getElementById('app');
const nav = document.getElementById('nav');
const page = document.getElementById('page');
const crumb = document.getElementById('crumb');
const statusEl = document.getElementById('status');
const btnClose = document.getElementById('btnClose');

const ROUTES = [
  { id:'dashboard', label:'Dashboard', file:'pages/dashboard.html', css:'pages/dashboard.css', js:'pages/dashboard.js' },
  { id:'powers',    label:'Powers',    file:'pages/powers.html',    css:'pages/powers.css',    js:'pages/powers.js' },
  { id:'staff',     label:'Staff',     file:'pages/staff.html',     css:'pages/staff.css',     js:'pages/staff.js' },
  { id:'economy',   label:'Economy',   file:'pages/economy.html',   css:'pages/economy.css',   js:'pages/economy.js' },
  { id:'server',    label:'Server',    file:'pages/server.html',    css:'pages/server.css',    js:'pages/server.js' },
  { id:'audits',    label:'Audits',    file:'pages/audits.html',    css:'pages/audits.css',    js:'pages/audits.js' },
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

async function call(action, payload){
  await nui('owner:call', { action, payload });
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
  await nui('owner:close', {});
});

window.addEventListener('message', (event) => {
  const m = event.data || {};
  if(m.type === 'owner:setOpen'){
    const open = !!(m.data && m.data.open);
    app.classList.toggle('hidden', !open);
    if(open) loadRoute('dashboard');
  }
  if(m.type === 'owner:reply'){
    // Reenviamos reply al page script (para que lo procese)
    window.dispatchEvent(new CustomEvent('gtnxOwnerReply', { detail: m.data }));
  }
});

buildNav();
loadRoute('dashboard'); // preload
