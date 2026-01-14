const app = document.getElementById('app');
const titleEl = document.getElementById('title');
const walletEl = document.getElementById('wallet');
const heatEl = document.getElementById('heat');
const outEl = document.getElementById('out');

const qEl = document.getElementById('q');
const catEl = document.getElementById('cat');
const itemsEl = document.getElementById('items');

const cartEl = document.getElementById('cart');
const totalEl = document.getElementById('total');
const btnBuy = document.getElementById('buy');
const btnClose = document.getElementById('close');

const tabs = Array.from(document.querySelectorAll('.tab'));
const tabCart = document.getElementById('tabCart');
const tabLaunder = document.getElementById('tabLaunder');

const launderAmt = document.getElementById('launderAmt');
const launderBtn = document.getElementById('launderBtn');

let payload = null;
let cart = []; // {item,label,price,qty,restricted}

function setOut(t){ outEl.textContent = t || ''; }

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

function recalc(){
  const total = cart.reduce((a,b)=>a + (Number(b.price||0)*Number(b.qty||0)), 0);
  totalEl.textContent = money(total);
}

function renderCart(){
  cartEl.innerHTML = '';
  if(cart.length === 0){
    cartEl.innerHTML = `<div class="row"><div class="k"><b>Vacío</b><div class="small">Agregá items</div></div></div>`;
    return;
  }
  for(const c of cart){
    const row = document.createElement('div');
    row.className = 'row';

    const left = document.createElement('div');
    left.className = 'k';
    left.innerHTML = `<b>${c.label}</b><div class="small">${c.item} · ${money(c.price)} c/u</div>`;

    const right = document.createElement('div');
    right.className = 'qty';

    const inp = document.createElement('input');
    inp.type = 'number';
    inp.min = '1';
    inp.max = '25';
    inp.value = String(c.qty);

    inp.onchange = () => {
      c.qty = Math.max(1, Math.min(25, Number(inp.value||1)));
      recalc();
    };

    const del = document.createElement('button');
    del.className = 'btn ghost';
    del.textContent = 'Quitar';
    del.onclick = () => {
      cart = cart.filter(x => x.item !== c.item);
      renderCart();
      recalc();
    };

    right.appendChild(inp);
    right.appendChild(del);

    row.appendChild(left);
    row.appendChild(right);
    cartEl.appendChild(row);
  }
}

function getSelectedCat(){
  return catEl.value || 'all';
}

function renderItems(){
  itemsEl.innerHTML = '';
  const query = (qEl.value || '').trim().toLowerCase();
  const cat = getSelectedCat();

  const items = (payload && payload.items) || [];
  const filtered = items.filter(it => {
    if(cat !== 'all' && (it.category || 'misc') !== cat) return false;
    if(!query) return true;
    return (it.label||'').toLowerCase().includes(query) || (it.item||'').toLowerCase().includes(query);
  });

  if(filtered.length === 0){
    itemsEl.innerHTML = `<div class="row"><div class="k"><b>Sin resultados</b><div class="small">Probá otro filtro</div></div></div>`;
    return;
  }

  for(const it of filtered){
    const row = document.createElement('div');
    row.className = 'row';

    const left = document.createElement('div');
    left.className = 'k';
    left.innerHTML = `<b>${it.label || it.item}</b><div class="small">${it.item} · ${money(it.price)} · cat: ${it.category}</div>`;

    const right = document.createElement('div');
    right.className = 'qty';

    const inp = document.createElement('input');
    inp.type = 'number';
    inp.min = '1';
    inp.max = '25';
    inp.value = '1';

    const add = document.createElement('button');
    add.className = 'btn';
    add.textContent = 'Agregar';
    add.onclick = () => {
      const qty = Math.max(1, Math.min(25, Number(inp.value||1)));
      const ex = cart.find(x => x.item === it.item);
      if(ex) ex.qty += qty;
      else cart.push({ item:it.item, label:it.label||it.item, price:it.price, qty, restricted:!!it.restricted });
      renderCart();
      recalc();
      setOut('');
    };

    right.appendChild(inp);
    right.appendChild(add);

    row.appendChild(left);
    row.appendChild(right);

    itemsEl.appendChild(row);
  }
}

function showTab(name){
  tabs.forEach(t => t.classList.toggle('active', t.dataset.tab === name));
  tabCart.classList.toggle('hidden', name !== 'cart');
  tabLaunder.classList.toggle('hidden', name !== 'launder');
}

tabs.forEach(t => t.addEventListener('click', () => showTab(t.dataset.tab)));

btnClose.addEventListener('click', async () => {
  await nui('bm:close', {});
});

btnBuy.addEventListener('click', async () => {
  if(!payload) return;
  if(cart.length === 0){ setOut('Carrito vacío.'); return; }
  setOut('Procesando…');

  const cartSend = cart.map(c => ({ item:c.item, qty:c.qty }));
  const r = await nui('bm:buy', { cart: cartSend });

  if(r.ok){
    setOut('Compra exitosa.');
    cart = [];
    renderCart();
    recalc();
  } else {
    setOut('Error: ' + (r.err || 'failed'));
  }
});

launderBtn.addEventListener('click', async () => {
  const amt = Number(launderAmt.value || 0);
  if(!amt || amt <= 0){ setOut('Monto inválido.'); return; }
  setOut('Iniciando lavado…');
  const r = await nui('bm:launder', { amount: amt });
  if(r.ok){
    setOut(`Lavado iniciado. Neto aprox: ${money(r.data.net)} (tarda ~${r.data.seconds}s)`);
  } else {
    setOut('Error: ' + (r.err || 'failed'));
  }
});

qEl.addEventListener('input', renderItems);
catEl.addEventListener('change', renderItems);

window.addEventListener('message', (event) => {
  const m = event.data || {};
  if(m.type === 'bm:setOpen'){
    const open = !!(m.data && m.data.open);
    app.classList.toggle('hidden', !open);
    if(open) setOut('');
  }
  if(m.type === 'bm:load'){
    payload = m.data || null;
    cart = [];
    titleEl.textContent = payload?.title || 'Black Market';
    walletEl.textContent = 'wallet: ' + (payload?.payment?.wallet || 'dirty');
    heatEl.textContent = 'heat: ' + Number(payload?.heat || 0);

    // categories
    catEl.innerHTML = '';
    const optAll = document.createElement('option');
    optAll.value = 'all';
    optAll.textContent = 'Todas';
    catEl.appendChild(optAll);

    for(const c of (payload?.categories || [])){
      const o = document.createElement('option');
      o.value = c.id;
      o.textContent = c.label || c.id;
      catEl.appendChild(o);
    }

    qEl.value = '';
    renderItems();
    renderCart();
    recalc();
    showTab('cart');
    setOut('');
  }
});
