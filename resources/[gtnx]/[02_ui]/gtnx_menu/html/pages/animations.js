const list = document.getElementById('list');
const out = document.getElementById('out');
const q = document.getElementById('q');
const btnReload = document.getElementById('btnReload');

let all = [];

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

function render(items){
  list.innerHTML = '';
  if(!items || items.length === 0){
    list.innerHTML = '<div class="meta">No hay emotes.</div>';
    return;
  }
  for(const e of items){
    const el = document.createElement('div');
    el.className = 'item';
    el.innerHTML = `
      <div class="name">${e.label || e.id}</div>
      <button class="btn" data-id="${e.id}">Reproducir</button>
    `;
    list.appendChild(el);
  }
}

function filter(){
  const s = (q.value || '').toLowerCase().trim();
  if(!s) return render(all);
  render(all.filter(e => (e.label||'').toLowerCase().includes(s) || (e.id||'').toLowerCase().includes(s)));
}

async function load(){
  const r = await nui('menu:getEmotes', {});
  if(!r.ok){
    out.textContent = 'No se pudieron cargar emotes.';
    all = [];
    render(all);
    return;
  }
  all = (r.data && r.data.items) ? r.data.items : (r.data || {}).items || [];
  out.textContent = '';
  filter();
}

list?.addEventListener('click', async (ev) => {
  const btn = ev.target.closest('button[data-id]');
  if(!btn) return;
  await nui('menu:playEmote', { id: btn.dataset.id });
});

q?.addEventListener('input', filter);
btnReload?.addEventListener('click', load);

load();
