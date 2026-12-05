// Builds content/places.js from tools/places.txt and checks it. Run from the atlas folder: node tools/prep-places.mjs
// Each point must fall inside (or within about 60 km of) the country named, using the Natural Earth borders in data/modern.json.
import fs from 'fs'; import {createRequire} from 'module'; const require = createRequire(import.meta.url);
const d3 = require('../vendor/d3.min.js'), topojson = require('../vendor/topojson.min.js');
const world = JSON.parse(fs.readFileSync(new URL('../data/modern.json', import.meta.url)));
const countries = topojson.feature(world, world.objects.countries).features;
const KINDS = ['mound', 'town', 'monument', 'art', 'site'];
const overrides = fs.existsSync(new URL('./places-links.json', import.meta.url)) ? JSON.parse(fs.readFileSync(new URL('./places-links.json', import.meta.url))) : {};
const out = []; let bad = 0; const say = (...a) => { bad++; console.log(...a); };
for (const line of fs.readFileSync(new URL('./places.txt', import.meta.url), 'utf8').split('\n')) {
  if (!line.trim() || line.startsWith('#')) continue;
  const f = line.split(' | ').map(s => s.trim()); if (f.length !== 9) { say('bad line:', line.slice(0, 60)); continue; }
  const [n, page, lon, lat, s, e, k, country, x] = f, c = [+lon, +lat];
  if (!KINDS.includes(k)) say('bad kind', n); if (!(+s < +e)) say('bad years', n); if (Math.abs(c[0]) > 180 || Math.abs(c[1]) > 90) say('bad coordinate', n);
  const ct = countries.find(g => g.properties.name === country);
  if (!ct) console.log('note: no outline for', country, '(' + n + ')');
  else if (!d3.geoContains(ct, c)) { const near = [[.5, 0], [-.5, 0], [0, .5], [0, -.5], [.4, .4], [-.4, .4], [.4, -.4], [-.4, -.4]].some(([a, b]) => d3.geoContains(ct, [c[0] + a, c[1] + b])); if (!near && !['Akrotiri', 'Nan Madol', "Ha'amonga 'a Maui"].includes(n)) say('NOT IN', country + ':', n, c); }   // three small islands have no outline at this scale
  out.push({n, c, s: +s, e: +e, k, x, w: overrides[page] || page});
}
out.sort((a, b) => a.s - b.s);
fs.writeFileSync(new URL('../content/places.js', import.meta.url), '// Ancient places: mounds, towns, monuments, rock art and other sites. Built from tools/places.txt by tools/prep-places.mjs; edit that file, not this one.\n// n name, c [longitude, latitude], s first year, e last year (BC negative), k kind, x text, w encyclopedia page (w: = Wikipedia)\nwindow.PLACES = [\n' + out.map(p => JSON.stringify(p)).join(',\n') + '\n];\n');
console.log(bad ? bad + ' problem(s)' : `OK: ${out.length} places`, Object.fromEntries(KINDS.map(k => [k, out.filter(p => p.k === k).length])));
