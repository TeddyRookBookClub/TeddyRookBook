// Compares the page's simulators (static/crowding/crowd.js) with the numbers in the paper
// (docs/papers/crowding/compute/crowd.py prints the same ones).   node scripts/crowding/check-sim.js
const M = require('../../static/crowding/crowd.js');
let bad = 0;
function check(name, got, want, tol) { const ok = Math.abs(got - want) <= tol; if (!ok) bad++; console.log((ok ? 'ok   ' : 'FAIL ') + name + ' = ' + (+got).toFixed(4) + ' (expected ' + want + ')'); }
let r = M.fate1(0.5, 1, 2, 40, 20000);
check('fate 1: peak crowd', Math.max(...r.N), 0.918, 0.002);
check('fate 1: lowest quality', Math.min(...r.Q), 0.082, 0.002);
check('fate 1: final quality', r.Q[r.Q.length - 1], 0.4667, 0.002);
r = M.fate1(0.1, 1, 2, 600, 60000);
check('fate 1: peak / long-run at G = 2, b/a = 10', Math.max(...r.N) / (2 * (M.plateau(2) - 0.2)), 2.31, 0.02);
check('fate 1: overshoot rule, slow entry (a = 10, b = 1, G = 2: 5 < 10)', +M.overshoots(10, 1, 2), 0, 0);
check('fate 2: critical delay, G = 2', M.tauC(2), 1.209, 0.001);
check('fate 2: critical delay, G = 5', M.tauC(5), 0.362, 0.001);
function swing(N, G) { let lo = 1e9, hi = -1e9; for (let i = Math.floor(0.8 * N.length); i < N.length; i++) { lo = Math.min(lo, N[i]); hi = Math.max(hi, N[i]); } return (hi - lo) / (G * (M.plateau(G) - 0.2)); }
check('fate 2: swing dies out at 0.8 of the critical delay', swing(M.fate2(2, 0.8 * M.tauC(2), 300, 0.004), 2), 0, 0.01);
check('fate 2: swing persists at 1.2 of it (1 = yes)', +(swing(M.fate2(2, 1.2 * M.tauC(2), 300, 0.004), 2) > 0.5), 1, 0);
check('fate 2: no cycle at G = 0.8, delay 50', swing(M.fate2(0.8, 50, 4000, 0.01), 0.8), 0, 0.01);
check('fate 2: secant bound, two stages', M.secant(3), 8, 1e-9);
check('fate 2: secant bound, three stages', M.secant(4), 4, 1e-9);
check('fate 2: secant bound, four stages', M.secant(5), 2.885, 0.001);
check('fate 2: three stages, G = 3.6 settles', swing(M.stages(3.6, 3, 600, 0.004), 3.6), 0, 0.02);
check('fate 2: three stages, G = 4.4 cycles (1 = yes)', +(swing(M.stages(4.4, 3, 600, 0.004), 4.4) > 0.2), 1, 0);
check('fate 3: tipping pressure', M.mStar.m, 1.093, 0.001);
check('fate 3: trust at the tipping point', M.mStar.R, 0.415, 0.001);
check('fate 3: working channel at 0.8 of tipping', M.upper(0.8 * M.mStar.m), 0.554, 0.001);
check('fate 3: tipping line at 0.8 of tipping', M.lower(0.8 * M.mStar.m), 0.295, 0.001);
const ms = M.mStar.m, ramp = (P, A) => t => ms * (t < 50 ? 0.2 : t < 250 ? 0.2 + (P - 0.2) * (t - 50) / 200 : t < 320 ? P : A), last = a => a[a.length - 1];
check('fate 3: past the tipping point, then 0.2: dead', last(M.fate3(ramp(1.6, 0.2), 650, 0.01, 1, M.upper(0.2 * ms))), 0, 0.01);
check('fate 3: past it, then 0.05: dead', last(M.fate3(ramp(1.6, 0.05), 650, 0.01, 1, M.upper(0.2 * ms))), 0, 0.01);
check('fate 3: never past it (0.9), then 0.2: alive', last(M.fate3(ramp(0.9, 0.2), 650, 0.01, 1, M.upper(0.2 * ms))), M.upper(0.2 * ms), 0.01);
check('fate 3: past it, then exactly zero, quick leavers: revives', last(M.fate3(ramp(1.6, 0), 650, 0.01, 1, M.upper(0.2 * ms))), 1, 0.02);
check('fate 3: past it, then exactly zero, slow leavers: dead', last(M.fate3(ramp(1.6, 0), 650, 0.01, 0.2, M.upper(0.2 * ms))), 0, 0.02);
let c = M.chaseStats(1, 0.3, 0.3);
check('fate 4: time in a venue', c.stay, 9.1, 0.1);
check('fate 4: followers present when insiders leave', c.atExit, 0.855, 0.01);
check('fate 4: chase at aversion 0.46 (1 = yes)', +M.chaseStats(0.46, 0.3, 0.3).chase, 1, 0);
check('fate 4: no chase at aversion 0.42 (0 = none)', +M.chaseStats(0.42, 0.3, 0.3).chase, 0, 0);
check('fate 4: last settled state at aversion', M.gammaStar, 0.44112, 0.00002);
check('fate 4: even mix stable up to (follower speed 10)', M.gammaMix(10, 10), 1.4222, 0.0001);
check('fate 4: no stable mix at follower speed 3 (1 = none)', +(M.gammaMix(3, 3) === null), 1, 0);
const kinds = (g, r) => M.chaseStats(g, r, r, [0.05, 0, 0]).kind + M.chaseStats(g, r, r, [0.95, 0.95, 0.99]).kind;
for (const [g, r, want] of [[1, 12, 'MM'], [2.5, 12, 'CC'], [0.42, 3, 'CS'], [0.3, 7, 'MS'], [1, 0.05, 'CC'], [0.3, 0.3, 'SS']]) check('fate 4: outcomes from a mixed and a settled start at dislike ' + g + ', speed ' + r + ': ' + kinds(g, r) + ' (want ' + want + ')', +(kinds(g, r) === want), 1, 0);
check('fate 1: peak formula, paper example', M.peak(0.5, 1, 2), 1.7205, 0.0005);
r = M.fate1(0.2, 1, 3, 200, 60000); check('fate 1: peak formula against the simulator (a = 0.2, b = 1, G = 3)', M.peak(0.2, 1, 3) - Math.max(...r.N) / (3 * (M.plateau(3) - 0.2)), 0, 0.001);
check('fate 1: equal speeds, G = 2', M.peak(1, 1, 2), 1 + Math.SQRT2 * Math.exp(-Math.PI / (2 * Math.SQRT2)), 1e-12);
console.log(bad ? bad + ' FAILED' : 'ALL OK'); process.exit(bad ? 1 : 0);
