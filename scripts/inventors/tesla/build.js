// Builds data/tesla/course.json for /inventors/tesla-experiments/ from the course's source files in src/.
//   node scripts/inventors/tesla/build.js
// src/data-a.js, data-b.js, data-c.js: sources, units, the 35 entries, myths and books. src/labs-text.js: text for the three labs.
// src/art.js: the line drawings, made in code; they are turned into SVG here so the pages need no script to show them.
const vm = require('vm'), fs = require('fs'), path = require('path');
const ROOT = path.join(__dirname, '../../..'), BASE = '/inventors/tesla-experiments/';
const ctx = {}; ctx.window = ctx; vm.createContext(ctx);
for (const f of ['data-a.js', 'data-b.js', 'data-c.js', 'labs-text.js', 'art.js']) vm.runInContext(fs.readFileSync(path.join(__dirname, 'src', f), 'utf8'), ctx);
const TC = ctx.TC, art = ctx.TCart;
const SLUG = { park: 'first-motor', arc: 'arc-lamps', thermo: 'heat-motors', motor: 'induction-motor', egg: 'egg-of-columbus', niagara: 'niagara', unipolar: 'unipolar-dynamo', alternator: 'high-frequency-alternators', coil: 'tesla-coil', bifilar: 'bifilar-coil', lamps: 'wireless-lamps', button: 'carbon-button-lamp', body: 'current-through-the-body', photo: 'phosphorescent-photographs', oscillator: 'mechanical-oscillator', quake: 'earthquake-machine', xray: 'shadowgraphs', ozone: 'ozone', plan1893: 'wireless-plan-1893', four: 'four-tuned-circuits', boat: 'radio-controlled-boat', andlock: 'two-key-lock', magnifier: 'magnifying-transmitter', storm: 'thunderstorms', fireball: 'fireballs', mars: 'signals-from-space', cold: 'cold-coils', tower: 'wardenclyffe-tower', radiant: 'radiant-energy', turbine: 'bladeless-turbine', valve: 'tesla-valve', meters: 'speedometers', vtol: 'helicopter-plane', subray: 'submarine-rays', teleforce: 'teleforce' };
const VER = { yes: ['●', 'Repeatable', 'Others have rebuilt and tested it.'], partly: ['◐', 'Partly', 'The device is real. Its biggest claim is not established.'], no: ['○', 'Not shown', 'Never demonstrated to work.'], unknown: ['?', 'Unknown', 'Seen once or never recorded, so it cannot be checked.'], design: ['▱', 'Paper design', 'Proposed or patented. Never built.'] };
const LEVELS = [['k', 'Wonder', 'ages 5 to 8'], ['s', 'Explorer', 'ages 9 to 14'], ['e', 'Engineer', 'high school and university'], ['p', 'Scholar', 'graduate seminar']];
const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
// A source taken from Wikipedia is listed with the matching Grokipedia page first (the site's rule); both pages exist as of 2026-11-30.
function sources(keys) {
  const out = [];
  for (const k of keys) { const [name, url] = TC.src[k]; if (!name) throw new Error('no source ' + k);
    const m = url.match(/^https:\/\/en\.wikipedia\.org\/wiki\/(.+)$/);
    if (m) out.push({ name: name.replace(/^Wikipedia: /, 'Grokipedia: '), url: 'https://grokipedia.com/page/' + m[1] });
    out.push({ name, url }); }
  return out;
}
const byId = {}; TC.ex.forEach((x) => { if (!SLUG[x.id]) throw new Error('no slug for ' + x.id); byId[x.id] = x; });
const units = TC.units.map((u) => ({ id: u.id, n: u.n, title: u.t, years: u.yrs, weeks: u.wk, blurb: u.blurb }));
const unitOf = (id) => units.find((u) => u.id === id);
const ex = TC.ex.map((x, i) => { const u = unitOf(x.u), pv = TC.ex[i - 1], nx = TC.ex[i + 1];
  return { id: x.id, slug: SLUG[x.id], unit: u.n, unit_title: u.title, weeks: u.weeks, title: x.t, y0: x.y[0], y1: x.y[1], years: x.yl, place: x.pl, kind: x.kind, v: x.v, hook: x.hook,
    levels: LEVELS.map((l) => ({ key: l[0], name: l[1], ages: l[2], text: x[l[0]] })), why: x.why, mat: x.mat, find: x.find, rep: x.rep, notes: x.notes, fun: x.fun, try_it: x.try, ask: x.ask,
    art: art(x.art, 'Diagram: ' + esc(x.t)), sources: sources(x.src), prev: pv ? { slug: SLUG[pv.id], title: pv.t } : null, next: nx ? { slug: SLUG[nx.id], title: nx.t } : null }; });
// timeline
const y0 = 1880, y1 = 1940, X = (y) => 150 + (y - y0) * 11, rows = ex.map((x, i) => ({ x, i })).sort((a, b) => a.x.y0 - b.x.y0 || a.i - b.i).map((r) => r.x), H = 40 + rows.length * 24 + 10, W = 1180;
let tl = `<svg class="tc-tl" viewBox="0 0 ${W} ${H}" width="${W}" height="${H}" role="img" aria-label="Timeline of all ${ex.length} entries from 1882 to 1937">`;
for (let y = y0; y <= y1; y += 10) tl += `<line class="gr" x1="${X(y)}" y1="24" x2="${X(y)}" y2="${H}"/><text class="yr" x="${X(y) + 3}" y="18">${y}</text>`;
tl += `<line class="gr fire" x1="${X(1895.2)}" y1="24" x2="${X(1895.2)}" y2="${H}"/><text class="yr fire" x="${X(1895.2) + 3}" y="34">1895 fire</text>`;
rows.forEach((x, i) => { const y = 44 + i * 24, a = X(x.y0), b = Math.max(X(x.y1 + 1), a + 8);
  tl += `<a href="${BASE}${x.slug}/"><text class="u" x="${a - 8}" y="${y + 11}" text-anchor="end">U${x.unit}</text><rect class="bar v-${x.v}" x="${a}" y="${y}" width="${b - a}" height="14" rx="4"/><text x="${b + 8}" y="${y + 11}"><tspan class="sym">${VER[x.v][0]}</tspan> ${esc(x.title)}</text></a>`; });
tl += '</svg>';
const counts = {}; ex.forEach((x) => { counts[x.v] = (counts[x.v] || 0) + 1; });
const out = { base: BASE, levels: LEVELS.map((l) => ({ key: l[0], name: l[1], ages: l[2] })), verdicts: Object.keys(VER).map((k) => ({ key: k, sym: VER[k][0], name: VER[k][1], text: VER[k][2], count: counts[k] || 0 })),
  units: units.map((u) => ({ ...u, entries: ex.filter((x) => x.unit === u.n).map((x) => ({ slug: x.slug, title: x.title, v: x.v })) })), ex, timeline: tl,
  myths: TC.myths.map((m) => ({ myth: m.m, record: m.r, slug: SLUG[m.x], title: byId[m.x].t })), books: TC.books.map((b) => ({ title: b[0], text: b[1] })),
  labs: Object.keys(TC.labs).map((k) => { const L = TC.labs[k]; return { key: k, slug: { field: 'rotating-field', resonance: 'resonance', remote: 'remote-control' }[k], title: L.t, hook: L.hook, levels: LEVELS.map((l) => ({ key: l[0], name: l[1], ages: l[2], text: L[l[0]] })), see: L.see.map((i) => ({ slug: SLUG[i], title: byId[i].t })) }; }) };
fs.mkdirSync(path.join(ROOT, 'data/tesla'), { recursive: true });
fs.writeFileSync(path.join(ROOT, 'data/tesla/course.json'), JSON.stringify(out, null, 1) + '\n');
console.log(ex.length, 'entries,', units.length, 'units,', Object.keys(TC.src).length, 'sources,', out.myths.length, 'myths ->', 'data/tesla/course.json', Math.round(fs.statSync(path.join(ROOT, 'data/tesla/course.json')).size / 1024) + ' KB');
