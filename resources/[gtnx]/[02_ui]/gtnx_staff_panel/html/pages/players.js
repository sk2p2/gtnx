const btnReload = document.getElementById('btnReload');
const out = document.getElementById('out');
const out2 = document.getElementById('out2');
const list = document.getElementById('list');
const q = document.getElementById('q');

const sel = document.getElementById('sel');

const warnMsg = document.getElementById('warnMsg');
const kickReason = document.getElementById('kickReason');
const freezeState = document.getElementById('freezeState');

const btnWarn = document.getElementById('btnWarn');
const btnKick = document.getElementById('btnKick');
const btnFreeze = document.getElementById('btnFreeze');
const btnGoto = document.getElementById('btnGoto');
const btnBring = document.getElementById('btnBring');
const btnSpectate = document.getElementById('btnSpectate');

let all = [];
let selected = null;

async function nui(endpoint, payload){
  const url = `https://${GetParentResourceName()}/${endpoint}`;
  const res = await fetch(url, { method:'POST', headers:{'Content-Type':'application/json'}, body: JSON.stringify(payload||{}) }).catch(()=>null);
  if(!res) return { ok:false };
  return await res.json().catch(()=>({ ok:false }));
}

function setSelected(p){
  selected = p ? Number(p.src) : null;
  sel.textContent = p ? `#${p.src} ${p.name}` : '—';

  for(const node of list.querySelectorAll('.p')){
    node.classList.toggle('active', Number(node.dataset.id) === selected);
  }
}

function render(items){
  list.innerHTML = '';
  for(const p of items){
    const el = document.createElement('div');
    el.className = 'p';
    el.dataset.id = p.src;
    el.innerHTML = `
      <div class="left">
        <div class="name">#${p.src} ${p.name}</div>
        <div class="meta2">role: <b>${p.role}</b></div>
      </div>
      <div class="right">${(p.identifiers||[]).slice(0,2).join(' • ')}</div>
    `;
    el.addEventListener('click', () => setSelected(p));
    list.appendChild(el);
  }
  // mantener selection si sigue
  if(selected){
    const found = items.find(x => Number(x.src) === Number(selected));
    if(found) setSelected(found);
    else setSelected(null);
  }
}

function filter(){
  const s = (q.value||'').toLowerCase().trim();
  if(!s) return render(all);
  render(all.filter(p =>
    String(p.src).includes(s) ||
    String(p.name||'').toLowerCase().includes(s)
  ));
}

async function load(){
  out.textContent = 'Cargando…';
  const r = await nui('staff:req', { action:'listOnline', payload:{} });
  if(!r.ok){
    out.textContent = `Error: ${r.err || 'failed'}`;
    all = [];
    render(all);
    return;
  }
  all = (r.data && r.data.players) ? r.data.players : [];
  out.textContent = `Online: ${all.length}`;
  filter();
}

async function act(action, payload){
  out2.textContent = 'Ejecutando…';
  const r = await nui('staff:req', { action, payload });
  out2.textContent = r.ok ? `${action} OK` : `${action} ERROR: ${r.err || 'failed'}`;
}

btnReload?.addEventListener('click', load);
q?.addEventListener('input', filter);

btnWarn?.addEventListener('click', async () => {
  if(!selected) return;
  await act('warn', { target: selected, message: (warnMsg.value||'Advertencia') });
});

btnKick?.addEventListener('click', async () => {
  if(!selected) return;
  const ok = confirm('¿Seguro que querés kickear este jugador?');
  if(!ok) return;
  await act('kick', { target: selected, reason: (kickReason.value||'Kick') });
  await load();
});

btnFreeze?.addEventListener('click', async () => {
  if(!selected) return;
  await act('freeze', { target: selected, state: freezeState.value === 'on' });
});

btnGoto?.addEventListener('click', async () => {
  if(!selected) return;
  await act('goto', { target: selected });
});

btnBring?.addEventListener('click', async () => {
  if(!selected) return;
  await act('bring', { target: selected });
});

btnSpectate?.addEventListener('click', async () => {
  if(!selected) return;
  await act('spectate', { target: selected });
});

load();
