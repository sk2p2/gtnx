async function loadFragment(path){
  const res = await fetch(path);
  if(!res.ok) throw new Error('Failed load: ' + path);
  return await res.text();
}

async function mount(){
  const hudHtml = await loadFragment('pages/hud.html');
  const notifyHtml = await loadFragment('pages/notifications.html');

  document.getElementById('hudMount').innerHTML = hudHtml;
  document.getElementById('notifyMount').innerHTML = notifyHtml;

  // load css
  const hudCss = document.createElement('link');
  hudCss.rel = 'stylesheet';
  hudCss.href = 'pages/hud.css';
  document.head.appendChild(hudCss);

  const nCss = document.createElement('link');
  nCss.rel = 'stylesheet';
  nCss.href = 'pages/notifications.css';
  document.head.appendChild(nCss);

  // load js
  const hudJs = document.createElement('script');
  hudJs.src = 'pages/hud.js';
  document.body.appendChild(hudJs);

  const nJs = document.createElement('script');
  nJs.src = 'pages/notifications.js';
  document.body.appendChild(nJs);
}

mount().catch(console.error);
