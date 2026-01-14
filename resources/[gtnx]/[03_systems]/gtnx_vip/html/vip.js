const app = document.getElementById('app');
const statusEl = document.getElementById('status');
const perksEl = document.getElementById('perks');
const tiersEl = document.getElementById('tiers');

document.getElementById('close').addEventListener('click', () => {
  fetch(`https://${GetParentResourceName()}/vip:close`, { method:'POST', body:'{}' });
});

function fmtTime(ts){
  if(!ts) return '—';
  const d = new Date(ts * 1000);
  return d.toLocaleString();
}

function render(data){
  const vip = data.vip || { tier:'none', active:false, expires_at:null };
  const perks = data.perks || {};
  const tiers = data.tiers || {};

  statusEl.innerHTML = '';
  statusEl.appendChild(badge(`Tier: ${vip.tier}`));
  statusEl.appendChild(badge(`Activo: ${vip.active ? 'Sí' : 'No'}`));
  statusEl.appendChild(badge(`Expira: ${fmtTime(vip.expires_at)}`));

  perksEl.innerHTML = '';
  const entries = Object.entries(perks);
  if(entries.length === 0){
    perksEl.innerHTML = `<div class="item"><div class="k">Sin perks</div><div class="v">Adquirí un VIP para beneficios QoL.</div></div>`;
  } else {
    for(const [k,v] of entries){
      const div = document.createElement('div');
      div.className = 'item';
      div.innerHTML = `<div class="k">${k}</div><div class="v">${String(v)}</div>`;
      perksEl.appendChild(div);
    }
  }

  tiersEl.innerHTML = '';
  for(const [key, def] of Object.entries(tiers)){
    if(key === 'none') continue;
    const div = document.createElement('div');
    div.className = 'tier';
    const perksCount = def.perks ? Object.keys(def.perks).length : 0;
    div.innerHTML = `
      <div>
        <div class="name">${def.label || key}</div>
        <div class="meta">${perksCount} perks</div>
      </div>
      <div class="meta">weight ${def.weight ?? 0}</div>
    `;
    tiersEl.appendChild(div);
  }
}

window.addEventListener('message', (e) => {
  const msg = e.data || {};
  if(msg.type === 'vip:open'){
    app.classList.remove('hidden');
    render(msg.data || {});
  }
  if(msg.type === 'vip:close'){
    app.classList.add('hidden');
  }
});
