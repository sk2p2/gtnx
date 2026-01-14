const docsList = document.getElementById('docsList');
const docsOut = document.getElementById('docsOut');
const btnReloadDocs = document.getElementById('btnReloadDocs');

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
  docsList.innerHTML = '';
  if(!items || items.length === 0){
    docsList.innerHTML = '<div class="meta">No tenés documentos aún.</div>';
    return;
  }

  for(const d of items){
    const el = document.createElement('div');
    el.className = 'item';
    el.innerHTML = `
      <div class="left">
        <div class="name">${(d.title||d.type||'Documento')}</div>
        <div class="desc">${(d.subtitle||d.desc||'')}</div>
      </div>
      <button class="btn" data-id="${d.id}">Ver</button>
    `;
    docsList.appendChild(el);
  }
}

async function load(){
  const r = await nui('menu:getDocuments', {});
  if(!r.ok){
    docsOut.textContent = 'No se pudieron cargar documentos.';
    render([]);
    return;
  }
  const items = (r.data && r.data.items) ? r.data.items : (r.data || {}).items || [];
  render(items);
  docsOut.textContent = '';
}

docsList?.addEventListener('click', async (e) => {
  const btn = e.target.closest('button[data-id]');
  if(!btn) return;
  const id = btn.dataset.id;
  await nui('menu:showDocument', { id });
});

btnReloadDocs?.addEventListener('click', load);

load();
