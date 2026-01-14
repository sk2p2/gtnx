const app = document.getElementById('app');
const btnClose = document.getElementById('btnClose');
const btnRefresh = document.getElementById('btnRefresh');
const q = document.getElementById('q');

const list = document.getElementById('list');
const myUnit = document.getElementById('myUnit');
const myUnitMeta = document.getElementById('myUnitMeta');

const cTitle = document.getElementById('cTitle');
const cMeta = document.getElementById('cMeta');
const kv = document.getElementById('kv');
const out = document.getElementById('out');

const btnBuy = document.getElementById('btnBuy');
const btnRent = document.getElementById('btnRent');
const btnKeys = document.getElementById('btnKeys');
const btnStorage = document.getElementById('btnStorage');

const keysPane = document.getElementById('keysPane');
const keysList = document.getElementById('keysList');
const kOwner = document.getElementById('kOwner');
const kRole = document.getElementById('kRole');
const btnGrant = document.getElementById('btnGrant');

let units = [];
let selected = null;

async function nui(endpoint, payload){
  const url = `https://${GetParentResourceName()}/${endpoint}`;
  const res = await fetch(url, {
    method:'POST',
    headers:{ 'Content-Type':'application/json' },
    body: JSON.stringify(payload || {})
  }).catch(()=>null);
  if(!res) return { ok:false, err:'fetch_failed' };
  return await res.json().catch(()=>({ ok:false, err:'json_failed' }));
}

function money(n){
  n = Number(n||0);
  return '$' + n.toLocaleString('es-AR');
}

function badgeFor(u){
  if(u.mine) return 'TUYO';
  if(!u.taken) return 'LIBRE';
  if(u.status === 'owned') return 'OCUPADO';
  if(u.status === 'rented') return 'ALQUILADO';
  if(u.status === 'overdue') return 'VENCIDO';
  return 'OCUPADO';
}

function setOut(t){ out.textContent = t || ''; }

function renderKV(rows){
  kv.innerHTML = '';
  for(const r of rows){
    const el = document.createElement('div');
    el.className = 'kvRow';
    el.innerHTML = `<div>${r.k}</div><div><b>${r.v}</b></div>`;
    kv.appendChild(el);
  }
}

function setSelected(u){
  selected = u;
  for(const el of list.querySelectorAll('.row')){
    el.classList.toggle('active', Number(el.dataset.id) === Number(u?.id));
  }

  if(!u){
    cTitle.textContent = 'Seleccioná una unidad';
    cMeta.textContent = '—';
    renderKV([]);
    btnBuy.disabled = true;
    btnRent.disabled = true;
    btnKeys.disabled = true;
    btnStorage.disabled = true;
    keysPane.classList.add('hidden');
    setOut('');
    return;
  }

  cTitle.textContent = `${u.building} · ${u.unitLabel}`;
  cMeta.textContent = `${u.interiorLabel} · ${badgeFor(u)}`;

  const due = u.rentDueAt && u.rentDueAt > 0 ? new Date(u.rentDueAt*1000).toLocaleString('es-AR') : '—';

  renderKV([
    { k:'Compra', v: u.priceBuy > 0 ? money(u.priceBuy) : 'No' },
    { k:'Alquiler', v: u.priceRent > 0 ? money(u.priceRent) + ' / período' : 'No' },
    { k:'Estado', v: badgeFor(u) },
    { k:'Vencimiento', v: due },
    { k:'Interior', v: u.interiorLabel },
  ]);

  // Buttons policy:
  btnBuy.disabled = u.taken || !(u.priceBuy > 0);
  btnRent.disabled = u.taken || !(u.priceRent > 0);
  btnKeys.disabled = !u.mine;
  btnStorage.disabled = !u.taken || !(u.mine || false); // storage solo owner por ahora (puede ser guest más tarde)
  keysPane.classList.add('hidden');
  setOut('');
}

function renderList(items){
  list.innerHTML = '';
  for(const u of items){
    const el = document.createElement('div');
    el.className = 'row';
    el.dataset.id = u.id;
    el.innerHTML = `
      <div class="left">
        <div class="name">${u.building} · ${u.unitLabel}</div>
        <div class="meta">${u.interiorLabel} • Compra ${u.priceBuy>0?money(u.priceBuy):'—'} • Alq ${u.priceRent>0?money(u.priceRent):'—'}</div>
      </div>
      <div class="badge">${badgeFor(u)}</div>
    `;
    el.addEventListener('click', () => setSelected(u));
    list.appendChild(el);
  }
}

function applyFilter(){
  const s = (q.value||'').toLowerCase().trim();
  if(!s) return renderList(units);
  renderList(units.filter(u =>
    String(u.building||'').toLowerCase().includes(s) ||
    String(u.unitLabel||'').toLowerCase().includes(s) ||
    String(u.interiorLabel||'').toLowerCase().includes(s)
  ));
}

async function loadAll(){
  setOut('Cargando…');
  const r1 = await nui('apts:req', { action:'catalog', payload:{} });
  if(!r1.ok){
    setOut('Error catalog: ' + (r1.err||'failed'));
    return;
  }
  units = (r1.data && r1.data.units) ? r1.data.units : [];
  applyFilter();

  const r2 = await nui('apts:req', { action:'myUnit', payload:{} });
  const u = r2.ok ? (r2.data && r2.data.unit) : null;

  if(u){
    myUnit.textContent = `${u.building} · ${u.unit_label}`;
    myUnitMeta.textContent = `${u.interior_label} · ${u.status}${u.status==='rented' ? (' · due ' + new Date((u.rent_due_at||0)*1000).toLocaleString('es-AR')) : ''}`;
  }else{
    myUnit.textContent = '—';
    myUnitMeta.textContent = 'No tenés unidad';
  }

  // keep selection if still exists
  if(selected){
    const found = units.find(x => Number(x.id) === Number(selected.id));
    setSelected(found || null);
  }else{
    setSelected(null);
  }

  setOut('');
}

btnClose.addEventListener('click', async () => {
  await nui('apts:close', {});
});

btnRefresh.addEventListener('click', loadAll);
q.addEventListener('input', applyFilter);

btnBuy.addEventListener('click', async () => {
  if(!selected) return;
  setOut('Comprando…');
  const r = await nui('apts:req', { action:'buy', payload:{ unitId: selected.id } });
  setOut(r.ok ? 'Compra OK' : ('Error: ' + (r.err||'failed')));
  await loadAll();
});

btnRent.addEventListener('click', async () => {
  if(!selected) return;
  setOut('Alquilando…');
  const r = await nui('apts:req', { action:'rent', payload:{ unitId: selected.id } });
  setOut(r.ok ? 'Alquiler OK' : ('Error: ' + (r.err||'failed')));
  await loadAll();
});

btnKeys.addEventListener('click', async () => {
  if(!selected) return;
  keysPane.classList.toggle('hidden');
  if(keysPane.classList.contains('hidden')) return;

  setOut('Cargando llaves…');
  const r = await nui('apts:req', { action:'keysList', payload:{ unitId: selected.id } });
  if(!r.ok){
    setOut('Error: ' + (r.err||'failed'));
    return;
  }
  const keys = (r.data && r.data.keys) ? r.data.keys : [];
  renderKeys(keys);
  setOut('');
});

btnGrant.addEventListener('click', async () => {
  if(!selected) return;
  const targetOwnerId = (kOwner.value||'').trim();
  if(!targetOwnerId) return;

  setOut('Dando llave…');
  const r = await nui('apts:req', { action:'keyGrant', payload:{ unitId: selected.id, targetOwnerId, role: kRole.value } });
  if(!r.ok){
    setOut('Error: ' + (r.err||'failed'));
    return;
  }
  kOwner.value = '';
  // reload
  const rr = await nui('apts:req', { action:'keysList', payload:{ unitId: selected.id } });
  renderKeys((rr.data && rr.data.keys) ? rr.data.keys : []);
  setOut('Llave dada.');
});

btnStorage.addEventListener('click', async () => {
  if(!selected) return;
  setOut('Abriendo storage…');
  const r = await nui('apts:req', { action:'storageOpen', payload:{ unitId: selected.id } });
  setOut(r.ok ? 'OK' : ('Error: ' + (r.err||'failed')));
});

function renderKeys(keys){
  keysList.innerHTML = '';
  for(const k of keys){
    const el = document.createElement('div');
    el.className = 'keyItem';
    el.innerHTML = `
      <div>
        <div><b>${k.granted_owner_id}</b></div>
        <div style="opacity:.75">role: ${k.role}</div>
      </div>
      <button data-id="${k.granted_owner_id}">Revocar</button>
    `;
    el.querySelector('button').addEventListener('click', async () => {
      setOut('Revocando…');
      const r = await nui('apts:req', { action:'keyRevoke', payload:{ unitId: selected.id, targetOwnerId: k.granted_owner_id } });
      if(!r.ok){
        setOut('Error: ' + (r.err||'failed'));
        return;
      }
      const rr = await nui('apts:req', { action:'keysList', payload:{ unitId: selected.id } });
      renderKeys((rr.data && rr.data.keys) ? rr.data.keys : []);
      setOut('Revocado.');
    });
    keysList.appendChild(el);
  }
}

window.addEventListener('message', (event) => {
  const m = event.data || {};
  if(m.type === 'apts:setOpen'){
    const open = !!(m.data && m.data.open);
    app.classList.toggle('hidden', !open);
    if(open) loadAll();
  }
  if(m.type === 'apts:boot'){
    loadAll();
  }
});
