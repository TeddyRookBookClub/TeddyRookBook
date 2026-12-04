import fs from 'fs'; import * as d3 from 'd3-geo'; import {topology} from 'topojson-server'; import {quantize, feature} from 'topojson-client';
const raw = JSON.parse(fs.readFileSync('/tmp/deep2.json')); const g = raw.features ? raw.features[0].geometry : (raw.geometries ? raw.geometries[0] : raw);
const polys = g.type === 'Polygon' ? [g.coordinates] : g.coordinates; let big = polys.reduce((a, b) => b[0].length > a[0].length ? b : a);
for (const p of polys) { const a = d3.geoArea({type: 'Polygon', coordinates: p}); const wantBig = p === big; if ((a > 2 * Math.PI) !== wantBig) p.forEach(r => r.reverse()); console.log(p[0].length, 'pts', d3.geoArea({type: 'Polygon', coordinates: p}).toFixed(3)); }
// keep as separate features so quantization can't merge them
const fc = {type: 'FeatureCollection', features: polys.map(p => ({type: 'Feature', properties: {}, geometry: {type: 'Polygon', coordinates: p}}))};
const t = quantize(topology({deep: fc}), 2e4); fs.writeFileSync('site/data/deep.json', JSON.stringify(t));
for (const f of feature(t, t.objects.deep).features) process.stdout.write(d3.geoArea(f).toFixed(2) + ' ');
const tc = s => s.toLowerCase().replace(/(^|[\s\-’'(])([a-zà-ÿ])/g, (m, a, b) => a + b.toUpperCase()).replace(/ Of /g, ' of ').replace('Mts.', 'Mountains').replace('Ra.', 'Range');
let L = JSON.parse(fs.readFileSync('site/data/regions.json')).filter(l => l.c[1] > -60 && !/IBÉRICA|WESTERN PLATEAU|Siwalik|COASTAL PLAIN|CENTRAL LOWLAND|CAATINGAS|PUNJAB|ARTESIAN|MATO GROSSO|ANNAMITIQUE/.test(l.n)).map(l => ({...l, n: tc(l.n)}));
L.push({n: 'Arabian Desert', k: 'd', r: 1, c: [47, 23]}, {n: 'Atacama Desert', k: 'd', r: 2, c: [-69.5, -23.5]}, {n: 'Namib Desert', k: 'd', r: 2, c: [15, -23]}, {n: 'Great Rift Valley', k: 'm', r: 2, c: [36, -2]}, {n: 'Taklamakan Desert', k: 'd', r: 2, c: [83, 39]}, {n: 'Thar Desert', k: 'd', r: 2, c: [71, 27]}, {n: 'Carpathians', k: 'm', r: 2, c: [24.5, 47.5]}, {n: 'Pyrenees', k: 'm', r: 2, c: [0.5, 42.7]});
fs.writeFileSync('site/data/regions.json', JSON.stringify(L)); console.log('\n', L.length, L.map(l => l.n).join(', '));
