/* /economics/crowding/: the four simulators, the "which fate?" questions and the catalogue filter.
   The models are the ones in docs/papers/crowding/compute/crowd.py (same equations, same parameters);
   scripts/crowding/check-sim.js compares the two. Time is in units of how long entry takes (b = 1). */
(function () {
  'use strict';
  var Q0 = 1, U0 = 0.2;                       // quality when empty; value of the next-best option
  var M = {};

  // 1. headcount: Q = q0 - N, R' = a(Q - R), N' = b(G (R - u0)^+ - N)      (c = 1, d = G)
  M.plateau = function (G) { return U0 + (Q0 - U0) / (1 + G); };
  M.rings = function (a, b, G) { return (a - b) * (a - b) < 4 * a * b * G; };
  M.overshoots = function (a, b, G) { return M.rings(a, b, G) || b * (1 + 2 * G) > a; };
  M.fate1 = function (a, b, G, T, n) {
    var dt = T / n, N = 0, R = Q0, t = [0], Ns = [0], Rs = [R], Qs = [Q0];
    function fN(N_, R_) { return b * (G * Math.max(R_ - U0, 0) - N_); }
    function fR(N_, R_) { return a * (Q0 - N_ - R_); }
    for (var i = 0; i < n; i++) {
      var a1 = fN(N, R), b1 = fR(N, R), a2 = fN(N + dt / 2 * a1, R + dt / 2 * b1), b2 = fR(N + dt / 2 * a1, R + dt / 2 * b1),
        a3 = fN(N + dt / 2 * a2, R + dt / 2 * b2), b3 = fR(N + dt / 2 * a2, R + dt / 2 * b2), a4 = fN(N + dt * a3, R + dt * b3), b4 = fR(N + dt * a3, R + dt * b3);
      N += dt / 6 * (a1 + 2 * a2 + 2 * a3 + a4); R += dt / 6 * (b1 + 2 * b2 + 2 * b3 + b4);
      t.push((i + 1) * dt); Ns.push(N); Rs.push(R); Qs.push(Q0 - N);
    }
    return { t: t, N: Ns, R: Rs, Q: Qs };
  };

  // 2. stale news: N' = G (Q(t - tau) - u0)^+ - N, or reputation passed through m smoothing stages
  M.tauC = function (G) { return G > 1 ? Math.acos(-1 / G) / Math.sqrt(G * G - 1) : Infinity; };
  M.secant = function (n) { return n > 2 ? Math.pow(1 / Math.cos(Math.PI / n), n) : Infinity; };
  M.fate2 = function (G, tau, T, dt) {
    var n = Math.round(T / dt), lag = Math.round(tau / dt), N = new Float64Array(n + 1);
    for (var i = 0; i < n; i++) { var Nl = i >= lag ? N[i - lag] : 0; N[i + 1] = N[i] + dt * (G * Math.max(Q0 - Nl - U0, 0) - N[i]); }
    return N;
  };
  M.stages = function (G, m, T, dt) {
    var n = Math.round(T / dt), N = new Float64Array(n + 1), S = [], j;
    for (j = 0; j < m; j++) S.push(Q0);
    for (var i = 0; i < n; i++) {
      var prev = Q0 - N[i], last = S[m - 1], nS = [];
      for (j = 0; j < m; j++) { nS.push(S[j] + dt * (prev - S[j])); prev = S[j]; }
      N[i + 1] = N[i] + dt * (G * Math.max(last - U0, 0) - N[i]); S = nS;
    }
    return N;
  };

  // 3. composition: Q = H/(H + L), R' = Q - R, H' = F(R) - H, L' = bL (m R - L),  F = R^4/(R^4 + 0.5^4)
  M.F = function (R) { var r = R * R * R * R; return r / (r + 0.0625); };
  M.g = function (R) { return M.F(R) * (1 - R) / (R * R); };
  M.mStar = (function () { var best = 0, at = 0; for (var i = 1; i < 100000; i++) { var R = i / 100000, v = M.g(R); if (v > best) { best = v; at = R; } } return { m: best, R: at }; })();
  M.upper = function (m) {                    // trust on the working branch at pressure m (null above the tipping point)
    if (m <= 0) return 1; if (m > M.mStar.m) return null;
    var lo = M.mStar.R, hi = 1; for (var i = 0; i < 60; i++) { var mid = (lo + hi) / 2; if (M.g(mid) > m) lo = mid; else hi = mid; } return (lo + hi) / 2;
  };
  M.lower = function (m) {
    if (m <= 0 || m > M.mStar.m) return null;
    var lo = 1e-6, hi = M.mStar.R; for (var i = 0; i < 60; i++) { var mid = (lo + hi) / 2; if (M.g(mid) < m) lo = mid; else hi = mid; } return (lo + hi) / 2;
  };
  M.fate3 = function (mfun, T, dt, bL, R0) {
    var n = Math.round(T / dt), R = new Float64Array(n + 1), H = M.F(R0), L = mfun(0) * R0; R[0] = R0;
    for (var i = 0; i < n; i++) {
      var m = mfun(i * dt), r = R[i], Q = H + L > 0 ? H / (H + L) : 0;
      R[i + 1] = r + dt * (Q - r); H += dt * (M.F(r) - H); L += dt * bL * (m * r - L);
    }
    return R;
  };

  // 4. chase: x' = tanh(3(x - gamma y)) - x, z' = a(x - z), y' = bF(tanh(3 z) - y)
  M.fate4 = function (gamma, a, bF, T, dt, start) {
    var n = Math.round(T / dt), x = new Float64Array(n + 1), y = new Float64Array(n + 1), z = start ? start[1] : 0; x[0] = start ? start[0] : 0.2; y[0] = start ? start[2] : 0;
    for (var i = 0; i < n; i++) {
      x[i + 1] = x[i] + dt * (Math.tanh(3 * (x[i] - gamma * y[i])) - x[i]);
      y[i + 1] = y[i] + dt * bF * (Math.tanh(3 * z) - y[i]); z += dt * a * (x[i] - z);
    }
    return { x: x, y: y, dt: dt };
  };
  M.fate4Forced = function (gamma, a, bF, T, dt, start, eps, omega) {
    var n = Math.round(T / dt), x = new Float64Array(n + 1), y = new Float64Array(n + 1), z = start ? start[1] : 0; x[0] = start ? start[0] : 0.2; y[0] = start ? start[2] : 0;
    for (var i = 0; i < n; i++) {
      var drive = eps * Math.cos(omega * i * dt);
      x[i + 1] = x[i] + dt * (Math.tanh(3 * (x[i] - gamma * y[i])) - x[i] + drive);
      y[i + 1] = y[i] + dt * bF * (Math.tanh(3 * z) - y[i]); z += dt * a * (x[i] - z);
    }
    return { x: x, y: y, dt: dt };
  };
  M.fareyApprox = function (ratio, maxDen) {
    var best = { p: 0, q: 1, err: Math.abs(ratio) };
    for (var q = 1; q <= (maxDen || 6); q++) {
      var p = Math.round(ratio * q), err = Math.abs(ratio - p / q);
      if (err < best.err - 1e-9) best = { p: p, q: q, err: err };
    }
    return best;
  };
  M.chaseStats = function (gamma, a, bF, start) {
    var slow = Math.min(a, bF, 1), r = M.fate4(gamma, a, bF, Math.max(400, 220 / slow), 0.01, start), n = r.x.length, flips = [], ys = [], lo = 9, hi = -9;
    for (var i = Math.floor(0.6 * n); i < n - 1; i++) { if (r.x[i] < lo) lo = r.x[i]; if (r.x[i] > hi) hi = r.x[i]; if ((r.x[i] > 0) !== (r.x[i + 1] > 0)) { flips.push((i + 1) * r.dt); ys.push(Math.abs(r.y[i + 1])); } }
    if (hi - lo < 2e-3) return { kind: Math.abs(hi) < 0.02 ? 'M' : 'S', chase: false, x: r.x[n - 1], y: r.y[n - 1] };
    if (flips.length < 3) return { kind: 'S', chase: false, x: r.x[n - 1], y: r.y[n - 1] };
    var s = 0, f = 0; for (i = 1; i < flips.length; i++) s += flips[i] - flips[i - 1]; for (i = 0; i < ys.length; i++) f += ys[i];
    return { kind: 'C', chase: true, stay: s / (flips.length - 1), atExit: (1 + f / ys.length) / 2, amp: (hi - lo) / 2 };
  };
  // settled states exist up to gamma*, the largest value of (x - artanh(x)/3) / tanh(3x); the even mix is stable between gamma0 and gammaMix
  M.gamma0 = 2 / 9;
  M.gammaStar = (function () { var best = 0; for (var i = 1; i < 200000; i++) { var x = i / 200000, v = (x - 0.5 * Math.log((1 + x) / (1 - x)) / 3) / Math.tanh(3 * x); if (v > best) best = v; } return best; })();
  M.gammaMix = function (a, bF) { var A = 2; if (A >= a * bF / (a + bF)) return null; return M.gamma0 + (a + bF - A) * (a * bF - A * (a + bF)) / (9 * a * bF); };
  // peak crowd / long-run crowd from a fresh start (1 if there is no overshoot)
  M.peak = function (a, b, G) {
    var sg = (a + b) / 2, w2 = a * b * (1 + G) - sg * sg, tp;
    if (w2 > 0) { var w = Math.sqrt(w2); tp = Math.atan2(2 * w, b - a) / w; }
    else { if (b <= a) return 1; var nu = Math.sqrt(-w2), q = 2 * nu / (b - a); tp = nu > 1e-9 ? 0.5 * Math.log((1 + q) / (1 - q)) / nu : 2 / (b - a); }
    return 1 + Math.sqrt(G * b / a) * Math.exp(-sg * tp);
  };

  if (typeof module !== 'undefined' && module.exports) module.exports = M;
  if (typeof document === 'undefined') return;

  // ------------------------------------------------------------------ drawing
  var C = { crowd: '#00562f', rep: '#b8963e', qual: '#2f6fb0', bad: '#b3402a' };
  function dark() { var t = document.documentElement.getAttribute('data-theme'); return t === 'dark' || (t !== 'light' && window.matchMedia && matchMedia('(prefers-color-scheme: dark)').matches); }
  function pal() { return dark() ? { crowd: '#6cc79a', rep: '#d9bb6a', qual: '#8dbdf0', bad: '#f0907a', ink: '#e8ece9', mut: '#9aa59f', line: '#34403a' } : { crowd: C.crowd, rep: C.rep, qual: C.qual, bad: C.bad, ink: '#1c2420', mut: '#5d6963', line: '#d9dfdb' }; }
  function fmt(v, d) { return (Math.round(v * Math.pow(10, d)) / Math.pow(10, d)).toFixed(d); }
  function el(tag, cls, html) { var e = document.createElement(tag); if (cls) e.className = cls; if (html != null) e.innerHTML = html; return e; }
  function ticks(a, b) {                     // round steps, at most six labels
    var steps = [0.1, 0.2, 0.25, 0.5, 1, 2, 5, 10, 20, 25, 50, 100, 200], st = 1, i, out = [];
    for (i = 0; i < steps.length; i++) { st = steps[i]; if ((b - a) / st <= 5.01) break; }
    for (var v = Math.ceil(a / st - 1e-9) * st; v <= b + 1e-9; v += st) out.push(Math.abs(v) < 1e-12 ? 0 : v);
    return { v: out, d: st >= 1 ? 0 : st === 0.25 ? 2 : 1 };
  }
  var charts = [];
  function chart(host, ratio) {
    var cv = el('canvas'); cv.setAttribute('role', 'img'); host.appendChild(cv);
    var o = null, me = { set: function (opts) { o = opts; draw(); }, label: function (s) { cv.setAttribute('aria-label', s); } };
    function draw() {
      if (!o) return;
      var w = host.clientWidth || 320, h = Math.max(190, Math.min(340, Math.round(w * ratio))), dpr = window.devicePixelRatio || 1, P = pal();
      cv.width = w * dpr; cv.height = h * dpr; cv.style.height = h + 'px';
      var c = cv.getContext('2d'); c.setTransform(dpr, 0, 0, dpr, 0, 0); c.clearRect(0, 0, w, h);
      var L = 40, Rr = 12, T = 10, B = 34, pw = w - L - Rr, ph = h - T - B;
      function X(x) { return L + (x - o.x0) / (o.x1 - o.x0) * pw; } function Y(y) { return T + (1 - (y - o.y0) / (o.y1 - o.y0)) * ph; }
      c.font = '12px system-ui, sans-serif'; c.lineWidth = 1; c.strokeStyle = P.line; c.fillStyle = P.mut;
      var i, v;
      c.textAlign = 'right'; c.textBaseline = 'middle';
      var ty = ticks(o.y0, o.y1), tx = ticks(o.x0, o.x1);
      if (o.yt) o.yt.forEach(function (k) { c.beginPath(); c.moveTo(L, Y(k[0])); c.lineTo(w - Rr, Y(k[0])); c.stroke(); c.fillText(k[1], L - 6, Y(k[0])); });
      else ty.v.forEach(function (v) { c.beginPath(); c.moveTo(L, Y(v)); c.lineTo(w - Rr, Y(v)); c.stroke(); c.fillText(fmt(v, ty.d), L - 6, Y(v)); });
      c.textAlign = 'center'; c.textBaseline = 'top';
      tx.v.forEach(function (v) { c.fillText(fmt(v, tx.d), Math.min(X(v), w - 14), h - B + 5); });
      c.fillText(o.xl || '', L + pw / 2, h - 15);
      c.save(); c.beginPath(); c.rect(L, T - 2, pw, ph + 4); c.clip();
      (o.fills || []).forEach(function (f) { c.fillStyle = P[f.c] || f.c; c.globalAlpha = 0.13; c.beginPath(); f.pts.forEach(function (p, k) { if (k) c.lineTo(X(p[0]), Y(p[1])); else c.moveTo(X(p[0]), Y(p[1])); }); c.closePath(); c.fill(); c.globalAlpha = 1; });
      (o.h || []).forEach(function (hl) { c.strokeStyle = P[hl.c] || P.mut; c.setLineDash([4, 4]); c.beginPath(); c.moveTo(L, Y(hl.y)); c.lineTo(w - Rr, Y(hl.y)); c.stroke(); c.setLineDash([]); if (hl.t) { c.fillStyle = P.mut; c.textAlign = 'right'; c.textBaseline = 'bottom'; c.fillText(hl.t, w - Rr - 4, Y(hl.y) - 2); } });
      (o.v || []).forEach(function (vl) { c.strokeStyle = P[vl.c] || P.mut; c.setLineDash([4, 4]); c.beginPath(); c.moveTo(X(vl.x), T); c.lineTo(X(vl.x), T + ph); c.stroke(); c.setLineDash([]); if (vl.t) { c.fillStyle = P.mut; c.textAlign = X(vl.x) > L + pw * 0.7 ? 'right' : 'left'; c.textBaseline = 'top'; c.fillText(vl.t, X(vl.x) + (c.textAlign === 'right' ? -4 : 4), T + 2 + (vl.dy || 0)); } });
      (o.s || []).forEach(function (s) {
        c.strokeStyle = P[s.c] || s.c; c.lineWidth = s.w || 2.2; c.setLineDash(s.dash || []); c.lineJoin = 'round'; c.beginPath();
        var n = s.y.length, step = Math.max(1, Math.floor(n / 900)), first = true;
        for (var k = 0; k < n; k += step) { var xx = s.x ? s.x[k] : o.x0 + (o.x1 - o.x0) * k / (n - 1), yy = s.y[k]; if (yy == null || isNaN(yy)) { first = true; continue; } if (first) { c.moveTo(X(xx), Y(yy)); first = false; } else c.lineTo(X(xx), Y(yy)); }
        c.stroke(); c.setLineDash([]); c.lineWidth = 1;
      });
      (o.dots || []).forEach(function (d) { c.fillStyle = P[d.c] || d.c; c.beginPath(); c.arc(X(d.x), Y(d.y), 6, 0, 6.3); c.fill(); c.strokeStyle = dark() ? '#0b1a13' : '#fff'; c.lineWidth = 2; c.stroke(); c.lineWidth = 1; });
      (o.txt || []).forEach(function (t) { c.fillStyle = P[t.c] || P.mut; c.textAlign = t.al || 'center'; c.textBaseline = 'middle'; c.font = '600 12px system-ui, sans-serif'; c.fillText(t.t, X(t.x), Y(t.y)); c.font = '12px system-ui, sans-serif'; });
      c.restore();
    }
    me.draw = draw; charts.push(me); return me;
  }
  var rs; window.addEventListener('resize', function () { clearTimeout(rs); rs = setTimeout(function () { charts.forEach(function (c) { c.draw(); }); }, 120); });
  new MutationObserver(function () { charts.forEach(function (c) { c.draw(); }); }).observe(document.documentElement, { attributes: true, attributeFilter: ['data-theme'] });
  if (window.matchMedia) { var mq = matchMedia('(prefers-color-scheme: dark)'), f = function () { charts.forEach(function (c) { c.draw(); }); }; if (mq.addEventListener) mq.addEventListener('change', f); }

  var uid = 0;
  function slider(host, label, min, max, step, val, show, on) {
    var id = 'cr-s' + (++uid), w = el('div', 'cr-ctl'), lab = el('label', null, label + ' <output></output>'), inp = el('input');
    lab.setAttribute('for', id); inp.type = 'range'; inp.id = id; inp.min = min; inp.max = max; inp.step = step; inp.value = val;
    var out = lab.querySelector('output'); out.setAttribute('for', id);
    function upd() { out.textContent = show(+inp.value); inp.setAttribute('aria-valuetext', out.textContent); }
    inp.addEventListener('input', function () { upd(); on(); }); upd(); w.appendChild(lab); w.appendChild(inp); host.appendChild(w);
    return { get: function () { return +inp.value; }, set: function (v) { inp.value = v; upd(); }, box: w };
  }
  function legend(host, items) { var p = el('p', 'cr-leg'); items.forEach(function (it) { var s = el('span', null, '<i class="cr-sw cr-' + it[0] + (it[2] ? ' cr-dash' : '') + '"></i>' + it[1]); p.appendChild(s); }); host.appendChild(p); }
  function shell(host) {
    host.innerHTML = '';
    var ctl = el('div', 'cr-ctls'), plot = el('div', 'cr-plot'), out = el('div', 'cr-out'); out.setAttribute('aria-live', 'polite');
    host.appendChild(ctl); host.appendChild(plot); host.appendChild(out); return { ctl: ctl, plot: plot, out: out };
  }
  function presets(host, list, apply) {
    var p = el('p', 'cr-pre', '<span>Try:</span> ');
    list.forEach(function (it) { var b = el('button', null, it[0]); b.type = 'button'; b.addEventListener('click', function () { apply(it[1]); }); p.appendChild(b); });
    host.appendChild(p);
  }

  // ------------------------------------------------------------------ fate 1
  function sim1(host) {
    var s = shell(host), G, sp;
    G = slider(s.ctl, 'How strongly the crowd spoils it (gain G)', 0.1, 8, 0.1, 2, function (v) { return fmt(v, 1); }, run);
    sp = slider(s.ctl, 'How fast people pile in, compared with how fast word of the real quality spreads', -1, 1.5, 0.05, 0.3, function (v) { var r = Math.pow(10, v); return r >= 1 ? fmt(r, 1) + '× faster' : fmt(1 / r, 1) + '× slower'; }, run);
    presets(s.ctl, [['A quiet lounge (weak crowding)', [0.4, 0.3]], ['The paper’s example', [2, 0.3]], ['A viral “hidden gem”', [5, 1.3]], ['Slow, cautious entry', [2, -1]]], function (v) { G.set(v[0]); sp.set(v[1]); run(); });
    var ch = chart(s.plot, 0.5);
    legend(s.plot, [['crowd', 'Crowd'], ['rep', 'Reputation'], ['qual', 'True quality'], ['mut', 'Next-best option', 1]]);
    function run() {
      var g = G.get(), ratio = Math.pow(10, sp.get()), a = 1 / ratio, T = Math.max(20, Math.min(160, 9 * (1 / a + 1))), r = M.fate1(a, 1, g, T, 6000);
      var Ns = g * (M.plateau(g) - U0), pk = Math.max.apply(null, r.N), qmin = Math.min.apply(null, r.Q), below = 0;
      for (var i = 0; i < r.Q.length; i++) if (r.Q[i] < U0) below += T / 6000;
      var top = Math.max(1.05, pk * 1.05), lo = Math.min(0, qmin - 0.03);
      ch.set({ x0: 0, x1: T, y0: lo, y1: top, xl: 'time (1 = how long entry takes)', s: [{ y: r.N, c: 'crowd' }, { y: r.R, c: 'rep' }, { y: r.Q, c: 'qual' }], h: [{ y: U0 }] });
      var keep = 100 / (1 + g), over = M.overshoots(a, 1, g), ring = M.rings(a, 1, g);
      var shape = !over ? 'The crowd creeps up to its long-run level and never passes it.' : ring ? 'The crowd overshoots, then swings back and forth while the swings die out.' : 'The crowd overshoots once, then drifts down to its long-run level.';
      s.out.innerHTML = '<p><b>' + shape + '</b></p><ul>' +
        '<li>In the long run the thing ends up <b>' + fmt(M.plateau(g) - U0, 2) + '</b> better than the next-best option. It started 0.80 better, so it keeps <b>' + fmt(keep, 0) + '%</b> of its advantage.</li>' +
        (over && pk > Ns * 1.005 ? '<li>At its peak the crowd is <b>' + fmt(pk / Ns, 2) + ' times</b> its long-run size. The most it can ever be is ' + fmt(1 + g, 1) + ' times.</li>' : '') +
        (below > 0 ? '<li>For <b>' + fmt(below, 1) + '</b> time units, true quality is <b>below</b> the next-best option while reputation is still catching up. At the worst moment it is ' + fmt(U0 - qmin, 2) + ' worse than that option.</li>' : '<li>True quality never drops below the next-best option.</li>') + '</ul>';
      ch.label('Crowd, reputation and true quality over time. ' + shape);
    }
    run();
  }

  // ------------------------------------------------------------------ fate 2
  function sim2(host) {
    var s = shell(host), mode = 'delay', G, tau, st;
    var tabs = el('div', 'cr-tabs'); tabs.setAttribute('role', 'group'); tabs.setAttribute('aria-label', 'How the news gets old');
    [['delay', 'News arrives late'], ['stages', 'News is passed along']].forEach(function (m) { var b = el('button', null, m[1]); b.type = 'button'; b.setAttribute('aria-pressed', m[0] === mode); b.addEventListener('click', function () { mode = m[0]; [].forEach.call(tabs.children, function (x) { x.setAttribute('aria-pressed', x === b); }); tau.box.hidden = mode !== 'delay'; st.box.hidden = mode !== 'stages'; run(); }); tabs.appendChild(b); });
    s.ctl.appendChild(tabs);
    G = slider(s.ctl, 'How strongly the crowd spoils it (gain G)', 0.2, 9, 0.1, 2, function (v) { return fmt(v, 1); }, run);
    tau = slider(s.ctl, 'How old the news is (delay)', 0, 4, 0.05, 1.5, function (v) { return fmt(v, 2) + ' entry times'; }, run);
    st = slider(s.ctl, 'How many hands the news passes through', 1, 6, 1, 3, function (v) { return v + (v === 1 ? ' stage' : ' stages'); }, run); st.box.hidden = true;
    presets(s.ctl, [['Fresh news', [2, 0.4]], ['Just past the edge', [2, 1.45]], ['Weak crowding, very old news', [0.8, 4]], ['Strong crowding, slightly old news', [5, 0.5]]], function (v) { if (mode !== 'delay') tabs.children[0].click(); G.set(v[0]); tau.set(v[1]); run(); });
    var two = el('div', 'cr-two'), p1 = el('div'), p2 = el('div'); two.appendChild(p1); two.appendChild(p2); s.plot.appendChild(two);
    var ch = chart(p1, 0.62), map = chart(p2, 0.62), cap1 = el('p', 'cr-cap'), cap2 = el('p', 'cr-cap'); p1.appendChild(cap1); p2.appendChild(cap2);
    function run() {
      var g = G.get(), Ns = g * (M.plateau(g) - U0), N, cyc, msg, T = 60;
      if (mode === 'delay') {
        var t = tau.get(), tc = M.tauC(g); N = M.fate2(g, t, T, 0.005); cyc = g > 1 && t > tc;
        msg = g <= 1 ? 'With a gain of 1 or less, <b>no delay, however long, makes a cycle</b>. The crowd settles.' : cyc ? 'The news is older than the critical delay of <b>' + fmt(tc, 2) + '</b>, so the crowd <b>never settles</b>. It surges and empties for good.' : 'The news is fresher than the critical delay of <b>' + fmt(tc, 2) + '</b>, so the swings <b>die out</b>.';
        var cx = [], cy = [], fill = [[9, 4]];
        for (var x = 1.02; x <= 9.001; x += 0.02) { cx.push(x); cy.push(Math.min(M.tauC(x), 4.2)); fill.push([x, Math.min(M.tauC(x), 4.2)]); }
        fill = [[1.02, 4.2]].concat(fill.slice(1), [[9, 4.2]]);
        map.set({ x0: 0, x1: 9, y0: 0, y1: 4, xl: 'gain G', s: [{ x: cx, y: cy, c: 'bad' }], fills: [{ c: 'bad', pts: fill }], v: [{ x: 1 }], dots: [{ x: g, y: t, c: cyc ? 'bad' : 'crowd' }], txt: [{ x: 5.6, y: 2.6, t: 'cycles forever', c: 'bad' }, { x: 1.25, y: 0.25, t: 'settles', c: 'crowd', al: 'left' }] });
        cap2.textContent = 'The map: delay (up) against gain (across). Your setting is the dot. Left of the dashed line, at a gain of 1 or less, it always settles.';
        map.label('Map of delay against gain. Above the curve the crowd cycles forever; below it, and everywhere left of gain 1, it settles.');
      } else {
        var m = st.get(), need = M.secant(m + 1); T = 120; N = M.stages(g, m, T, 0.005); cyc = g > need;
        msg = m === 1 ? 'With <b>one</b> stage the crowd always settles, whatever the gain.' : cyc ? 'Through ' + m + ' stages, cycles start above a gain of <b>' + fmt(need, 2) + '</b>. You are above it: the crowd <b>never settles</b>.' : 'Through ' + m + ' stages, cycles start above a gain of <b>' + fmt(need, 2) + '</b>. You are below it: the swings <b>die out</b>.';
        var sx = [], sy = [], fl = [];
        for (var k = 2; k <= 6; k++) { sx.push(k); sy.push(Math.min(M.secant(k + 1), 9.5)); }
        fl = [[2, 9.5], [2, 8], [3, 4], [4, M.secant(5)], [5, M.secant(6)], [6, M.secant(7)], [6, 9.5]];
        map.set({ x0: 0, x1: 7, y0: 0, y1: 9, xl: 'stages the news passes through', s: [{ x: sx, y: sy, c: 'bad' }], fills: [{ c: 'bad', pts: fl }], h: [{ y: 1 }], dots: [{ x: m, y: g, c: cyc ? 'bad' : 'crowd' }], txt: [{ x: 4.8, y: 6.5, t: 'cycles forever', c: 'bad' }, { x: 1.2, y: 5, t: 'settles', c: 'crowd' }] });
        cap2.textContent = 'The map: gain (up) against the number of stages (across). Your setting is the dot. The dashed line is a gain of 1.';
        map.label('Map of gain against the number of stages. Cycles need a gain above 8 with two stages, 4 with three and 2.89 with four; one stage never cycles.');
      }
      var top = 0; for (var i = 0; i < N.length; i++) if (N[i] > top) top = N[i];
      ch.set({ x0: 0, x1: T, y0: 0, y1: Math.max(top * 1.08, Ns * 1.3), xl: 'time (1 = how long entry takes)', s: [{ y: N, c: 'crowd' }], h: [{ y: Ns }] });
      cap1.textContent = 'The crowd over time. Dashed: the level it would settle at.';
      ch.label('The crowd over time. ' + (cyc ? 'It keeps surging and emptying.' : 'It settles.'));
      s.out.innerHTML = '<p>' + msg + '</p>';
    }
    run();
  }

  // ------------------------------------------------------------------ fate 3
  function sim3(host) {
    var s = shell(host), ms = M.mStar.m, pk, af, slow;
    pk = slider(s.ctl, 'Peak pressure from unwanted users', 0.2, 2, 0.05, 1.6, function (v) { return fmt(v, 2) + '× the tipping level'; }, run);
    af = slider(s.ctl, 'Pressure afterwards', 0, 1, 0.05, 0.2, function (v) { return v === 0 ? 'exactly zero' : fmt(v, 2) + '× the tipping level'; }, run);
    var cw = el('label', 'cr-check'); slow = el('input'); slow.type = 'checkbox'; cw.appendChild(slow); cw.appendChild(document.createTextNode(' Unwanted users are slow to leave')); slow.addEventListener('change', run); s.ctl.appendChild(cw);
    presets(s.ctl, [['A scare that passes', [0.9, 0.2]], ['Past the tipping point', [1.6, 0.2]], ['Past it, then almost nothing', [1.6, 0.05]], ['Past it, then exactly zero', [1.6, 0]]], function (v) { pk.set(v[0]); af.set(v[1]); run(); });
    var two = el('div', 'cr-two'), p1 = el('div'), p2 = el('div'); two.appendChild(p1); two.appendChild(p2); s.plot.appendChild(two);
    var ch = chart(p1, 0.62), map = chart(p2, 0.62), cap1 = el('p', 'cr-cap', 'Trust and pressure over time. Pressure climbs slowly to its peak, holds, then is cut.'), cap2 = el('p', 'cr-cap', 'Where trust can rest at each level of pressure. Solid: a working channel. Dashed: the tipping line. Along the bottom: the dead channel.');
    p1.appendChild(cap1); p2.appendChild(cap2);
    legend(p1, [['crowd', 'Trust'], ['rep', 'Pressure (× tipping level)', 1]]);
    var ux = [], uy = [], lx = [], ly = [];
    for (var k = 0; k <= 400; k++) { var R = M.mStar.R + (1 - M.mStar.R) * k / 400; ux.push(M.g(R) / ms); uy.push(R); R = 0.02 + (M.mStar.R - 0.02) * k / 400; lx.push(M.g(R) / ms); ly.push(R); }
    function run() {
      var P = pk.get(), A = af.get(), T = 650, dt = 0.01, n = Math.round(T / dt);
      function mf(t) { return ms * (t < 50 ? 0.2 : t < 250 ? 0.2 + (P - 0.2) * (t - 50) / 200 : t < 320 ? P : A); }
      var R = M.fate3(mf, T, dt, slow.checked ? 0.2 : 1, M.upper(0.2 * ms)), pr = new Float64Array(n + 1);
      for (var i = 0; i <= n; i++) pr[i] = mf(i * dt) / ms;
      ch.set({ x0: 0, x1: T, y0: 0, y1: 2, xl: 'time', s: [{ y: pr, c: 'rep', dash: [6, 4], w: 1.8 }, { y: R, c: 'crowd' }], h: [{ y: 1, t: 'tipping level' }] });
      var end = R[n], could = M.upper(A * ms), died = end < 0.05;
      map.set({ x0: 0, x1: 2, y0: 0, y1: 1, xl: 'pressure (× tipping level)', s: [{ x: ux, y: uy, c: 'crowd' }, { x: lx, y: ly, c: 'mut', dash: [5, 4], w: 1.6 }, { x: [0, 2], y: [0.004, 0.004], c: 'bad', w: 3 }], v: [{ x: P, t: 'peak' }, { x: A, t: 'after', dy: 16 }], dots: [{ x: A, y: Math.max(end, 0.01), c: died ? 'bad' : 'crowd' }] });
      var msg;
      if (P <= 1 && !died) msg = '<b>The channel survives.</b> Pressure never passed the tipping level, and trust ends at <b>' + fmt(end, 2) + '</b>.';
      else if (died && A > 0) msg = '<b>The channel dies and stays dead.</b> Trust ends at ' + fmt(end, 2) + ', although this same low pressure, without the episode, supports trust of <b>' + fmt(could, 2) + '</b>.';
      else if (died) msg = '<b>The channel stays dead even at zero pressure,</b> because the unwanted users leave more slowly than trust drains.';
      else if (A === 0) msg = '<b>The channel comes back,</b> to trust ' + fmt(end, 2) + '. This is the model’s edge case: with unwanted entry cut to exactly zero, and unwanted users quick to leave, the last of them go before the last wanted users do. Any pressure above zero keeps it dead.';
      else msg = 'Trust ends at <b>' + fmt(end, 2) + '</b>.';
      s.out.innerHTML = '<p>' + msg + '</p>';
      ch.label('Trust and pressure over time. ' + msg.replace(/<[^>]+>/g, ''));
      map.label('Resting levels of trust against pressure, with the peak and final pressures marked.');
    }
    run();
  }

  // ------------------------------------------------------------------ fate 4
  function sim4(host) {
    var s = shell(host), ga, sp, frc, famp, fper, from = 'mixed';
    ga = slider(s.ctl, 'How much insiders dislike sharing a venue with followers', 0, 3, 0.02, 1, function (v) { return fmt(v, 2); }, run);
    sp = slider(s.ctl, 'How fast followers follow', -1.5, 1.3, 0.001, Math.log(0.3) / Math.LN10, function (v) { var r = Math.pow(10, v); return fmt(r, r < 1 ? 2 : 1) + (r > 4 ? ' (very fast)' : r < 0.1 ? ' (very slow)' : ''); }, run);
    var tabs = el('div', 'cr-tabs'); tabs.setAttribute('role', 'group'); tabs.setAttribute('aria-label', 'Where everyone starts');
    [['mixed', 'Start: spread over both venues'], ['together', 'Start: all together in A']].forEach(function (m) { var b = el('button', null, m[1]); b.type = 'button'; b.setAttribute('aria-pressed', m[0] === from); b.addEventListener('click', function () { from = m[0]; [].forEach.call(tabs.children, function (x) { x.setAttribute('aria-pressed', x === b); }); run(); }); tabs.appendChild(b); });
    s.ctl.appendChild(tabs);
    var fw = el('label', 'cr-check'); frc = el('input'); frc.type = 'checkbox'; fw.appendChild(frc); fw.appendChild(document.createTextNode(' Seasonal forcing (Arnold tongues)')); s.ctl.appendChild(fw);
    famp = slider(s.ctl, 'Seasonal forcing strength', 0, 0.35, 0.01, 0.12, function (v) { return fmt(v, 2); }, run); famp.box.hidden = true;
    fper = slider(s.ctl, 'Seasonal period', 4, 45, 0.5, 18.5, function (v) { return fmt(v, 1) + ' time units'; }, run); fper.box.hidden = true;
    frc.addEventListener('change', function () { famp.box.hidden = !frc.checked; fper.box.hidden = !frc.checked; run(); });
    function lg(r) { return Math.log(r) / Math.LN10; }
    presets(s.ctl, [['They don’t mind much', [0.3, 0.3]], ['The paper’s example', [1, 0.3]], ['Strong dislike', [1.8, 0.3]], ['Slow followers', [1, 0.05]], ['Followers copy at once', [1, 12]], ['History decides', [0.42, 3]]], function (v) { ga.set(v[0]); sp.set(lg(v[1])); run(); });
    var two = el('div', 'cr-two'), p1 = el('div'), p2 = el('div'); two.appendChild(p1); two.appendChild(p2); s.plot.appendChild(two);
    var ch = chart(p1, 0.62), map = chart(p2, 0.62);
    legend(p1, [['crowd', 'Insiders in venue A'], ['rep', 'Followers in venue A']]);
    p2.appendChild(el('p', 'cr-cap', 'The map: follower speed (up) against dislike (across). Left of the upright line the two groups can settle together. Right of it: a chase, unless followers are fast enough to sit above the curve, where both groups end up evenly mixed. Your setting is the dot.'));
    var mx = [], my = []; for (var q = 4.02; q <= 20.01; q *= 1.02) { mx.push(Math.min(M.gammaMix(q, q), 3.2)); my.push(lg(q)); }
    var S0 = { mixed: [0.05, 0, 0], together: [0.95, 0.95, 0.99] };
    function run() {
      var g = ga.get(), r = +Math.pow(10, sp.get()).toPrecision(3), T = Math.max(150, 45 / r), on = frc.checked;
      var eps = on ? famp.get() : 0, Tdr = on ? fper.get() : 18.5;
      var sim = on ? M.fate4Forced(g, r, r, T, 0.01, S0[from], eps, 2 * Math.PI / Tdr) : M.fate4(g, r, r, T, 0.01, S0[from]);
      var n = sim.x.length, xs = new Float64Array(n), ys = new Float64Array(n);
      for (var i = 0; i < n; i++) { xs[i] = (1 + sim.x[i]) / 2; ys[i] = (1 + sim.y[i]) / 2; }
      ch.set({ x0: 0, x1: T, y0: 0, y1: 1, xl: 'time', s: [{ y: xs, c: 'crowd' }, { y: ys, c: 'rep' }], h: [{ y: 0.5 }] });
      var st = M.chaseStats(g, r, r, S0[from]), other = M.chaseStats(g, r, r, S0[from === 'mixed' ? 'together' : 'mixed']), msg;
      if (on && eps > 0) {
        var ups = []; for (var k = Math.floor(0.4 * n); k < n - 1; k++) if (sim.x[k] <= 0 && sim.x[k + 1] > 0) ups.push((k + 1) * sim.dt);
        if (ups.length >= 2) {
          var Tcyc = (ups[ups.length - 1] - ups[0]) / (ups.length - 1), rat = Tdr / Tcyc, far = M.fareyApprox(rat, 6);
          var locked = far.p > 0 && far.err < 0.025;
          msg = '<b>Seasonally forced chase.</b> Full cycle period ≈ <b>' + fmt(Tcyc, 1) + '</b> (drive period ' + fmt(Tdr, 1) + ', frequency ratio ' + fmt(rat, 3) + '). ' + (locked ? 'Mode-locked near the Farey ratio <b>' + far.p + '/' + far.q + '</b>.' : 'Between Arnold tongues (nearest simple ratio ' + far.p + '/' + far.q + ').');
        } else {
          msg = '<b>Seasonally forced.</b> No full venue-switching cycles in the measurement window; try a larger dislike or a different seasonal period.';
        }
      } else {
        if (st.kind === 'C') msg = '<b>An endless chase.</b> Insiders stay about <b>' + fmt(st.stay, 1) + '</b> time units in a venue. At the moment they leave, <b>' + fmt(100 * st.atExit, 0) + '%</b> of the followers have arrived there.' + (st.amp < 0.7 ? ' It is a shallow chase: followers are so quick that insiders never gather fully before they are found.' : '');
        else if (st.kind === 'M') msg = '<b>An even mix.</b> Followers copy so fast that insiders cannot get away from them. Both groups end up split half and half, and neither venue belongs to anyone.';
        else msg = '<b>Both groups settle in one venue.</b> ' + fmt(50 * (1 + Math.abs(st.x)), 0) + '% of insiders and ' + fmt(50 * (1 + Math.abs(st.y)), 0) + '% of followers end up together.';
        if (other.kind !== st.kind) msg += ' <b>History decides here:</b> from the other start the outcome is ' + (other.kind === 'C' ? 'a chase' : other.kind === 'M' ? 'an even mix' : 'settling together') + '. Press the other Start button to see it.';
      }
      var col = st.kind === 'C' ? 'bad' : st.kind === 'M' ? 'qual' : 'crowd';
      map.set({ x0: 0, x1: 3, y0: -1.5, y1: 1.3, xl: 'dislike', yt: [[-1, '0.1'], [0, '1'], [1, '10']], s: [{ x: mx, y: my, c: 'qual' }], v: [{ x: M.gammaStar }], dots: [{ x: g, y: lg(r), c: col }], txt: [{ x: 0.03, y: -1.25, t: 'settle', c: 'crowd', al: 'left' }, { x: 1.7, y: -0.5, t: 'chase', c: 'bad' }, { x: 1.2, y: 1.12, t: 'even mix', c: 'qual' }] });
      s.out.innerHTML = '<p>' + msg + '</p>';
      ch.label('Shares of insiders and followers in venue A over time. ' + msg.replace(/<[^>]+>/g, ''));
      map.label('Map of outcomes by dislike and follower speed. Settled states exist for a dislike below ' + fmt(M.gammaStar, 2) + '. Beyond it there is a chase, except above a curve at follower speeds over 4, where both groups mix evenly.');
    }
    run();
  }

  // ------------------------------------------------------------------ the two questions
  function quiz(host) {
    var F = JSON.parse(host.getAttribute('data-fates')), a1 = null, a2 = null;
    var q1 = el('div', 'cr-q'), q2 = el('div', 'cr-q'), res = el('div', 'cr-res'); res.setAttribute('aria-live', 'polite');
    host.innerHTML = ''; host.appendChild(q1); host.appendChild(q2); host.appendChild(res);
    function ask(box, text, opts, cur, on) {
      box.innerHTML = ''; box.appendChild(el('p', 'cr-qt', text)); var g = el('div', 'cr-opts');
      opts.forEach(function (o) { var b = el('button', null, o[1]); b.type = 'button'; b.setAttribute('aria-pressed', cur === o[0]); b.addEventListener('click', function () { on(o[0]); }); g.appendChild(b); });
      box.appendChild(g);
    }
    function render() {
      ask(q1, '<b>1.</b> What does the crowd spoil?', [['size', 'Its size: too many people for the space, the supply or the profit'], ['mix', 'Its make-up: the wrong people, or fakes that look like the real thing']], a1, function (v) { a1 = v; a2 = null; render(); });
      if (!a1) { q2.innerHTML = ''; res.innerHTML = ''; return; }
      if (a1 === 'size') ask(q2, '<b>2.</b> Do people decide on old news about how crowded it is?', [['no', 'No, they can see how crowded it is right now'], ['yes', 'Yes, they act on last week’s, last season’s or last year’s picture']], a2, function (v) { a2 = v; render(); });
      else ask(q2, '<b>2.</b> Do the people who made it good have somewhere else to go?', [['no', 'No, there is only this one channel or place'], ['yes', 'Yes, they can move to a new one']], a2, function (v) { a2 = v; render(); });
      if (!a2) { res.innerHTML = ''; return; }
      var k = a1 === 'size' ? (a2 === 'no' ? 0 : 1) : (a2 === 'no' ? 2 : 3), f = F[k];
      res.innerHTML = '<p class="cr-verdict">Expect: <b>' + f.name + '</b></p><p>' + f.line + '</p><p><a class="cr-btn" href="#' + f.id + '">Try it in the simulator ↓</a></p>';
      [].forEach.call(document.querySelectorAll('.cr-grid [data-fate]'), function (c) { c.classList.toggle('cr-on', +c.getAttribute('data-fate') === k); });
    }
    render();
  }

  // ------------------------------------------------------------------ catalogue filter
  function cat(host) {
    var btns = host.querySelectorAll('.cr-filt button'), rows = host.querySelectorAll('tbody tr'), q = host.querySelector('input[type=search]'), cnt = host.querySelector('.cr-count'), cur = 'all';
    function apply() {
      var s = (q.value || '').toLowerCase().trim(), n = 0;
      [].forEach.call(rows, function (r) { var ok = (cur === 'all' || r.getAttribute('data-m') === cur) && (!s || r.textContent.toLowerCase().indexOf(s) >= 0); r.hidden = !ok; if (ok) n++; });
      cnt.textContent = n + (n === 1 ? ' example' : ' examples');
    }
    [].forEach.call(btns, function (b) { b.addEventListener('click', function () { cur = b.getAttribute('data-m'); [].forEach.call(btns, function (x) { x.setAttribute('aria-pressed', x === b); }); apply(); }); });
    q.addEventListener('input', apply); apply();
  }

  function init() {
    var map = { 1: sim1, 2: sim2, 3: sim3, 4: sim4 };
    [].forEach.call(document.querySelectorAll('.cr-sim[data-sim]'), function (h) { map[h.getAttribute('data-sim')](h); });
    var qz = document.getElementById('cr-quiz'); if (qz) quiz(qz);
    var ct = document.getElementById('cr-cat'); if (ct) cat(ct);
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init); else init();
})();
