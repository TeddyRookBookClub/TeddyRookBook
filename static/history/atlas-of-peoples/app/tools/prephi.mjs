import fs from 'fs';
import {geoArea} from 'd3-geo';
import {topology} from 'topojson-server';
import {quantize} from 'topojson-client';

const dir = 'simphi';
const files = fs.readdirSync(dir).filter(f => f.startsWith('world_'));
const yearOf = f => { const t = f.slice(6, -5); return t.startsWith('bc') ? -parseInt(t.slice(2)) : parseInt(t); };
const R2 = 6371.0088 ** 2;
const fixRing = (ring, outer) => {
  const a = geoArea({type: 'Polygon', coordinates: [ring]});
  const small = a <= 2 * Math.PI;
  if (outer !== small) ring.reverse();
};
const fixPoly = rings => rings.forEach((r, i) => fixRing(r, i === 0));
const years = [];
const groups = {}; // name -> {own:{y:a}, realm:{y:a}}
const add = (name, kind, y, a) => {
  if (!name) return;
  const g = groups[name] ||= {own: {}, realm: {}};
  g[kind][y] = (g[kind][y] || 0) + a;
};
let bad = 0;
for (const f of files.sort((a, b) => yearOf(a) - yearOf(b))) {
  const y = yearOf(f);
  const gj = JSON.parse(fs.readFileSync(`${dir}/${f}`));
  const feats = [];
  for (const ft of gj.features) {
    if (!ft.geometry) continue;
    const g = ft.geometry;
    if (g.type === 'Polygon') fixPoly(g.coordinates);
    else if (g.type === 'MultiPolygon') g.coordinates.forEach(fixPoly);
    else continue;
    const a = geoArea(ft) * R2;
    if (a > 6e7) { bad++; continue; }
    const p = ft.properties || {};
    const n = p.NAME || null, s = p.SUBJECTO || null, pt = p.PARTOF || null;
    feats.push({type: 'Feature', geometry: g, properties: {n, s: s && s !== n ? s : null, p: pt && pt !== n && pt !== s ? pt : null, a: Math.round(a)}});
    add(n, 'own', y, a);
    if (s && s !== n) add(s, 'realm', y, a);
    if (pt && pt !== n && pt !== s) add(pt, 'realm', y, a);
  }
  const topo = quantize(topology({f: {type: 'FeatureCollection', features: feats}}), 1e5);
  const name = `y${y < 0 ? 'bc' + (-y) : y}.json`;
  fs.writeFileSync(`outhi/${name}`, JSON.stringify(topo));
  years.push({y, file: name, n: feats.length});
}
for (const g of Object.values(groups)) for (const k of ['own', 'realm']) for (const y in g[k]) g[k][y] = Math.round(g[k][y] / 1000); // thousand km2
fs.writeFileSync('outhi/index.json', JSON.stringify({years, groups}));
console.log('years', years.length, 'groups', Object.keys(groups).length, 'dropped', bad);
