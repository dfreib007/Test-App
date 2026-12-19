#!/usr/bin/env node
/* Prüft alle Tests aus docs/tests.json mit der Auswertung der Web-App selbst:
   node scripts/check_tests.js
   Braucht Playwright. Endet mit Fehlercode 1, wenn etwas nicht passt. */
const http = require('http'), fs = require('fs'), path = require('path');
const { chromium } = require('playwright');
const root = path.join(__dirname, '..', 'docs');
const types = { '.html': 'text/html', '.json': 'application/json', '.png': 'image/png', '.svg': 'image/svg+xml', '.js': 'text/javascript', '.webmanifest': 'application/manifest+json' };
const server = http.createServer((req, res) => {
  const file = path.join(root, decodeURIComponent(req.url.split('?')[0]).replace(/^\/$/, '/index.html'));
  if (!file.startsWith(root) || req.url.startsWith('/cloud.json') || !fs.existsSync(file)) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream' }); res.end(fs.readFileSync(file));
});
server.listen(0, async () => {
  const browser = await chromium.launch(), page = await browser.newPage();
  const jsErrors = []; page.on('pageerror', (e) => jsErrors.push(String(e)));
  await page.goto('http://localhost:' + server.address().port + '/'); await page.waitForSelector('.hero');
  const list = JSON.parse(fs.readFileSync(path.join(root, 'tests.json'), 'utf8'));
  let failed = false;
  const ids = list.tests.map((t) => t.id);
  if (new Set(ids).size !== ids.length) { console.log('FEHLER tests.json: doppelte id'); failed = true; }
  if (!ids.includes(list.default)) { console.log('FEHLER tests.json: default zeigt auf keinen Test'); failed = true; }
  for (const entry of list.tests) {
    const bad = [];
    if (!/^[a-z0-9-]{1,40}$/.test(entry.id)) bad.push('id nur Kleinbuchstaben, Ziffern und Bindestrich');
    for (const k of ['subject', 'title', 'file']) if (!entry[k]) bad.push('tests.json: ' + k + ' fehlt');
    const r = await page.evaluate(async (id) => {
      const bad = [];
      try { await loadTest(id); } catch (e) { return { bad: ['Datei lässt sich nicht laden: ' + e.message] }; }
      const qs = catalog.questions, seen = new Set(), topics = new Set(catalog.topics.map((t) => t.id)), slotPoints = {};
      for (const q of qs) {
        if (seen.has(q.id)) bad.push(q.id + ': id doppelt'); seen.add(q.id);
        if (!topics.has(q.topic)) bad.push(q.id + ': Thema ' + q.topic + ' gibt es nicht');
        if (!q.prompt) bad.push(q.id + ': prompt fehlt');
        if (q.type === 'free_text' && !q.sampleAnswer) bad.push(q.id + ': sampleAnswer fehlt');
        if (q.slot) { if (q.slot in slotPoints && slotPoints[q.slot].points !== q.points) bad.push(q.id + ': andere Punkte als die übrigen Varianten von ' + q.slot); slotPoints[q.slot] = q; }
        try {
          const model = Core.modelAnswer(q), full = Core.grade(q, model), none = Core.grade(q, null);
          if (full.earned !== q.points) bad.push(q.id + ': Musterlösung bringt ' + full.earned + ' von ' + q.points);
          if (none.earned !== 0) bad.push(q.id + ': leere Antwort bringt ' + none.earned);
          const w = widget(q, makeInstance(q), () => {}); document.body.append(w); w.remove();
          const rv = review(q, model); document.body.append(rv); rv.remove();
        } catch (e) { bad.push(q.id + ': ' + e.message); }
      }
      for (const t of catalog.topics) if (!qs.some((q) => q.topic === t.id)) bad.push('Thema ' + t.id + ' hat keine Fragen');
      const slots = Object.values(slotPoints), regular = slots.filter((q) => !q.bonus).reduce((s, q) => s + q.points, 0), bonus = slots.filter((q) => q.bonus).reduce((s, q) => s + q.points, 0);
      if (regular !== catalog.totalPoints) bad.push('totalPoints ' + catalog.totalPoints + ', die Aufgaben ergeben ' + regular);
      if (bonus !== (catalog.bonusPoints || 0)) bad.push('bonusPoints ' + (catalog.bonusPoints || 0) + ', die Zusatzaufgaben ergeben ' + bonus);
      if (!slots.length) bad.push('keine Aufgabe hat einen slot, der Probetest wäre leer');
      return { bad, n: qs.length, slots: slots.length, points: regular, fileId: catalog.id };
    }, entry.id);
    bad.push(...r.bad);
    console.log((bad.length ? 'FEHLER ' : 'OK     ') + entry.id + (r.n ? ` — ${r.n} Fragen, ${r.slots} Aufgaben im Probetest, ${r.points} Punkte` : ''));
    bad.slice(0, 40).forEach((b) => console.log('   ' + b));
    if (bad.length) failed = true;
  }
  if (jsErrors.length) { console.log('JS-Fehler:', jsErrors); failed = true; }
  await browser.close(); server.close(); process.exit(failed ? 1 : 0);
});
