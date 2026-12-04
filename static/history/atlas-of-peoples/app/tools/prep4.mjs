import fs from 'fs'; import * as d3 from 'd3-geo'; import {feature} from 'topojson-client';
const w = JSON.parse(fs.readFileSync('site/data/modern.json')); const cs = feature(w, w.objects.countries).features; const out = [];
const fix = {'Macedonia':'North Macedonia','Bosnia and Herz.':'Bosnia and Herzegovina','Dem. Rep. Congo':'DR Congo','Central African Rep.':'Central African Republic','eSwatini':'Eswatini','Swaziland':'Eswatini','Czech Rep.':'Czechia','Dominican Rep.':'Dominican Republic','Eq. Guinea':'Equatorial Guinea','S. Sudan':'South Sudan','W. Sahara':'Western Sahara','Solomon Is.':'Solomon Islands','N. Cyprus':'Northern Cyprus',"Côte d'Ivoire":'Ivory Coast','United States of America':'United States','Timor-Leste':'East Timor','Antigua and Barb.':'Antigua and Barbuda','St. Kitts and Nevis':'Saint Kitts and Nevis','St. Vin. and Gren.':'Saint Vincent and the Grenadines','Marshall Is.':'Marshall Islands'};
const skip = /Antarctic|Is\.$|Ter\.$|^Fr\. |^S\. Geo|Miquelon|Ashmore|Clipperton|Coral Sea|Bajo Nuevo|Serranilla|Scarborough|Spratly|Siachen|Baikonur|Akrotiri|Dhekelia|Guantanamo/;
for (const c of cs) { const n = c.properties.name; if (!n || !c.geometry || skip.test(n)) continue;
  const polys = c.geometry.type === 'Polygon' ? [c.geometry.coordinates] : c.geometry.coordinates;
  const big = polys.map(p => ({type: 'Polygon', coordinates: p})).reduce((a, b) => d3.geoArea(b) > d3.geoArea(a) ? b : a);
  const [[x0, y0], [x1, y1]] = d3.geoBounds(big), X1 = x1 < x0 ? x1 + 360 : x1, pts = [], N = 7;
  for (let i = 0; i < N; i++) for (let j = 0; j < N; j++) { let x = x0 + (X1 - x0) * (i + .5) / N, y = y0 + (y1 - y0) * (j + .5) / N; if (x > 180) x -= 360; if (d3.geoContains(big, [x, y])) pts.push([+x.toFixed(1), +y.toFixed(1)]); }
  if (!pts.length) { const ce = d3.geoCentroid(big); pts.push([+ce[0].toFixed(2), +ce[1].toFixed(2)]); }
  const step = Math.ceil(pts.length / 14); out.push({n: fix[n] || n, p: pts.filter((_, i) => i % step === 0)}); }
fs.writeFileSync('site/data/countries.json', JSON.stringify(out)); console.log(out.length, out.find(c => c.n === 'France').p.length, out.find(c => c.n === 'Spain').p);
