// Checks that the content files are consistent. Run from the atlas folder: node tools/validate.mjs
import {createRequire} from 'module'; const require = createRequire(import.meta.url);
global.window = {}; require('../content/groups.js'); require('../content/extra.js'); require('../content/places.js');
const X = window.EXTRA, S = window.STORIES, ids = S.LINEAGES.map(l => l.id); let bad = 0; const say = (...a) => { bad++; console.log(...a); };
for (const k of ['KID_L', 'MOMENTS']) for (const id of ids) if (!X[k][id]) say('missing', k, id);
for (const k of ['KID_L', 'MOMENTS', 'END', 'DEEP']) for (const id in X[k]) if (!ids.includes(id)) say('unknown id in', k, id);
for (const m of S.MIGRATIONS) if (!X.KID_M[m.id]) say('missing KID_M', m.id);
const routes = [...S.MIGRATIONS, ...X.ROUTES], rid = new Set(routes.map(r => r.id));
for (const r of routes) { if (!(r.start <= r.end)) say('bad dates', r.id); for (const p of r.paths) for (const [x, y] of p) if (Math.abs(x) > 180 || Math.abs(y) > 90) say('bad coordinate', r.id); }
for (const c of X.SLAVERY.chapters) if (c.route && !rid.has(c.route)) say('chapter points to unknown route', c.id);
for (const r of X.ROUTES.filter(r => r.kind === 'slavery')) if (!X.SLAVERY.chapters.find(c => c.route === r.id)) say('slavery route without chapter', r.id);
for (const e of X.EVENTS) if (!e.t || !e.x || !e.c || !['idea', 'build', 'conflict', 'disaster', 'abolition'].includes(e.k)) say('bad event', e.t);
for (let i = 1; i < X.FACTS.length; i++) if (X.FACTS[i][0] !== X.FACTS[i - 1][1]) say('gap in FACTS at', X.FACTS[i][0]);
for (const p of window.PLACES) if (!p.n || !p.x || !(p.s <= p.e) || !['mound', 'town', 'monument', 'art', 'site', 'city', 'wonder', 'invent', 'crop', 'script', 'battle', 'landfall', 'quake', 'wreck', 'good', 'first'].includes(p.k) || Math.abs(p.c[0]) > 180 || Math.abs(p.c[1]) > 90) say('bad place', p.n);
console.log(bad ? bad + ' problem(s)' : `OK: ${ids.length} groups, ${routes.length} routes, ${X.EVENTS.length} events, ${X.FACTS.length} facts, ${window.PLACES.length} pins`);
