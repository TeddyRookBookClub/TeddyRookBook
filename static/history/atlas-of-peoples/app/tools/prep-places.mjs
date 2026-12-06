// Builds content/places.js from tools/places.txt and checks it. Run from the atlas folder: node tools/prep-places.mjs
// Each point must fall inside (or within about 60 km of) the country named, using the Natural Earth borders in data/modern.json.
import fs from 'fs'; import {createRequire} from 'module'; const require = createRequire(import.meta.url);
const d3 = require('../vendor/d3.min.js'), topojson = require('../vendor/topojson.min.js');
const world = JSON.parse(fs.readFileSync(new URL('../data/modern.json', import.meta.url)));
const countries = topojson.feature(world, world.objects.countries).features;
const KINDS = ['mound', 'town', 'monument', 'art', 'site'];
const overrides = fs.existsSync(new URL('./places-links.json', import.meta.url)) ? JSON.parse(fs.readFileSync(new URL('./places-links.json', import.meta.url))) : {};
const UNESCO = new Set(fs.readFileSync(new URL('./unesco.txt', import.meta.url), 'utf8').split('\n').map(s => s.trim()).filter(s => s && !s.startsWith('#')));
const LINKS = JSON.parse(fs.readFileSync(new URL('./site-links.json', import.meta.url)));
const PIN_KINDS = ['city', 'wonder', 'invent', 'crop', 'script', 'battle', 'landfall', 'quake', 'wreck', 'good', 'first'];
const out = []; let bad = 0; const say = (...a) => { bad++; console.log(...a); };
const check = (n, c, country) => {
  if (Math.abs(c[0]) > 180 || Math.abs(c[1]) > 90) say('bad coordinate', n);
  if (country === '-') return;
  const ct = countries.find(g => g.properties.name === country);
  if (!ct) console.log('note: no outline for', country, '(' + n + ')');
  else if (!d3.geoContains(ct, c)) { const near = [[.5, 0], [-.5, 0], [0, .5], [0, -.5], [.4, .4], [-.4, .4], [.4, -.4], [-.4, -.4], [1, 0], [-1, 0], [0, 1], [0, -1]].some(([a, b]) => d3.geoContains(ct, [c[0] + a, c[1] + b])); if (!near && !['Akrotiri', 'Nan Madol', "Ha'amonga 'a Maui"].includes(n)) say('NOT IN', country + ':', n, c); }   // three small islands have no outline at this scale
};
const lines = f => fs.readFileSync(new URL(f, import.meta.url), 'utf8').split('\n').filter(l => l.trim() && !l.startsWith('#')).map(l => l.split(' | ').map(s => s.trim()));
for (const f of lines('./places.txt')) {
  if (f.length !== 9) { say('bad line:', f[0]); continue; }
  const [n, page, lon, lat, s, e, k, country, x] = f, c = [+lon, +lat];
  if (!KINDS.includes(k)) say('bad kind', n); if (!(+s < +e)) say('bad years', n); check(n, c, country);
  const p = {n, c, s: +s, e: +e, k, x, w: overrides[page] || page}; if (UNESCO.has(n)) p.u = 1; if (LINKS[n]) p.l = LINKS[n]; out.push(p);
}
for (const f of lines('./pins.txt')) {
  if (f.length !== 8) { say('bad line:', f.slice(0, 2).join(' ')); continue; }
  const [k, n, lon, lat, s, e, country, x] = f, c = [+lon, +lat];
  if (!PIN_KINDS.includes(k)) say('bad kind', n); if (!(+s <= +e)) say('bad years', n); check(n, c, country);
  const p = {n, c, s: +s, e: +e, k, x}; if (LINKS[n]) p.l = LINKS[n]; out.push(p);
}
for (const n of UNESCO) if (!out.find(p => p.n === n)) say('unesco.txt names an unknown place:', n);
for (const n in LINKS) if (!out.find(p => p.n === n)) say('site-links.json names an unknown place:', n);
const BIG = JSON.parse(fs.readFileSync(new URL('./big-cities.json', import.meta.url)));   // the largest cities of each period, by the usual historians' estimates
for (const [a, b, names] of BIG) for (const n of names) { const p = out.find(p => p.n === n); if (!p) say('big-cities.json names an unknown place:', n); else if (p.e < a || p.s > b) say('big city outside its own dates:', n, a, b); }
out.sort((a, b) => a.s - b.s);
fs.writeFileSync(new URL('../content/places.js', import.meta.url), '// Ancient places: mounds, towns, monuments, rock art and other sites. Built from tools/places.txt and tools/pins.txt by tools/prep-places.mjs; edit that file, not this one.\n// n name, c [longitude, latitude], s first year, e last year (BC negative), k kind, x text, w encyclopedia page (w: = Wikipedia), u 1 = UNESCO World Heritage, l [label, link to a page on this site]\nwindow.PLACES = [\n' + out.map(p => JSON.stringify(p)).join(',\n') + '\n];\n// the largest cities of each period: [first year, last year, [names]]\nwindow.BIGCITIES = ' + JSON.stringify(BIG) + ';\n');
console.log(bad ? bad + ' problem(s)' : `OK: ${out.length} pins`, Object.fromEntries([...KINDS, ...PIN_KINDS].map(k => [k, out.filter(p => p.k === k).length])));
