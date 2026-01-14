const app = document.getElementById('app');
const titleEl = document.getElementById('title');
const weightEl = document.getElementById('weight');
const outEl = document.getElementById('out');
const qEl = document.getElementById('q');

const slotsEl = document.getElementById('slots');
const contEl = document.getElementById('containerSlots');

const btnClose = document.getElementById('close');
const btnCraft = document.getElementById('craftBtn');

const craftBox = document.getElementById('craft');
const craftClose = document.getElementById('craftClose');
const recipesEl = document.getElementById('recipes');

let inv = null;
let container = null;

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

function show(open){
  app.classList.toggle('hidden', !open);
  if(open) setOut('');
}

function metaText(s){
  const m = s?.meta || {};
  if(m.durability != null) return `dur: ${Math.floor(m.durability)}`;
  if(m.uid) return `uid`;
  return '';
}

function renderSlots(rootEl, slots, size){
  rootEl.innerHTML = '';
  const query = (qEl.value || '').trim().toLowerCase();

  for(let i=1;i<=size;i++){
    const s = slots?.[i] || null;
    if(s && query){
      const n = (s.item || '').toLowerCase();
      if(!n.includes(query)) continue;
    }

    const div = document.createElement('div');
    div.className = 'slot';

    if(!s){
      div.innerHTML = `<div class="sTop"><div class="name">Vacío</div><div class="qty">#${i}</div></div><div class="metaLine"></div>`;
      div.onclick = () => setOut(`Slot ${i}`);
    }else{
      div.innerHTML = `<div class="sTop"><div class="name">${s.item}</div><div class="qty">x${s.qty}</div></div>
                       <div class="metaLine">${metaText(s)}</div>`;
      div.onclick = async () => {
        // click = use
        const r = await nui('inv:action', { action:'use', data:{ slot:i } });
        setOut(r.ok ? 'Usado.' : ('Error: ' + (r.err || 'fail')));
        // refresh state (cheap approach)
        await nui('inv:action', { action:'noop', data:{} });
      };

      // right click = split/drop prompt minimal
      div.oncontextmenu = async (e) => {
        e.preventDefault();
        const choice = prompt('Acción: "split 5" o "drop 1" o "move 2" (mover a slot 2)', '');
        if(!choice) return;
        const parts = choice.split(' ');
        const cmd = parts[0];
        const val = Number(parts[1] || 0);

        if(cmd === 'split'){
          const r = await nui('inv:action', { action:'split', data:{ slot:i, qty: val }});
          setOut(r.ok ? 'Split OK.' : ('Error: ' + (r.err || 'fail')));
        }else if(cmd === 'drop'){
          const r = await nui('inv:action', { action:'drop', data:{ slot:i, qty: val }});
          setOut(r.ok ? 'Drop OK.' : ('Error: ' + (r.err || 'fail')));
        }else if(cmd === 'move'){
          const r = await nui('inv:action', { action:'move', data:{ from:i, to: val }});
          setOut(r.ok ? 'Move OK.' : ('Error: ' + (r.err || 'fail')));
        }
      };
    }

    rootEl.appendChild(div);
  }
}

function render(){
  if(!inv) return;
  titleEl.textContent = inv.title || 'Inventario';
  weightEl.textContent = `${(inv.weight||0).toFixed(2)} / ${(inv.maxWeight||0).toFixed(2)} kg`;
  renderSlots(slotsEl, inv.slots, inv.size || 40);

  // container preview
  if(container){
    renderSlots(contEl, container.slots, container.size || 40);
  }else{
    contEl.innerHTML = `<div class="slot"><div class="sTop"><div class="name">Sin contenedor</div><div class="qty">—</div></div><div class="metaLine"></div></div>`;
  }
}

btnClose.addEventListener('click', async ()=> {
  await nui('inv:close', {});
});

btnCraft.addEventListener('click', ()=>{
  craftBox.classList.remove('hidden');
  renderRecipes();
});

craftClose.addEventListener('click', ()=>{
  craftBox.classList.add('hidden');
});

qEl.addEventListener('input', render);

function renderRecipes(){
  recipesEl.innerHTML = '';
  const recipes = (inv && inv.crafting && inv.crafting.recipes) || null;
  if(!recipes){
    recipesEl.innerHTML = `<div class="row"><div class="k"><b>Sin recetas</b><div class="small">Config</div></div></div>`;
    return;
  }
  const keys = Object.keys(recipes);
  if(keys.length === 0){
    recipesEl.innerHTML = `<div class="row"><div class="k"><b>Sin recetas</b><div class="small">—</div></div></div>`;
    return;
  }
  for(const id of keys){
    const r = recipes[id];
    const row = document.createElement('div');
    row.className = 'row';
    const ins = (r.inputs||[]).map(x=>`${x.qty}x ${x.item}`).join(', ');
    const outs = (r.outputs||[]).map(x=>`${x.qty}x ${x.item}`).join(', ');
    row.innerHTML = `<div class="k"><b>${r.label || id}</b><div class="small">IN: ${ins} · OUT: ${outs}</div></div>
                     <button class="btn">Craft</button>`;
    row.querySelector('button').onclick = async ()=>{
      const rr = await nui('inv:craft', { recipeId: id });
      setOut(rr.ok ? `Craft iniciado (~${rr.data.seconds}s)` : `Error: ${rr.err||'fail'}`);
    };
    recipesEl.appendChild(row);
  }
}

window.addEventListener('message', (event)=>{
  const m = event.data || {};
  if(m.type === 'inv:setOpen'){
    show(!!m.data?.open);
  }
  if(m.type === 'inv:load'){
    inv = m.data || null;
    // attach crafting config to UI
    inv.crafting = { recipes: (m.data?.craftingRecipes || null) };
    render();
  }
  if(m.type === 'inv:container'){
    container = m.data || null;
    render();
  }
});

// NUI endpoints
window.GetParentResourceName = window.GetParentResourceName || (()=>'gtnx_inventory');
