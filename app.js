const $ = (id) => document.getElementById(id);

// ---------- Installation ----------
const card = $('install');
const text = $('install-text');
const steps = $('install-steps');
const btn = $('install-btn');
let deferredPrompt = null;

const isStandalone = () =>
  matchMedia('(display-mode: standalone)').matches || navigator.standalone === true;
const ua = navigator.userAgent;
const isIOS = /iPad|iPhone|iPod/.test(ua) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
const isMacSafari = !isIOS && /Macintosh/.test(ua) && /Safari/.test(ua) && !/Chrome|Chromium|Edg/.test(ua);

function showSteps(list) {
  steps.replaceChildren(...list.map((s) => Object.assign(document.createElement('li'), { textContent: s })));
  steps.hidden = false;
}

function renderInstall() {
  btn.hidden = true;
  steps.hidden = true;
  card.classList.remove('done');

  if (isStandalone()) {
    card.classList.add('done');
    text.textContent = 'Die App ist installiert und läuft im eigenen Fenster.';
  } else if (deferredPrompt) {
    text.textContent = 'Leg die App auf deinen Startbildschirm. Sie startet dann ohne Browserleiste und läuft auch offline.';
    btn.hidden = false;
  } else if (isIOS) {
    text.textContent = 'Auf iPhone und iPad installierst du die App über das Teilen-Menü:';
    showSteps(['Tippe auf „Teilen“.', 'Wähle „Zum Home-Bildschirm“.', 'Bestätige mit „Hinzufügen“.']);
  } else if (isMacSafari) {
    text.textContent = 'In Safari installierst du die App über das Menü:';
    showSteps(['Öffne „Ablage“ oder das Teilen-Menü.', 'Wähle „Zum Dock hinzufügen“.']);
  } else if (!window.isSecureContext) {
    text.textContent = 'Die Installation braucht HTTPS. Öffne die App über eine https-Adresse.';
  } else {
    text.textContent = 'Dein Browser bietet hier keinen Installieren-Knopf an. Schau im Browsermenü nach „App installieren“ oder „Zum Startbildschirm hinzufügen“.';
  }
}

window.addEventListener('beforeinstallprompt', (event) => {
  event.preventDefault();
  deferredPrompt = event;
  renderInstall();
});

btn.addEventListener('click', async () => {
  if (!deferredPrompt) return;
  deferredPrompt.prompt();
  await deferredPrompt.userChoice;
  deferredPrompt = null;
  renderInstall();
});

window.addEventListener('appinstalled', () => {
  deferredPrompt = null;
  card.classList.add('done');
  btn.hidden = true;
  steps.hidden = true;
  text.textContent = 'Installiert. Du findest die App jetzt auf deinem Startbildschirm.';
});

matchMedia('(display-mode: standalone)').addEventListener('change', renderInstall);
renderInstall();

// ---------- Online-Status ----------
const net = $('net');
function renderNet() {
  net.textContent = navigator.onLine ? 'Online' : 'Offline';
  net.classList.toggle('off', !navigator.onLine);
}
addEventListener('online', renderNet);
addEventListener('offline', renderNet);
renderNet();

// ---------- Notizen ----------
const KEY = 'test-app-notes';
const list = $('notes');
const empty = $('empty');
let notes = [];
try { notes = JSON.parse(localStorage.getItem(KEY)) || []; } catch { notes = []; }

function renderNotes() {
  list.replaceChildren(...notes.map((note) => {
    const li = document.createElement('li');
    const span = Object.assign(document.createElement('span'), { textContent: note.text });
    const del = Object.assign(document.createElement('button'), { type: 'button', textContent: '✕' });
    del.setAttribute('aria-label', `Notiz löschen: ${note.text}`);
    del.addEventListener('click', () => {
      notes = notes.filter((n) => n.id !== note.id);
      save();
    });
    li.append(span, del);
    return li;
  }));
  empty.hidden = notes.length > 0;
}

function save() {
  localStorage.setItem(KEY, JSON.stringify(notes));
  renderNotes();
}

$('note-form').addEventListener('submit', (event) => {
  event.preventDefault();
  const input = $('note-input');
  const value = input.value.trim();
  if (!value) return;
  notes.unshift({ id: Date.now(), text: value });
  input.value = '';
  save();
});
renderNotes();

// ---------- Service Worker ----------
if ('serviceWorker' in navigator) {
  const toast = $('update');
  let waiting = null;
  const offer = (worker) => { waiting = worker; toast.hidden = false; };

  navigator.serviceWorker.register('sw.js').then((reg) => {
    if (reg.waiting && navigator.serviceWorker.controller) offer(reg.waiting);
    reg.addEventListener('updatefound', () => {
      const worker = reg.installing;
      worker.addEventListener('statechange', () => {
        if (worker.state === 'installed' && navigator.serviceWorker.controller) offer(worker);
      });
    });
  });

  $('update-btn').addEventListener('click', () => waiting && waiting.postMessage('skipWaiting'));

  let reloaded = false;
  const hadController = !!navigator.serviceWorker.controller;
  navigator.serviceWorker.addEventListener('controllerchange', () => {
    if (!hadController || reloaded) return;
    reloaded = true;
    location.reload();
  });
}
