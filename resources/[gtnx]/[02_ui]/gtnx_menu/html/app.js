const app = document.getElementById('app');
const nav = document.getElementById('nav');
const page = document.getElementById('page');
const crumb = document.getElementById('crumb');
const btnClose = document.getElementById('btnClose');

const ROUTES = [
  { id:'main', label:'Inicio', file:'pages/main.html', js:'pages/main.js', css:'pages/main.css' },
  { id:'inventory', label:'Inventario', file:'pages/inventory_shortcut.html', js:'pages/inventory_shortcut.js', css:'pages/inventory_shortcut.css' },
  { id:'documents', label:'Documentos', file:'pages/documents.html', js:'pages/documents.js', css:'pages/documents.css' },
  { id:'animations', label:'Animaciones', file:'pages/animations.html', js:'pages/animations.js', css:'pages/animations.css' },
  { id:'settings', label:'Ajustes', file:'pages/settings.html', js:'pages/settings.js', css:'pages/settings.css' },
];

let current = null;
let loadedCss = new Set();

function esc(str){
  return String(str ?? '').replace(/[&<>"']/g, s => ({
    '&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'
  }[s]));
}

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

function setOpen(open){
  if(open){
    app.classList.remove('hidden');
  }else{
    app.classList.add('hidden');
  }
}

async function loadRoute(routeId){
  const r = ROUTES.find(x => x.id === routeId) || ROUTES[0];
  current = r.id;

  // nav active
  for(const btn of nav.querySelectorAll('.navItem')){
    btn.classList.toggle('active', btn.dataset.id === current);
  }

  crumb.textContent = r.label;

  // css once
  if(!loadedCss.has(r.css)){
    const link = document.createElement('link');
    link.rel = 'stylesheet';
    link.href = r.css;
    document.head.appendChild(link);
    loadedCss.add(r.css);
  }

  // html
  const html = await fetch(r.file).then(x => x.text());
  page.innerHTML = html;

  // js (reloaded per route)
  const prev = document.getElementById('routeScript');
  if(prev) prev.remove();

  const s = document.createElement('script');
  s.id = 'routeScript';
  s.src = r.js;
  document.body.appendChild(s);
}

function buildNav(){
  nav.innerHTML = ROUTES.map(r => `
    <button class="navItem" data-id="${esc(r.id)}">${esc(r.label)}</button>
  `).join('');

  nav.addEventListener('click', (e) => {
    const btn = e.target.closest('.navItem');
    if(!btn) return;
    loadRoute(btn.dataset.id);
  });
}

btnClose.addEventListener('click', async () => {
  await nui('menu:close', {});
});

window.addEventListener('message', (event) => {
  const m = event.data || {};
  if(m.type === 'menu:setOpen'){
    setOpen(!!(m.data && m.data.open));
    if(m.data && m.data.open){
      loadRoute('main');
    }
  }
});

buildNav();
loadRoute('main');
