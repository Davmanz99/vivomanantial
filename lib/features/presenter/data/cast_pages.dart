// The pages the cast server hands out. Self-contained — no CDN, no fonts to
// fetch — because the network in a church hall is often a router with no
// internet behind it.
//
// Written for old browsers too: a Chromecast runs an old Chromium, which
// ignores newer CSS such as `inset` (the slide then shrank into a corner of
// the TV). Stick to properties from before ~2018.
//
// Every piece of text from the state is put on the page with `textContent`,
// never as HTML: comments come from anyone on the Wi-Fi.

const _sharedJs = r'''
// The app restarted (maybe updated): load the page again rather than keep
// running the old one.
var bootSeen = null;
function checkBoot(data) {
  var boot = JSON.parse(data).boot;
  if (bootSeen && boot && boot !== bootSeen) { location.reload(); return true; }
  bootSeen = boot;
  return false;
}
function post(url, body) {
  return fetch(url, {method: 'POST', headers: {'Content-Type': 'application/json'}, body: JSON.stringify(body)});
}
function iceDone(pc) {
  if (pc.iceGatheringState === 'complete') return Promise.resolve();
  return new Promise(resolve => {
    const t = setTimeout(resolve, 2500);
    pc.addEventListener('icegatheringstatechange', () => {
      if (pc.iceGatheringState === 'complete') { clearTimeout(t); resolve(); }
    });
  });
}
// Receives the operator's shared screen.
function makeViewer(video, onLive) {
  let pc = null, myId = null, wanted = false, lastJoin = 0;
  const local = ['localhost', '127.0.0.1', '[::1]'].includes(location.hostname);
  function close() { if (pc) { pc.close(); pc = null; } video.srcObject = null; onLive && onLive(false); }
  return {
    setId(id) { myId = id; lastJoin = 0; if (wanted) this.want(true); },
    want(on) {
      if (!on) { if (wanted) { wanted = false; close(); } return; }
      wanted = true;
      // Every state message repeats the mode; ask for the picture once, and
      // again only if no offer has come after a few seconds.
      if (pc || !myId || Date.now() - lastJoin < 5000) return;
      lastJoin = Date.now();
      post('/rtc', {type: 'join', from: myId});
    },
    async handle(m) {
      if (m.type === 'sender-ready' && wanted) { close(); lastJoin = 0; this.want(true); return; }
      if (m.type === 'stopped') { close(); return; }
      if (m.type !== 'offer' || m.to !== myId) return;
      if (pc) pc.close();
      pc = new RTCPeerConnection({iceServers: []});
      pc.ontrack = e => {
        video.srcObject = e.streams[0];
        // On the computer that is itself sharing, playing the sound back
        // would echo it — and feed it straight back into the capture.
        video.muted = local;
        video.play().catch(() => { video.muted = true; video.play().catch(() => {}); });
        onLive && onLive(true);
      };
      await pc.setRemoteDescription(m.sdp);
      await pc.setLocalDescription(await pc.createAnswer());
      await iceDone(pc);
      post('/rtc', {type: 'answer', from: myId, sdp: pc.localDescription});
    },
  };
}
''';

/// The projector / TV output: full screen, no chrome, no cursor.
const outputPageHtml = r'''<!DOCTYPE html>
<html lang="es"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Vivo Manantial · Pantalla</title>
<style>
  :root { --top:#101a3a; --bottom:#04060f; --text:#fff; --accent:#e8c46a;
          --serif: Georgia, 'Times New Roman', serif; --sans: 'Segoe UI', system-ui, sans-serif; }
  html,body { margin:0; height:100%; overflow:hidden; cursor:none; background:#000; }
  body { font-family: var(--serif); color: var(--text); }
  #bg { position:fixed; top:0; right:0; bottom:0; left:0; background: radial-gradient(ellipse at 50% 0%, var(--top) 0%, var(--bottom) 75%);
        transition: background .8s ease; }
  #bg::after { content:''; position:absolute; top:0; right:0; bottom:0; left:0;
        background: radial-gradient(ellipse at center, transparent 55%, rgba(0,0,0,.35) 100%); pointer-events:none; }
  body.light #bg::after { display:none; }
  .layer { position:fixed; top:0; right:0; bottom:0; left:0; display:flex; flex-direction:column; align-items:center; justify-content:center;
           /* Clear of the heading above (ends at 7.3vh) and the label below
              (starts at 6.4vh from the bottom): at 6vh / 9vh the words ran
              into both once a large size filled the box. */
           padding: 10.5vh 7vw 10.5vh; box-sizing:border-box; opacity:0; transition: opacity .45s ease; }
  .layer.on { opacity:1; }
  /* Room for what is laid over the bottom, so it never covers the words. */
  body.notice-on .layer { padding-bottom: 16vh; }
  body.comment-on .layer { padding-bottom: 27vh; }
  body.notice-on.comment-on .layer { padding-bottom: 37vh; }
  body.notice-on .label { bottom: 13vh; }
  .heading { font-family: var(--sans); font-size: 2.3vh; letter-spacing:.32em; text-transform:uppercase;
             color: var(--accent); opacity:.9; text-align:center; position:absolute; top:4.5vh; left:7vw; right:7vw;
             white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }
  .box { flex:1; width:100%; display:flex; align-items:center; justify-content:center; overflow:hidden; }
  .text { white-space:pre-line; text-align:center; line-height:1.28; font-weight:500;
          text-shadow: 0 2px 18px rgba(0,0,0,.45); max-width:100%; }
  /* A verse is one long line with no breaks of its own. An old TV browser
     sizes that box to its longest word or its whole line, and the text came
     out thin and tiny; a width of its own makes it wrap like a paragraph. */
  .text.prose { width:84vw; max-width:84vw; flex:none; box-sizing:border-box; }
  /* The QR card takes part of the width: wider than the box never fits, and
     the text would drop to the smallest size. */
  body.join-on .text.prose { width:76vw; max-width:76vw; }
  body.light .text { text-shadow:none; }
  body.sans .text { font-family: var(--sans); font-weight:600; }
  .label { font-family: var(--sans); font-size: 2.2vh; letter-spacing:.18em; text-transform:uppercase;
           color: var(--accent); opacity:.85; position:absolute; bottom:3.8vh; right:5vw; }
  .title-slide .text { font-size: min(9vh, 11vw) !important; max-width: 86vw; overflow-wrap: anywhere; font-weight:600; letter-spacing:.01em; }
  .title-slide .kicker { font-family: var(--sans); color:var(--accent); letter-spacing:.35em; text-transform:uppercase;
           font-size:2.4vh; margin-bottom:3vh; }
  .rule { width: 9vw; height: .45vh; background: var(--accent); border-radius: 1vh; margin: 3.5vh auto 0; opacity:.9; }
  #logo .name { font-size: 11vh; font-weight:600; letter-spacing:.01em; text-align:center; }
  #logo .sub { font-family: var(--sans); font-size: 2.8vh; letter-spacing:.4em; text-transform:uppercase;
               color:var(--accent); margin-top:3vh; text-align:center; }
  #video { position:fixed; top:0; right:0; bottom:0; left:0; width:100%; height:100%; object-fit:contain; background:#000;
           opacity:0; transition: opacity .4s ease; }
  #video.on { opacity:1; }
  #notice { position:fixed; left:0; right:0; bottom:0; transform: translateY(110%); transition: transform .5s cubic-bezier(.2,.8,.2,1);
            background: linear-gradient(90deg, rgba(0,0,0,.82), rgba(0,0,0,.62)); color:#fff;
            font-family: var(--sans); font-size: 3.6vh; padding: 2.4vh 5vw; border-top: .5vh solid var(--accent); }
  #notice.on { transform: translateY(0); }
  #comment { position:fixed; left:4vw; bottom: 5vh; max-width: 46vw; background: rgba(255,255,255,.96); color:#111;
             font-family: var(--sans); border-radius: 2vh; padding: 2.2vh 2.8vh; box-shadow: 0 1.5vh 5vh rgba(0,0,0,.35);
             opacity:0; transform: translateY(3vh); transition: all .45s ease; border-left: .8vh solid var(--accent); }
  #comment.on { opacity:1; transform:none; }
  body.notice-on #comment { bottom: 15vh; }
  #comment .who { font-size: 2.1vh; font-weight:700; letter-spacing:.08em; text-transform:uppercase; color:#555; margin-bottom:.8vh; }
  #comment .what { font-size: 3.4vh; line-height:1.3; }
  #join { position:fixed; right:3vw; bottom:4vh; width:17vh; background:#fff; color:#111; border-radius:1.6vh;
          padding:1.4vh; text-align:center; font-family: var(--sans); box-shadow: 0 1vh 4vh rgba(0,0,0,.4);
          opacity:0; transform: translateY(2vh); transition: all .45s ease; }
  #join.on { opacity:1; transform:none; }
  #join svg { width:100%; height:auto; display:block; }
  #join .cta { font-size:1.7vh; font-weight:700; margin-top:.8vh; line-height:1.2; }
  body.notice-on #join { bottom: 14vh; }
  body.join-on .label { right: 24vh; }
  #black { position:fixed; top:0; right:0; bottom:0; left:0; background:#000; opacity:0; transition: opacity .5s ease; pointer-events:none; }
  #black.on { opacity:1; }
</style></head>
<body>
<div id="bg"></div>
<div id="logo" class="layer"><div class="name"></div><div class="rule"></div><div class="sub"></div></div>
<div id="a" class="layer"></div><div id="b" class="layer"></div>
<video id="video" playsinline autoplay muted></video>
<div id="comment"><div class="who"></div><div class="what"></div></div>
<div id="join"><div class="code"></div><div class="cta">Escanea para comentar</div></div>
<div id="notice"></div>
<div id="black"></div>
<script>
''' +
    _sharedJs +
    r'''
const $ = id => document.getElementById(id);
const layers = [$('a'), $('b')];
let front = 0, lastKey = null, state = null;
const viewer = makeViewer($('video'), live => $('video').classList.toggle('on', live && state && state.mode === 'screen'));

function fit(box, el, maxVh) {
  // Largest size that fits, by bisection on the real layout.
  let lo = 1.6, hi = maxVh;
  for (let i = 0; i < 14; i++) {
    const mid = (lo + hi) / 2;
    el.style.fontSize = mid + 'vh';
    // With slack: a TV scaled to 150 % (a Chromecast) rounds the text half a
    // pixel wider than its box at every size, and an exact test then sent
    // every slide down to the smallest size.
    const fits = el.scrollHeight <= box.clientHeight + 2 &&
        el.scrollWidth <= el.offsetWidth + 2 &&
        el.offsetWidth <= box.clientWidth + 2;
    if (fits) lo = mid; else hi = mid;
  }
  el.style.fontSize = lo + 'vh';
}

function showSlide(slide, scale, showHeading) {
  const key = slide ? JSON.stringify(slide) + scale + showHeading + document.body.className : '';
  if (key === lastKey) return;
  lastKey = key;
  const next = layers[1 - front], prev = layers[front];
  next.innerHTML = '';
  next.className = 'layer';
  if (slide) {
    if (!slide.text) {
      next.classList.add('title-slide');
      const box = document.createElement('div'); box.className = 'box'; box.style.flexDirection = 'column';
      if (slide.label) { const k = document.createElement('div'); k.className = 'kicker'; k.textContent = slide.label; box.appendChild(k); }
      const t = document.createElement('div'); t.className = 'text'; t.textContent = slide.heading || ''; box.appendChild(t);
      const r = document.createElement('div'); r.className = 'rule'; box.appendChild(r);
      next.appendChild(box);
    } else {
      if (slide.heading && showHeading) { const h = document.createElement('div'); h.className = 'heading'; h.textContent = slide.heading; next.appendChild(h); }
      const box = document.createElement('div'); box.className = 'box';
      const t = document.createElement('div'); t.className = slide.text.indexOf('\n') < 0 ? 'text prose' : 'text'; t.textContent = slide.text;
      box.appendChild(t); next.appendChild(box);
      if (slide.label) { const l = document.createElement('div'); l.className = 'label'; l.textContent = slide.label; next.appendChild(l); }
      // A larger size also gives up side margin, so the slider keeps
      // growing the words after they have reached the edges of the box.
      var margin = 7 * Math.min(1, 1 / scale);
      next.style.paddingLeft = margin + 'vw';
      // Clear of the QR card in the corner when it is up.
      next.style.paddingRight = (document.body.classList.contains('join-on') ? Math.max(margin, 15) : margin) + 'vw';
      next.style.visibility = 'hidden'; next.style.opacity = '1';
      fit(box, t, 11 * scale);
      next.style.visibility = ''; next.style.opacity = '';
    }
  }
  requestAnimationFrame(() => { next.classList.add('on'); prev.classList.remove('on'); });
  front = 1 - front;
}

var joinUrl = null;
function showJoin(join) {
  $('join').classList.toggle('on', !!join);
  if (!join || join.url === joinUrl) return;
  joinUrl = join.url;
  // Drawn from the module rows the app sends: no QR library to fetch.
  var rows = join.qr, n = rows.length, q = 2, ns = 'http://www.w3.org/2000/svg';
  var svg = document.createElementNS(ns, 'svg');
  svg.setAttribute('viewBox', (-q) + ' ' + (-q) + ' ' + (n + 2 * q) + ' ' + (n + 2 * q));
  svg.setAttribute('shape-rendering', 'crispEdges');
  var d = '';
  for (var y = 0; y < n; y++) for (var x = 0; x < n; x++) if (rows[y].charAt(x) === '1') d += 'M' + x + ' ' + y + 'h1v1h-1z';
  var path = document.createElementNS(ns, 'path');
  path.setAttribute('d', d); path.setAttribute('fill', '#000');
  svg.appendChild(path);
  var holder = $('join').querySelector('.code'); holder.innerHTML = ''; holder.appendChild(svg);
}

function render(s) {
  state = s;
  const th = s.theme || {};
  const root = document.documentElement.style;
  root.setProperty('--top', th.top || '#101a3a');
  root.setProperty('--bottom', th.bottom || '#04060f');
  root.setProperty('--text', th.text || '#fff');
  root.setProperty('--accent', th.accent || '#e8c46a');
  document.body.classList.toggle('sans', th.serif === false);
  document.body.classList.toggle('light', th.light === true);

  const mode = s.mode || 'live';
  // "Corte" in the console: changes land at once, as a cut in OBS.
  const speed = s.fade === false ? '0s' : '';
  for (const el of [...layers, $('logo'), $('black')]) el.style.transitionDuration = speed;
  $('black').classList.toggle('on', mode === 'black');
  const logo = mode === 'logo';
  $('logo').querySelector('.name').textContent = (s.logo && s.logo.title) || '';
  $('logo').querySelector('.sub').textContent = (s.logo && s.logo.subtitle) || '';
  $('logo').classList.toggle('on', logo);
  const overlays = mode !== 'black' && mode !== 'screen';
  document.body.classList.toggle('notice-on', !!s.notice && overlays);
  document.body.classList.toggle('comment-on', !!s.comment && overlays);
  document.body.classList.toggle('join-on', !!s.join && overlays);
  showJoin(s.join && overlays ? s.join : null);
  showSlide(mode === 'live' ? s.slide : null, s.scale || 1, s.showHeading !== false);

  const screen = mode === 'screen';
  viewer.want(screen);
  if (!screen) $('video').classList.remove('on'); else if ($('video').srcObject) $('video').classList.add('on');

  const notice = s.notice || '';
  $('notice').textContent = notice;
  $('notice').classList.toggle('on', !!notice && mode !== 'black');

  const c = s.comment;
  if (c) { $('comment').querySelector('.who').textContent = c.name; $('comment').querySelector('.what').textContent = c.text; }
  $('comment').classList.toggle('on', !!c && mode !== 'black');
}

const es = new EventSource('/eventos?rol=pantalla');
es.addEventListener('hola', e => { if (!checkBoot(e.data)) viewer.setId(JSON.parse(e.data).id); });
es.addEventListener('estado', e => { try { const s = JSON.parse(e.data); if (s.mode) render(s); } catch (_) {} });
es.addEventListener('rtc', e => viewer.handle(JSON.parse(e.data)));
addEventListener('resize', () => { lastKey = null; if (state) render(state); });
document.addEventListener('dblclick', () => {
  if (!document.fullscreenElement) document.documentElement.requestFullscreen().catch(() => {});
});
</script></body></html>''';

/// What the phones in the room open from the QR: the current text, large,
/// and a box to write to whoever is running the screens.
const followPageHtml = r'''<!DOCTYPE html>
<html lang="es"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<meta name="theme-color" content="#0b1023">
<title>Vivo Manantial · En vivo</title>
<style>
  * { box-sizing:border-box; }
  body { margin:0; font-family: 'Segoe UI', system-ui, -apple-system, Roboto, sans-serif; background:#0b1023; color:#eef1ff; }
  header { padding: 18px 20px 8px; display:flex; align-items:center; gap:10px; }
  .dot { width:10px; height:10px; border-radius:50%; background:#ef4444; box-shadow:0 0 0 4px rgba(239,68,68,.25); }
  .dot.off { background:#6b7280; box-shadow:none; }
  header h1 { font-size:15px; letter-spacing:.14em; text-transform:uppercase; margin:0; font-weight:600; opacity:.85; }
  main { padding: 6px 16px 24px; max-width: 680px; margin: 0 auto; }
  .card { background: linear-gradient(160deg,#18214a,#0f1530); border-radius: 22px; padding: 22px 22px 26px; min-height: 42vh;
          box-shadow: 0 12px 40px rgba(0,0,0,.35); }
  .heading { color:#e8c46a; font-size:12px; letter-spacing:.2em; text-transform:uppercase; margin-bottom:14px; }
  .text { font-family: Georgia, 'Times New Roman', serif; font-size: 24px; line-height: 1.45; white-space: pre-line; }
  .label { margin-top:16px; color:#9fb0e8; font-size:13px; letter-spacing:.12em; text-transform:uppercase; }
  .muted { color:#8b95c4; font-style: italic; font-family: inherit; font-size:18px; }
  video { width:100%; border-radius:16px; background:#000; margin-top:6px; display:none; }
  button { font: inherit; border:0; border-radius: 14px; padding: 14px 18px; font-weight:600; cursor:pointer; }
  .primary { background:#e8c46a; color:#1b1404; width:100%; margin-top:10px; }
  .ghost { background: rgba(255,255,255,.08); color:#eef1ff; margin-top:12px; width:100%; }
  form { margin-top: 22px; background: rgba(255,255,255,.05); border-radius: 20px; padding: 18px; }
  form h2 { margin: 0 0 12px; font-size: 16px; }
  input, textarea { width:100%; font: inherit; color:#eef1ff; background: rgba(0,0,0,.25); border: 1px solid rgba(255,255,255,.14);
                    border-radius: 12px; padding: 12px 14px; margin-bottom: 10px; }
  textarea { min-height: 90px; resize: vertical; }
  .status { min-height: 20px; font-size: 14px; color:#9fe3b5; margin-top:8px; }
  .status.err { color:#fca5a5; }
</style></head>
<body>
<header><div id="dot" class="dot off"></div><h1>En vivo</h1></header>
<main>
  <div class="card" id="card">
    <div class="heading" id="heading"></div>
    <div class="text" id="text"><span class="muted">Conectando…</span></div>
    <div class="label" id="label"></div>
    <video id="video" playsinline controls></video>
    <button class="ghost" id="watch" style="display:none">Ver la pantalla compartida</button>
  </div>
  <form id="form">
    <h2>Escribe un comentario o petición</h2>
    <input id="name" maxlength="40" placeholder="Tu nombre (opcional)" autocomplete="name">
    <textarea id="msg" maxlength="280" placeholder="Tu mensaje llega a quien maneja la pantalla" required></textarea>
    <button class="primary" type="submit">Enviar</button>
    <div class="status" id="status"></div>
  </form>
</main>
<script>
''' +
    _sharedJs +
    r'''
const $ = id => document.getElementById(id);
let watching = false, mode = null;
const viewer = makeViewer($('video'), live => { $('video').style.display = live ? 'block' : 'none'; });
$('name').value = localStorage.getItem('vm-name') || '';
$('watch').onclick = () => { watching = true; $('watch').style.display = 'none'; viewer.want(true); };

function render(s) {
  mode = s.mode;
  const slide = s.mode === 'live' ? s.slide : null;
  $('heading').textContent = slide ? (slide.text ? (slide.heading || '') : (slide.label || '')) : '';
  $('label').textContent = slide && slide.text ? (slide.label || '') : '';
  const t = $('text'); t.innerHTML = '';
  if (slide) { t.textContent = slide.text || slide.heading || ''; }
  else {
    const m = document.createElement('span'); m.className = 'muted';
    m.textContent = s.mode === 'screen' ? 'Se está compartiendo la pantalla.' : 'En un momento continuamos…';
    t.appendChild(m);
  }
  const screen = s.mode === 'screen';
  $('watch').style.display = screen && !watching ? 'block' : 'none';
  if (!screen) { watching = false; viewer.want(false); }
}

const es = new EventSource('/eventos?rol=seguir');
es.onopen = () => $('dot').classList.remove('off');
es.onerror = () => $('dot').classList.add('off');
es.addEventListener('hola', e => { if (!checkBoot(e.data)) viewer.setId(JSON.parse(e.data).id); });
es.addEventListener('estado', e => { try { const s = JSON.parse(e.data); if (s.mode) render(s); } catch (_) {} });
es.addEventListener('rtc', e => viewer.handle(JSON.parse(e.data)));

$('form').onsubmit = async ev => {
  ev.preventDefault();
  const st = $('status');
  const nombre = $('name').value.trim(), texto = $('msg').value.trim();
  if (!texto) return;
  localStorage.setItem('vm-name', nombre);
  try {
    const r = await post('/comentario', {nombre, texto});
    if (r.status === 429) { st.className = 'status err'; st.textContent = 'Espera unos segundos antes de enviar otro.'; return; }
    if (!r.ok) throw 0;
    $('msg').value = ''; st.className = 'status'; st.textContent = '¡Enviado! Gracias.';
    setTimeout(() => { st.textContent = ''; }, 4000);
  } catch (_) { st.className = 'status err'; st.textContent = 'No se pudo enviar. ¿Sigues en la misma red Wi-Fi?'; }
};
</script></body></html>''';

/// The small window that captures the operator's screen and streams it to
/// every screen. Opened only on this computer.
const senderPageHtml = r'''<!DOCTYPE html>
<html lang="es"><head><meta charset="utf-8">
<title>Compartir pantalla · Vivo Manantial</title>
<style>
  body { margin:0; font-family:'Segoe UI', system-ui, sans-serif; background:#0f1428; color:#eef1ff; padding: 22px; }
  h1 { font-size: 20px; margin: 0 0 6px; }
  p { color:#aab3da; font-size: 14px; line-height:1.5; margin: 0 0 14px; }
  video { width:100%; aspect-ratio: 16/9; background:#000; border-radius: 12px; display:block; }
  button { font: inherit; font-weight:600; border:0; border-radius: 12px; padding: 12px 18px; cursor:pointer; margin-top: 14px; width:100%; }
  #start { background:#e8c46a; color:#1b1404; }
  #stop { background:#ef4444; color:#fff; display:none; }
  .info { margin-top: 12px; font-size: 13px; color:#9fe3b5; min-height: 18px; }
  .err { color:#fca5a5; }
</style></head>
<body>
  <h1>Compartir pantalla</h1>
  <p>Elige una ventana (PowerPoint, un vídeo, el navegador) o una pantalla entera. No compartas la pantalla del proyector: se vería a sí misma.</p>
  <video id="preview" autoplay muted playsinline></video>
  <button id="start">Elegir qué compartir</button>
  <button id="stop">Dejar de compartir</button>
  <div class="info" id="info"></div>
<script>
''' +
    _sharedJs +
    r'''
const $ = id => document.getElementById(id);
let stream = null;
const peers = {};

function info(t, err) { $('info').textContent = t; $('info').className = 'info' + (err ? ' err' : ''); }
function count() { info(stream ? 'Transmitiendo a ' + Object.keys(peers).length + ' pantalla(s).' : ''); }

async function offerTo(id) {
  if (!stream) return;
  if (peers[id]) peers[id].close();
  const pc = new RTCPeerConnection({iceServers: []});
  peers[id] = pc;
  pc.onconnectionstatechange = () => {
    if (['failed', 'closed', 'disconnected'].includes(pc.connectionState) && peers[id] === pc) { delete peers[id]; count(); }
  };
  stream.getTracks().forEach(t => pc.addTrack(t, stream));
  for (const s of pc.getSenders()) {
    if (s.track && s.track.kind === 'video') {
      const p = s.getParameters(); p.encodings = p.encodings && p.encodings.length ? p.encodings : [{}];
      p.encodings[0].maxBitrate = 8000000; p.degradationPreference = 'maintain-resolution';
      s.setParameters(p).catch(() => {});
    }
  }
  await pc.setLocalDescription(await pc.createOffer());
  await iceDone(pc);
  await post('/rtc', {type: 'offer', to: id, sdp: pc.localDescription});
  count();
}

async function start() {
  try {
    stream = await navigator.mediaDevices.getDisplayMedia({
      video: {frameRate: {ideal: 30}, width: {ideal: 1920}, height: {ideal: 1080}},
      audio: true,
    });
  } catch (e) { info('No se eligió nada para compartir.', true); return; }
  $('preview').srcObject = stream;
  stream.getVideoTracks()[0].addEventListener('ended', stop);
  $('start').style.display = 'none'; $('stop').style.display = 'block';
  await post('/rtc', {type: 'started'});
  count();
}

function stop() {
  if (stream) stream.getTracks().forEach(t => t.stop());
  stream = null; $('preview').srcObject = null;
  for (const id in peers) { peers[id].close(); delete peers[id]; }
  $('start').style.display = 'block'; $('stop').style.display = 'none';
  post('/rtc', {type: 'stopped'});
  info('Se dejó de compartir.');
}

$('start').onclick = start;
$('stop').onclick = stop;
addEventListener('beforeunload', () => {
  if (stream) navigator.sendBeacon('/rtc', new Blob([JSON.stringify({type: 'stopped'})], {type: 'application/json'}));
});

const es = new EventSource('/eventos?rol=emisor');
es.addEventListener('rtc', async e => {
  const m = JSON.parse(e.data);
  if (m.type === 'join' && m.from) offerTo(m.from);
  if (m.type === 'answer' && peers[m.from]) {
    try { await peers[m.from].setRemoteDescription(m.sdp); } catch (_) {}
  }
});
</script></body></html>''';
