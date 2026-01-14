const wrap = document.getElementById('notifyWrap');

function esc(str) {
  return String(str ?? '').replace(/[&<>"']/g, s => ({
    '&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'
  }[s]));
}

function timeNow(){
  const d = new Date();
  const hh = String(d.getHours()).padStart(2,'0');
  const mm = String(d.getMinutes()).padStart(2,'0');
  return `${hh}:${mm}`;
}

function pushNotify(opts){
  opts = opts || {};
  const type = (opts.type || 'info').toLowerCase();
  const title = opts.title || 'GTNX';
  const text = opts.text || '';
  const ms = Math.max(800, Math.min(12000, Number(opts.ms || 2500)));

  const el = document.createElement('div');
  el.className = `toast ${esc(type)}`;
  el.innerHTML = `
    <div class="toastTop">
      <div class="toastTitle">${esc(title)}</div>
      <div class="toastTime">${esc(timeNow())}</div>
    </div>
    <div class="toastText">${esc(text)}</div>
    <div class="toastBar"><div class="toastBarFill"></div></div>
  `;

  wrap.appendChild(el);

  // progress bar
  const fill = el.querySelector('.toastBarFill');
  fill.style.transition = `transform ${ms}ms linear`;
  requestAnimationFrame(() => {
    fill.style.transform = 'scaleX(0)';
  });

  setTimeout(() => {
    try { el.remove(); } catch(e) {}
  }, ms + 80);
}

window.addEventListener('message', (event) => {
  const m = event.data || {};
  if(m.type === 'notify:push'){
    pushNotify(m.data || {});
  }
});
