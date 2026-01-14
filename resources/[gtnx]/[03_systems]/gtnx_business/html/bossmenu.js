const app = document.getElementById('app');
const btnClose = document.getElementById('btnClose');
const btnReload = document.getElementById('btnReload');
const out = document.getElementById('out');

const bizName = document.getElementById('bizName');
const bizMeta = document.getElementById('bizMeta');

const wallet = document.getElementById('wallet');
const role = document.getElementById('role');
const enabled = document.getElementById('enabled');

const panelOverview = document.getElementById('panelOverview');
const panelEmployees = document.getElementById('panelEmployees');
const panelStock = document.getElementById('panelStock');
const panelInvoices = document.getElementById('panelInvoices');
const title = document.getElementById('title');

const tabs = Array.from(document.querySelectorAll('.tab'));

const empOwner = document.getElementById('empOwner');
const empRole = document.getElementById('empRole');
const empWage = document.getElementById('empWage');
const btnHire = document.getElementById('btnHire');
const empList = document.getElementById('empList');

const sItem = document.getElementById('sItem');
const sLabel = document.getElementById('sLabel');
const sPrice = document.getElementById('sPrice');
const sSell = document.getElementById('sSell');
const sQty = document.getElementById('sQty');
const btnStock = document.getElementById('btnStock');
const stockList = document.getElementById('stockList');

const invOwner = document.getElementById('invOwner');
const invAmount = document.getElementById('invAmount');
const invReason = document.getElementById('invReason');
const btnInvoice = document.getElementById('btnInvoice');
const invOut = document.getElementById('invOut');

let state = { biz:null, role:null, employees:[], stock:[] };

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

function setOut(t){ out.textContent = t || ''; }

function showTab(name){
  for(const t of tabs){
    t.classList.toggle('active', t.dataset.tab === name);
  }
  panelOverview.classList.toggle('hidden', name !== 'overview');
  panelEmployees.classList.toggle('hidden', name !== 'employees');
  panelStock.classList.toggle('hidden', name !== 'stock');
  panelInvoices.classList.toggle('hidden', name !== 'invoices');
  title.textContent = name[0].toUpperCase() + name.slice(1);
}

tabs.forEach(t => t.addEventListener('click', () => showTab(t.dataset.tab)));

function render(){
  const b = state.biz;
  bizName.textContent = b ? `${b.label} (#${b.id})` : '—';
  bizMeta.textContent = b ? `${b.code} · ${b.kind}` : '—';

  wallet.textContent = b ? b.wallet : '—';
  role.textContent = state.role || '—';
  enabled.textContent = b ? (b.enabled ? 'Habilitado' : 'Deshabilitado') : '—';

  empList.innerHTML = '';
  for(const e of state.employees){
    const el = document.createElement('div');
    el.className = 'item';
    el.innerHTML = `
      <div>
        <div><b>${e.owner_id}</b></div>
        <div style="opacity:.75">role: ${e.role} · wage: ${e.wage}</div>
      </div>
      <div style="display:flex;gap:8px;">
        <button data-act="wage">Wage</button>
        <button data-act="fire">Fire</button>
      </div>
    `;
    el.querySelector('[data-act="wage"]').addEventListener('click', async () => {
      const w = prompt('Nuevo wage:', String(e.wage || 0));
      if(w === null) return;
      setOut('Guardando wage…');
      const r = await nui('biz:req', { action:'setWage', payload:{ targetOwnerId:e.owner_id, wage:Number(w||0) }});
      setOut(r.ok ? 'OK' : ('Error: ' + (r.err||'failed')));
      await load();
    });
    el.querySelector('[data-act="fire"]').addEventListener('click', async () => {
      if(!confirm('¿Echar empleado?')) return;
      setOut('Echando…');
      const r = await nui('biz:req', { action:'fire', payload:{ targetOwnerId:e.owner_id }});
      setOut(r.ok ? 'OK' : ('Error: ' + (r.err||'failed')));
      await load();
    });
    empList.appendChild(el);
  }

  stockList.innerHTML = '';
  for(const it of state.stock){
    const el = document.createElement('div');
    el.className = 'item';
    el.innerHTML = `
      <div>
        <div><b>${it.item}</b> · ${it.label || ''}</div>
        <div style="opacity:.75">buy: ${it.priceBuy} · sell: ${it.priceSell} · stock: ${it.stock}</div>
      </div>
      <button data-act="edit">Editar</button>
    `;
    el.querySelector('[data-act="edit"]').addEventListener('click', () => {
      sItem.value = it.item;
      sLabel.value = it.label || it.item;
      sPrice.value = String(it.priceBuy||0);
      sSell.value = String(it.priceSell||0);
      sQty.value = String(it.stock||0);
      showTab('stock');
    });
    stockList.appendChild(el);
  }
}

async function load(){
  setOut('Cargando…');
  const r = await nui('biz:req', { action:'bossData', payload:{} });
  if(!r.ok){
    setOut('Error: ' + (r.err||'failed'));
    return;
  }
  state.biz = r.data.biz;
  state.role = r.data.role;
  state.employees = r.data.employees || [];
  state.stock = r.data.stock || [];
  setOut('');
  render();
}

btnClose.addEventListener('click', async () => {
  await nui('biz:close', {});
});
btnReload.addEventListener('click', load);

btnHire.addEventListener('click', async () => {
  const targetOwnerId = (empOwner.value||'').trim();
  if(!targetOwnerId) return;
  setOut('Guardando…');
  const r = await nui('biz:req', {
    action:'hire',
    payload:{
      targetOwnerId,
      role: empRole.value,
      wage: Number(empWage.value||0)
    }
  });
  setOut(r.ok ? 'OK' : ('Error: ' + (r.err||'failed')));
  empOwner.value = '';
  await load();
});

btnStock.addEventListener('click', async () => {
  const item = (sItem.value||'').trim().toLowerCase();
  if(!item) return;
  setOut('Guardando…');
  const r = await nui('biz:req', {
    action:'stockUpsert',
    payload:{
      item,
      label: (sLabel.value||item).trim(),
      priceBuy: Number(sPrice.value||0),
      priceSell: Number(sSell.value||0),
      stock: Number(sQty.value||0)
    }
  });
  setOut(r.ok ? 'OK' : ('Error: ' + (r.err||'failed')));
  await load();
});

btnInvoice.addEventListener('click', async () => {
  const to = (invOwner.value||'').trim();
  const amount = Number(invAmount.value||0);
  const reason = (invReason.value||'servicio').trim();
  if(!to || !amount || amount <= 0) return;
  invOut.textContent = 'Creando…';
  const r = await nui('biz:req', { action:'createInvoice', payload:{ targetOwnerId:to, amount, reason } });
  invOut.textContent = r.ok ? ('Factura creada: #' + r.data.invoiceId) : ('Error: ' + (r.err||'failed'));
});

window.addEventListener('message', (event) => {
  const m = event.data || {};
  if(m.type === 'biz:setOpen'){
    const open = !!(m.data && m.data.open);
    app.classList.toggle('hidden', !open);
  }
  if(m.type === 'biz:boot'){
    showTab('overview');
    load();
  }
});
