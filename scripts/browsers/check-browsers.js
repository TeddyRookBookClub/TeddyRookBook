#!/usr/bin/env node
/* Open a set of pages in several browser engines and compare what they draw.

     node scripts/browsers/check-browsers.js public [--out browser-report] [--browsers chromium,firefox,webkit] [--pages file]

   Chromium is the engine of Chrome, Edge and Brave; Firefox has its own; WebKit is Safari's. Each page is opened at a
   computer width (1280) and a phone width (390) in each engine. For each view the script records:
     - errors the page reported (script errors and missing files of this site; not the market data, which is fetched
       only for a deploy);
     - sideways overflow (the page is wider than the window);
     - math: how many formulas there are, how many were drawn with no size (not shown at all), and how many overlap the
       words next to them (a formula drawn on top of, or swallowing, its neighbor);
     - a screenshot of the top of the page, and one of the first practice problem if there is one.
   A probe is added to one page: a known practice question, to compare its exact layout between engines.

   Output: <out>/report.md (a table, also printed), <out>/result.json, and <out>/shots/<page>--<engine>-<width>.png.
   It never fails the build: it exits 0 and reports. Needs Playwright (the workflow installs it):
     npm install --no-save playwright && npx playwright install --with-deps chromium firefox webkit
   Used by .github/workflows/browsers.yml. */
'use strict';
const fs = require('fs'), path = require('path'), http = require('http');
const args = process.argv.slice(2); const root = path.resolve(args[0] || 'public');
function opt(name, dflt) { const i = args.indexOf('--' + name); return i >= 0 && args[i + 1] ? args[i + 1] : dflt; }
const OUT = path.resolve(opt('out', 'browser-report')), WANT = opt('browsers', 'chromium,firefox,webkit').split(',').map(s => s.trim()).filter(Boolean);
const PAGES = fs.readFileSync(opt('pages', path.join(__dirname, 'pages.txt')), 'utf8').split('\n').map(s => s.trim()).filter(s => s && s[0] !== '#');
const VIEWS = [['computer', 1280, 900], ['phone', 390, 800]];
const TYPES = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.css': 'text/css; charset=utf-8', '.json': 'application/json', '.svg': 'image/svg+xml', '.png': 'image/png', '.jpg': 'image/jpeg', '.webp': 'image/webp', '.woff2': 'font/woff2', '.woff': 'font/woff', '.txt': 'text/plain; charset=utf-8', '.xml': 'application/xml', '.ico': 'image/x-icon', '.mp3': 'audio/mpeg', '.wasm': 'application/wasm', '.pdf': 'application/pdf' };
const PROBE_PAGE = '/math/algebra-2/polynomial-identities/';
const PROBE = 'Use $(a + b)^{2} = a^{2} + 2ab + b^{2}$ to find $53^{2}$ without a calculator.';

function serve() {
  const srv = http.createServer((req, res) => {
    let p = decodeURIComponent(req.url.split('?')[0].split('#')[0]); let f = path.join(root, p);
    if (!f.startsWith(root)) { res.writeHead(403); return res.end(); }
    try { if (fs.statSync(f).isDirectory()) f = path.join(f, 'index.html'); } catch (e) { }
    fs.readFile(f, (err, buf) => { if (err) { res.writeHead(404); return res.end('not found'); } res.writeHead(200, { 'Content-Type': TYPES[path.extname(f).toLowerCase()] || 'application/octet-stream' }); res.end(buf); });
  });
  return new Promise(r => srv.listen(0, '127.0.0.1', () => r(srv)));
}

/* runs in the page */
function measure(probe) {
  const out = { math: 0, zero: 0, overlap: 0, overlapAt: [], wide: 0, probe: null };
  const de = document.documentElement; out.wide = Math.max(0, de.scrollWidth - de.clientWidth);
  function check(el) {
    const r = el.getBoundingClientRect(); if (!el.offsetParent && r.width === 0 && r.height === 0) return; // hidden with its section
    out.math++;
    if (r.width < 1 || r.height < 1) { out.zero++; return; }
    let n = el.nextSibling; while (n && n.nodeType === 3 && !n.nodeValue.trim()) n = n.nextSibling;
    if (!n || n.nodeType !== 3) return;
    const rg = document.createRange(), t = n.nodeValue, i = t.search(/\S/); if (i < 0) return; rg.setStart(n, i); rg.setEnd(n, Math.min(t.length, i + 1));
    const c = rg.getBoundingClientRect(); if (!c.width) return;
    const boxes = el.getClientRects(), k = boxes.length ? boxes[boxes.length - 1] : r;   // a long formula wraps: compare with its last line
    const sameLine = c.top < k.bottom - 2 && c.bottom > k.top + 2;
    if (sameLine && c.left < k.right - 3 && c.right > k.left + 3) { out.overlap++; if (out.overlapAt.length < 3) out.overlapAt.push((el.getAttribute('data-tex') || '').slice(0, 50)); }
  }
  [].slice.call(document.querySelectorAll('.ml-m, .ml-md')).slice(0, 400).forEach(check);
  if (probe && window.MathLadder && window.MathLadder.html) {
    const d = document.createElement('div'); d.id = 'trb-probe'; d.style.cssText = 'font-size:20px;padding:16px;max-width:640px;background:#fff;color:#111;position:relative;z-index:99999';
    d.innerHTML = window.MathLadder.html(probe); document.body.insertBefore(d, document.body.firstChild); window.scrollTo(0, 0);
    const ms = d.querySelectorAll('.ml-m'), words = [];
    const w = document.createTreeWalker(d, NodeFilter.SHOW_TEXT); let n;
    while ((n = w.nextNode())) { if (n.parentNode.closest && n.parentNode.closest('math')) continue; const s = n.nodeValue.trim(); if (!s) continue; const rg = document.createRange(); rg.selectNodeContents(n); const c = rg.getBoundingClientRect(); words.push({ s: s.slice(0, 24), x: Math.round(c.left), w: Math.round(c.width) }); }
    out.probe = { text: (d.innerText || '').replace(/\s+/g, ' ').trim().slice(0, 160), math: [].map.call(ms, m => { const r = m.getBoundingClientRect(); return { x: Math.round(r.left), w: Math.round(r.width), h: Math.round(r.height) }; }), words: words, height: Math.round(d.getBoundingClientRect().height) };
  }
  return out;
}

(async () => {
  let pw; try { pw = require('playwright'); } catch (e) { console.log('Playwright is not installed: ' + e.message); process.exit(0); }
  fs.mkdirSync(path.join(OUT, 'shots'), { recursive: true });
  const srv = await serve(), base = 'http://127.0.0.1:' + srv.address().port, rows = [], notes = [];
  for (const name of WANT) {
    let b; try { b = await pw[name].launch(); } catch (e) { notes.push(name + ': could not start (' + String(e.message).split('\n')[0] + ')'); continue; }
    notes.push(name + ' ' + b.version());
    for (const [vn, w, h] of VIEWS) {
      const ctx = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: 1 });
      for (const pg of PAGES) {
        const page = await ctx.newPage(), errs = [];
        page.on('pageerror', e => errs.push(String(e.message).slice(0, 140)));
        page.on('console', m => { if (m.type() === 'error' && !/^Failed to load resource/.test(m.text())) errs.push(String(m.text()).slice(0, 140)); });
        page.on('requestfailed', r => { if (r.url().startsWith(base)) errs.push('failed: ' + r.url().slice(base.length, base.length + 90)); });
        page.on('response', r => { if (r.status() >= 400 && r.url().startsWith(base) && !/\/markets\/data\//.test(r.url())) errs.push(r.status() + ': ' + r.url().slice(base.length, base.length + 90)); });
        const slug = (pg.replace(/^\/|\/$/g, '').replace(/\//g, '_') || 'home') + '--' + name + '-' + vn;
        let m = null, fail = '';
        try {
          await page.goto(base + pg, { waitUntil: 'load', timeout: 60000 }); await page.waitForTimeout(1500);
          m = await page.evaluate(measure, pg === PROBE_PAGE ? PROBE : null);
          await page.screenshot({ path: path.join(OUT, 'shots', slug + '.png') });
          if (m.probe) await page.locator('#trb-probe').screenshot({ path: path.join(OUT, 'shots', 'probe--' + name + '-' + vn + '.png') });
        } catch (e) { fail = String(e.message).split('\n')[0].slice(0, 160); }
        rows.push({ page: pg, engine: name, view: vn, fail: fail, errors: Array.from(new Set(errs)).slice(0, 5), m: m });
        await page.close();
      }
      await ctx.close();
    }
    await b.close();
  }
  srv.close();
  // ---- report
  const L = ['# Browser check', '', 'Engines: ' + notes.join('; ') + '.', '', rows.length + ' views of ' + PAGES.length + ' pages.'];
  const bad = rows.filter(r => r.fail || r.errors.length || (r.m && (r.m.zero || r.m.overlap || r.m.wide > 2)));
  L.push('', bad.length ? '**' + bad.length + ' views need a look.**' : '**No problems found by the automatic checks.** Compare the screenshots for anything the checks cannot see.');
  if (bad.length) { L.push('', '| Page | Engine | View | Problem |', '|---|---|---|---|');
    bad.forEach(r => { const p = []; if (r.fail) p.push('did not load: ' + r.fail); if (r.m) { if (r.m.zero) p.push(r.m.zero + ' of ' + r.m.math + ' formulas not drawn'); if (r.m.overlap) p.push(r.m.overlap + ' formulas overlap the next word (' + r.m.overlapAt.join(' ; ') + ')'); if (r.m.wide > 2) p.push('page is ' + r.m.wide + 'px wider than the window'); } if (r.errors.length) p.push('errors: ' + r.errors.join(' / ')); L.push('| ' + r.page + ' | ' + r.engine + ' | ' + r.view + ' | ' + p.join('; ').replace(/\|/g, '\\|') + ' |'); }); }
  L.push('', '## Formulas per page', '', 'The count of formulas found, by engine (computer view). They should agree.', '', '| Page | ' + WANT.join(' | ') + ' |', '|---|' + WANT.map(() => '---').join('|') + '|');
  PAGES.forEach(pg => L.push('| ' + pg + ' | ' + WANT.map(n => { const r = rows.find(x => x.page === pg && x.engine === n && x.view === 'computer'); return r && r.m ? r.m.math : '–'; }).join(' | ') + ' |'));
  const pr = rows.filter(r => r.m && r.m.probe);
  if (pr.length) { L.push('', '## The probe question', '', '“' + PROBE.replace(/\$/g, '') + '” as each engine lays it out: the text it shows, then each piece as x-position:width.', '');
    pr.forEach(r => { const q = r.m.probe; L.push('- **' + r.engine + ', ' + r.view + '**: “' + q.text + '”. Formulas: ' + q.math.map(a => a.x + ':' + a.w + 'x' + a.h).join(', ') + '. Words: ' + q.words.map(a => '“' + a.s + '” ' + a.x + ':' + a.w).join(', ') + '. Height ' + q.height + '.'); }); }
  fs.writeFileSync(path.join(OUT, 'report.md'), L.join('\n') + '\n'); fs.writeFileSync(path.join(OUT, 'result.json'), JSON.stringify(rows, null, 1));
  console.log(L.join('\n'));
})().catch(e => { console.log('The browser check stopped: ' + (e && e.stack || e)); process.exit(0); });
