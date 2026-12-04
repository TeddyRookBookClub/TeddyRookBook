import fs from 'fs'; import * as d3 from 'd3-geo'; import {topology} from 'topojson-server'; import {quantize, feature} from 'topojson-client';
const J = f => JSON.parse(fs.readFileSync(f));
const riv = J('/tmp/riv.json'), lak = J('/tmp/lak.json'), deepRaw = J('/tmp/deep2.json'), deep = deepRaw.features ? deepRaw : {type:'FeatureCollection',features:[{type:'Feature',properties:{},geometry:(deepRaw.geometries?deepRaw.geometries[0]:deepRaw)}]};
// deep ocean: report spherical areas so we can see winding
for (const f of deep.features) { const g = f.geometry; const polys = g.type === 'Polygon' ? [g.coordinates] : g.coordinates; console.log('deep polys', polys.length, 'total area sr', d3.geoArea(f).toFixed(2)); }
const t = quantize(topology({rivers: riv, lakes: lak}), 2e4); fs.writeFileSync('site/data/terrain.json', JSON.stringify(t));
fs.writeFileSync('site/data/deep.json', JSON.stringify(quantize(topology({deep}), 2e4)));
const reg = J('/home/claude/ne/ne_50m_geography_regions_polys.geojson');
const keep = {'Range/mtn': 'm', 'Desert': 'd', 'Plateau': 'p', 'Basin': 'b', 'Plain': 'l'};
const labels = reg.features.filter(f => keep[f.properties.FEATURECLA] && f.properties.SCALERANK <= 2 && f.properties.NAME).map(f => { const c = d3.geoCentroid(f); return {n: f.properties.NAME.replace(/\s+/g, ' ').trim(), k: keep[f.properties.FEATURECLA], r: f.properties.SCALERANK, c: [+c[0].toFixed(1), +c[1].toFixed(1)]}; });
fs.writeFileSync('site/data/regions.json', JSON.stringify(labels)); console.log('labels', labels.length, labels.map(l => l.n).join(', '));
// modern countries: sample points inside each, for "Today this land is…"
const w = J('site/data/modern.json'); const cs = feature(w, w.objects.countries).features; const out = [];
for (const c of cs) { if (!c.properties.name || !c.geometry) continue; const [[x0, y0], [x1, y1]] = d3.geoBounds(c); const wrap = x1 < x0; const X1 = wrap ? x1 + 360 : x1; const pts = [];
  const n = 7; for (let i = 0; i < n; i++) for (let j = 0; j < n; j++) { let x = x0 + (X1 - x0) * (i + .5) / n, y = y0 + (y1 - y0) * (j + .5) / n; if (x > 180) x -= 360; if (d3.geoContains(c, [x, y])) pts.push([+x.toFixed(1), +y.toFixed(1)]); }
  if (!pts.length) { const ce = d3.geoCentroid(c); pts.push([+ce[0].toFixed(2), +ce[1].toFixed(2)]); }
  out.push({n: c.properties.name, p: pts.length > 14 ? pts.filter((_, i) => i % Math.ceil(pts.length / 14) === 0) : pts}); }
fs.writeFileSync('site/data/countries.json', JSON.stringify(out)); console.log('countries', out.length);
