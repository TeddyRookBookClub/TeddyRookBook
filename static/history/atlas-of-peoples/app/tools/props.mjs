import fs from 'fs';
const idx = JSON.parse(fs.readFileSync('out/index.json'));
const strs = [], sid = new Map();
const S = v => { if (v == null) return -1; if (!sid.has(v)) { sid.set(v, strs.length); strs.push(v); } return sid.get(v); };
const years = idx.years.map(({y, file}) => {
  const t = JSON.parse(fs.readFileSync('out/' + file));
  return {y, file, f: t.objects.f.geometries.map(g => [S(g.properties.n), S(g.properties.s), S(g.properties.p), Math.round(g.properties.a / 1000)])};
});
fs.writeFileSync('out/catalog.json', JSON.stringify({strs, years}));
fs.unlinkSync('out/index.json');
