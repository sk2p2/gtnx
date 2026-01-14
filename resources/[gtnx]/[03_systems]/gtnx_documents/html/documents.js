const app = document.getElementById('app');
const out = document.getElementById('out');
const closeBtn = document.getElementById('close');

const fullName = document.getElementById('fullName');
const ownerIdEl = document.getElementById('ownerId');

const title = document.getElementById('title');
const tabs = Array.from(document.querySelectorAll('.tab'));

const panelId = document.getElementById('panelId');
const panelLic = document.getElementById('panelLic');
const panelRec = document.getElementById('panelRec');

const idName = document.getElementById('idName');
const idDob = document.getElementById('idDob');
const idSex = document.getElementById('idSex');
const idNat = document.getElementById('idNat');

const licList = document.getElementById('licList');
const recList = document.getElementById('recList');

function setOut(t){ out.textContent = t || ''; }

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

function showTab(name){
  tabs.forEach(t => t.classList.toggle('active', t.dataset.tab === name));
  panelId.classList.toggle('hidden', name !== 'id');
  panelLic.classList.toggle('hidden', name !== 'licenses');
  panelRec.classList.toggle('hidden', name !== 'records');
  title.textContent = name.toUpperCase();
}

tabs.forEach(t => t.addEventListener('click', () => showTab(t.dataset.tab)));

function render(payload){
  payload = payload || {};
  const id = payload.identity || {};
  const licenses = payload.licenses || [];
  const records = payload.records || [];

  const name = `${id.first_name || ''} ${id.last_name || ''}`.trim() || '—';
  fullName.textContent = name;
  ownerIdEl.textContent = payload.owner_id || '—';

  idName.textContent = name;
  idDob.textContent = id.dob || '—';
  idSex.textContent = id.sex || '—';
  idNat.textContent = id.nationality || '—';

  licList.innerHTML = '';
  if(licenses.length === 0){
    licList.innerHTML = `<div class="item"><div>No hay licencias.</div><div class="badge">—</div></div>`;
  }else{
    for(const l of licenses){
      const exp = l.expires_at && l.expires_at > 0 ? new Date(l.expires_at*1000).toLocaleDateString() : '—';
      const st = (l.status || 'unknown').toUpperCase();
      const b = document.createElement('div');
      b.className = 'item';
      b.innerHTML = `
        <div>
          <div><b>${l.label || l.kind}</b> <span style="opacity:.7">(${l.kind})</span></div>
          <div style="opacity:.75">status: ${st} · vence: ${exp} · puntos: ${Number(l.points||0)}</div>
        </div>
        <div class="badge">${st}</div>
      `;
      licList.appendChild(b);
    }
  }

  recList.innerHTML = '';
  if(records.length === 0){
    recList.innerHTML = `<div class="item"><div>No hay registros.</div><div class="badge">—</div></div>`;
  }else{
    for(const r of records){
      const d = r.created_at ? new Date(r.created_at*1000).toLocaleString() : '—';
      const b = document.createElement('div');
      b.className = 'item';
      b.innerHTML = `
        <div>
          <div><b>${r.title || 'Registro'}</b> <span style="opacity:.7">(${r.type || 'type'})</span></div>
          <div style="opacity:.75">${d} · por ${r.created_by_name || '—'}</div>
          <div style="opacity:.80; margin-top:6px; white-space:pre-wrap;">${(r.details || '').slice(0, 400)}</div>
        </div>
        <div class="badge">#${r.id || '—'}</div>
      `;
      recList.appendChild(b);
    }
  }
}

closeBtn.addEventListener('click', async () => {
  await nui('docs:close', {});
});

window.addEventListener('message', (event) => {
  const m = event.data || {};
  if(m.type === 'docs:setOpen'){
    const open = !!(m.data && m.data.open);
    app.classList.toggle('hidden', !open);
    if(open) setOut('');
  }
  if(m.type === 'docs:token'){
    showTab(m.data && m.data.docType === 'licenses' ? 'licenses' : 'id');
    setOut('Cargando…');
  }
  if(m.type === 'docs:load'){
    setOut('');
    showTab('id');
    render(m.data);
  }
});
