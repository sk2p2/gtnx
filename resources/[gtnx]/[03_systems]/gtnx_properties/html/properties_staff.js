const app = document.getElementById('app');
const outEl = document.getElementById('out');
const listEl = document.getElementById('list');
const statsEl = document.getElementById('stats');
const qEl = document.getElementById('q');
const modeEl = document.getElementById('mode');

const closeBtn = document.getElementById('close');
const refreshBtn = document.getElementById('refresh');

const idEl = document.getElementById('id');
const labelEl = document.getElementById('label');
const ptypeEl = document.getElementById('ptype');
const interiorEl = document.getElementById('interior');
const priceEl = document.getElementById('price');
const rentEl = document.getElementById('rent');
const xEl = document.getElementById('x');
const yEl = document.getElementById('y');
const zEl = document.getElementById('z');
const hEl = document.getElementById('h');
const noteEl = document.getElementById('note');

const setCreateBtn = document.getElementById('setCreate');
const setEditBtn = document.getElementById('setEdit');
const saveBtn = document.getElementById('save');
const delBtn = document.getElementById('del');

let open = false;
let seq = 0;
let cached = { rows:[], stats:{}, interiors:{}, types:{} };
let mode = 'create';

function show(v){
  open = !!v;
  app.classList.toggle('hidden', !open);
  out('');
}

function out(t){
  outEl.textContent = t || '';
}

function row(html){
  const d = document.createElement('div');
  d.className = 'row';
  d.innerHTML = html;
  return d;
}

async function req(op, data){
  seq++;
  const reqId = `${Date.now()}:${seq}`;
  const res = await fetch(`https://${GetParentResourceName()}/staff:req`, {
    method:'POST',
    headers:{'Content-Type':'application/json'},
    body: JSON.stringify({ op, data, reqId })
  }).catch(()=>null);
  if(!res) return { ok:false, err:'fetch_failed' };
  return await res.json().catch(()=>({ ok:false, err:'json_failed' }));
}

function fillSelects(){
  ptypeEl.innerHTML = '';
  Object.keys(cached.types || {}).forEach(k=>{
    const o = document.createElement('option');
    o.value = k;
    o.textContent = `${k} · ${cached.types[k].label || ''}`;
    ptypeEl.appendChild(o);
  });

  interiorEl.innerHTML = '';
  Object.keys(cached.interiors || {}).forEach(k=>{
    const o = document.createElement('option');
    o.value = k;
    o.textContent = `${k} · ${cached.interiors[k].label || ''}`;
    interiorEl.appendChild(o);
  });
}

function renderStats(){
  const s = cached.stats || {};
  statsEl.innerHTML = '';
  statsEl.appendChild(pill(`Creadas: ${s.properties_created||0}`));
  statsEl.appendChild(pill(`Eliminadas: ${s.properties_deleted||0}`));
  statsEl.appendChild(pill(`Activas: ${cached.rows.filter(r=>Number(r.is_deleted)===0).length}`));
}
function pill(text){
  const d = document.createElement('div');
  d.className = 'pill';
  d.textContent = text;
  return d;
}

function renderList(){
  const q = (qEl.value||'').toLowerCase().trim();
  listEl.innerHTML = '';
  const rows = cached.rows || [];
  const filtered = rows.filter(r=>{
    if(!q) return true;
    return String(r.id).includes(q) || String(r.label||'').toLowerCase().includes(q);
  });

  if(filtered.length === 0){
    listEl.appendChild(row(`<div class="k"><b>Sin resultados</b><div class="small">Probá otra búsqueda.</div></div>`));
    return;
  }

  for(const p of filtered){
    const del = Number(p.is_deleted)===1 ? ' · 🗑️' : '';
    const r = row(`
      <div class="k">
        <b>#${p.id} · ${p.label}${del}</b>
        <div class="small">${p.ptype} · interior: ${p.interior} · $${p.price} · rent $${p.rent}</div>
        <div class="small">Entrada: ${Number(p.entrance_x).toFixed(2)}, ${Number(p.entrance_y).toFixed(2)}, ${Number(p.entrance_z).toFixed(2)}</div>
      </div>
      <div class="small">Cargar</div>
    `);
    r.onclick = ()=> loadToForm(p);
    listEl.appendChild(r);
  }
}

function loadToForm(p){
  mode = 'edit';
  modeEl.textContent = 'EDIT';
  idEl.value = p.id;
  labelEl.value = p.label || '';
  ptypeEl.value = p.ptype || 'house';
  interiorEl.value = p.interior || 'apt_small';
  priceEl.value = p.price || 0;
  rentEl.value = p.rent || 0;
  xEl.value = p.entrance_x || 0;
  yEl.value = p.entrance_y || 0;
  zEl.value = p.entrance_z || 0;
  hEl.value = p.entrance_h || 0;
  try{
    const m = p.metadata_json ? JSON.parse(p.metadata_json) : {};
    noteEl.value = m.createdNote || '';
  }catch(e){ noteEl.value=''; }
  out('Cargado para editar.');
}

function setCreate(){
  mode = 'create';
  modeEl.textContent = 'CREATE';
  idEl.value = '';
  labelEl.value = '';
  priceEl.value = 250000;
  rentEl.value = 12000;
  noteEl.value = '';
  out('Modo crear.');
}

async function refresh(){
  out('Cargando…');
  const rr = await req('list', {});
  if(!rr.ok){ out('Error: '+(rr.err||'fail')); return; }
  cached = rr.data || cached;
  fillSelects();
  renderStats();
  renderList();
  out('Listo.');
}

async function save(){
  const label = (labelEl.value||'').trim();
  if(!label){ out('Falta label.'); return; }

  const payload = {
    label,
    ptype: ptypeEl.value,
    interior: interiorEl.value,
    price: Number(priceEl.value||0),
    rent: Number(rentEl.value||0),
    entrance: { x:Number(xEl.value||0), y:Number(yEl.value||0), z:Number(zEl.value||0), h:Number(hEl.value||0) },
    meta: { createdNote: (noteEl.value||'').trim() }
  };

  if(mode === 'create'){
    const rr = await req('create', payload);
    if(rr.ok){ out('Creada ID: '+(rr.data?.id||'?')); await refresh(); }
    else out('Error: '+(rr.err||'fail'));
  }else{
    const id = Number(idEl.value||0);
    if(!id){ out('Falta ID.'); return; }
    const rr = await req('update', { id, fields: payload });
    if(rr.ok){ out('Actualizada.'); await refresh(); }
    else out('Error: '+(rr.err||'fail'));
  }
}

async function del(){
  const id = Number(idEl.value||0);
  if(!id){ out('Poné un ID.'); return; }
  const rr = await req('delete', { id });
  if(rr.ok){ out('Eliminada.'); await refresh(); }
  else out('Error: '+(rr.err||'fail'));
}

closeBtn.onclick = async ()=>{
  await fetch(`https://${GetParentResourceName()}/close`, { method:'POST', body:'{}' }).catch(()=>null);
};

refreshBtn.onclick = refresh;
qEl.oninput = renderList;

setCreateBtn.onclick = setCreate;
setEditBtn.onclick = ()=>{
  const id = Number(idEl.value||0);
  if(!id){ out('Poné un ID y refrescá para cargarlo de la lista.'); return; }
  const p = (cached.rows||[]).find(r=>Number(r.id)===id);
  if(!p){ out('No existe en la lista (refrescá).'); return; }
  loadToForm(p);
};
saveBtn.onclick = save;
delBtn.onclick = del;

window.addEventListener('message', (event)=>{
  const m = event.data || {};
  if(m.type === 'staff:setOpen'){
    show(!!m.open);
    if(m.open) refresh();
  }
});

window.GetParentResourceName = window.GetParentResourceName || (()=>'gtnx_properties');
