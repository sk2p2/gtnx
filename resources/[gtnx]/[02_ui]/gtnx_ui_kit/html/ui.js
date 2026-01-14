const toasts = document.getElementById('toasts');

const progressWrap = document.getElementById('progressWrap');
const progressLabel = document.getElementById('progressLabel');
const progressMeta = document.getElementById('progressMeta');
const progressBarWrap = document.getElementById('progressBarWrap');
const progressBar = document.getElementById('progressBar');
const progressSpinner = document.getElementById('progressSpinner');

const modalWrap = document.getElementById('modalWrap');
const modalTitle = document.getElementById('modalTitle');
const modalText = document.getElementById('modalText');
const modalActions = document.getElementById('modalActions');
const modalX = document.getElementById('modalX');

const promptWrap = document.getElementById('promptWrap');
const promptInput = document.getElementById('promptInput');
const promptHint = document.getElementById('promptHint');

function esc(s){
  return String(s ?? '').replace(/[&<>"']/g, ch => ({
    '&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'
  }[ch]));
}

async function nui(endpoint, payload){
  const url = `https://${GetParentResourceName()}/${endpoint}`;
  const res = await fetch(url, {
    method:'POST',
    headers:{ 'Content-Type':'application/json' },
    body: JSON.stringify(payload || {})
  }).catch(()=>null);
  if(!res) return;
  try { await res.json(); } catch {}
}

/* ---------------- Toasts ---------------- */
const MAX_TOASTS = 4;
let toastQueue = [];

function iconFor(type){
  // SVG inline minimal
  if(type === 'success') return '✓';
  if(type === 'warn') return '!';
  if(type === 'error') return '×';
  return 'i';
}

function addToast({type='info', title='Info', text='', ms=2400}){
  const t = { type, title, text, ms: Math.max(800, Math.min(Number(ms)||2400, 15000)) };
  toastQueue.push(t);
  pumpToasts();
}

function pumpToasts(){
  // render while capacity
  while(toasts.children.length < MAX_TOASTS && toastQueue.length > 0){
    const t = toastQueue.shift();
    const el = document.createElement('div');
    el.className = `toast ${esc(t.type)}`;
    el.innerHTML = `
      <div class="toastRow">
        <div class="badge">${iconFor(t.type)}</div>
        <div class="toastMain">
          <div class="toastTitle">${esc(t.title)}</div>
          <div class="toastText">${esc(t.text)}</div>
          <div class="toastMeta">${new Date().toLocaleTimeString('es-AR')}</div>
        </div>
      </div>
      <div class="progressLine"><div></div></div>
    `;
    toasts.appendChild(el);

    requestAnimationFrame(()=> el.classList.add('show'));

    const line = el.querySelector('.progressLine > div');
    requestAnimationFrame(()=> { line.style.width = '100%'; });

    // animate progress line based on ms
    line.style.transition = `width ${t.ms}ms linear`;

    setTimeout(() => {
      el.classList.remove('show');
      setTimeout(() => {
        el.remove();
        pumpToasts();
      }, 160);
    }, t.ms);
  }
}

/* ---------------- Progress ---------------- */
let progressState = { show:false, label:'Cargando…', percent:null, meta:'' };

function setProgress({show, label, percent, meta}){
  if(show === false){
    progressWrap.classList.add('hidden');
    progressState.show = false;
    return;
  }

  progressState.show = true;
  progressWrap.classList.remove('hidden');

  progressLabel.textContent = String(label ?? 'Cargando…');
  progressMeta.textContent = String(meta ?? '');

  if(percent === null || percent === undefined || Number.isNaN(Number(percent))){
    // spinner mode
    progressSpinner.classList.remove('hidden');
    progressBarWrap.classList.add('hidden');
  }else{
    const p = Math.max(0, Math.min(100, Number(percent)));
    progressSpinner.classList.add('hidden');
    progressBarWrap.classList.remove('hidden');
    progressBar.style.width = `${p}%`;
  }
}

/* ---------------- Modal (Confirm/Prompt) ---------------- */
let activeReq = null;
let activeMode = null; // 'confirm' | 'prompt'

function closeModal(ok, data){
  if(!activeReq) return;
  const reqId = activeReq;
  activeReq = null;

  modalWrap.classList.add('hidden');
  promptWrap.classList.add('hidden');
  modalActions.innerHTML = '';
  activeMode = null;

  nui('uikit:respond', { reqId, ok: ok === true, data: data || null });
}

function openConfirm(reqId, data){
  activeReq = reqId;
  activeMode = 'confirm';

  modalTitle.textContent = String(data.title ?? 'Confirmar');
  modalText.textContent = String(data.text ?? '¿Estás seguro?');
  promptWrap.classList.add('hidden');

  const yes = String(data.yes ?? 'Sí');
  const no  = String(data.no ?? 'No');
  const danger = data.danger === true;

  modalActions.innerHTML = `
    <button class="btn ghost" id="btnNo">${esc(no)}</button>
    <button class="btn ${danger ? 'danger':''}" id="btnYes">${esc(yes)}</button>
  `;

  modalWrap.classList.remove('hidden');

  document.getElementById('btnNo').onclick = () => closeModal(false);
  document.getElementById('btnYes').onclick = () => closeModal(true);

  // key handling
  setTimeout(() => {
    document.getElementById('btnYes')?.focus();
  }, 0);
}

function openPrompt(reqId, data){
  activeReq = reqId;
  activeMode = 'prompt';

  modalTitle.textContent = String(data.title ?? 'Ingresar');
  modalText.textContent = String(data.text ?? '');
  promptWrap.classList.remove('hidden');

  const maxLen = Number(data.maxLen || 64);
  const pattern = String(data.pattern || ''); // regex string
  const okLabel = String(data.ok ?? 'Aceptar');
  const cancel = String(data.cancel ?? 'Cancelar');

  promptInput.value = String(data.default ?? '');
  promptInput.placeholder = String(data.placeholder ?? 'Escribí...');
  promptInput.maxLength = (maxLen > 0 && maxLen <= 512) ? maxLen : 64;

  promptHint.textContent = pattern ? `Formato requerido: ${pattern}` : '';

  modalActions.innerHTML = `
    <button class="btn ghost" id="btnCancel">${esc(cancel)}</button>
    <button class="btn" id="btnOk">${esc(okLabel)}</button>
  `;

  modalWrap.classList.remove('hidden');

  const validate = () => {
    const v = String(promptInput.value ?? '');
    if(!pattern) return { ok:true, v };
    try{
      const re = new RegExp(pattern);
      return { ok: re.test(v), v };
    }catch{
      return { ok:true, v }; // si pattern inválido, no bloqueamos
    }
  };

  const submit = () => {
    const r = validate();
    if(!r.ok){
      promptHint.textContent = 'Valor inválido.';
      return;
    }
    closeModal(true, { value: r.v });
  };

  document.getElementById('btnCancel').onclick = () => closeModal(false);
  document.getElementById('btnOk').onclick = submit;

  promptInput.onkeydown = (e) => {
    if(e.key === 'Enter'){ e.preventDefault(); submit(); }
  };

  setTimeout(() => promptInput.focus(), 0);
}

modalX.addEventListener('click', () => closeModal(false));

window.addEventListener('keydown', (e) => {
  if(modalWrap.classList.contains('hidden')) return;
  if(e.key === 'Escape'){
    e.preventDefault();
    closeModal(false);
  }
});

/* ---------------- NUI messages ---------------- */
window.addEventListener('message', (event) => {
  const m = event.data || {};
  if(m.type === 'uikit:notify'){
    addToast(m.data || {});
    return;
  }
  if(m.type === 'uikit:progress'){
    setProgress(m.data || {});
    return;
  }
  if(m.type === 'uikit:confirm'){
    openConfirm(m.reqId, m.data || {});
    return;
  }
  if(m.type === 'uikit:prompt'){
    openPrompt(m.reqId, m.data || {});
    return;
  }
});
