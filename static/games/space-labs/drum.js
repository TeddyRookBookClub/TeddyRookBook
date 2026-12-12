/* Can You Hear the Shape of a Drum? (/science-lab/drum-shapes/). A drum skin is a grid of points 0.1 apart inside a
   3 by 3 square, held still along its edge. The page finds the skin's pure tones (the lowest solutions of the wave
   equation on that grid), draws them, and plays them. The solver can be tested with node: see the end of the file. */
(function (root) {
  'use strict';
  var NPER = 10, N = 3 * NPER + 1, H = 1 / NPER, KEEP = 12, BLOCK = 22;

  // ----- shapes: a point is on the skin if it is strictly inside
  function inPoly(poly, x, y) {
    var i, j, c = false, n = poly.length;
    for (i = 0, j = n - 1; i < n; j = i++) {
      var x1 = poly[i][0], y1 = poly[i][1], x2 = poly[j][0], y2 = poly[j][1], cr = (x2 - x1) * (y - y1) - (y2 - y1) * (x - x1);
      if (Math.abs(cr) < 1e-9 && x >= Math.min(x1, x2) - 1e-9 && x <= Math.max(x1, x2) + 1e-9 && y >= Math.min(y1, y2) - 1e-9 && y <= Math.max(y1, y2) + 1e-9) return false;   // on the rim
      if ((y1 > y) !== (y2 > y) && x < (x2 - x1) * (y - y1) / (y2 - y1) + x1) c = !c;
    }
    return c;
  }
  var SHAPES = {
    square: { name: 'Square', poly: [[0.5, 0.5], [2.5, 0.5], [2.5, 2.5], [0.5, 2.5]] },
    rect: { name: 'Long rectangle', poly: [[0, 0.8], [3, 0.8], [3, 2.2], [0, 2.2]] },
    circle: { name: 'Circle', fn: function (x, y) { return Math.hypot(x - 1.5, y - 1.5) < 1.2 - 1e-9; }, area: Math.PI * 1.44, perim: 2 * Math.PI * 1.2 },
    tri: { name: 'Triangle', poly: [[0, 0], [3, 0], [0, 3]] },
    ell: { name: 'L shape', poly: [[0, 0], [3, 0], [3, 1.5], [1.5, 1.5], [1.5, 3], [0, 3]] },
    twinA: { name: 'Twin A', poly: [[1, 3], [0, 2], [1, 1], [2, 1], [2, 0], [3, 1], [3, 2], [1, 2]] },
    twinB: { name: 'Twin B', poly: [[0, 3], [0, 2], [2, 0], [2, 1], [3, 1], [2, 2], [1, 2], [1, 3]] }
  };
  function maskOf(key) {
    var s = SHAPES[key], m = new Uint8Array(N * N), i, j;
    for (j = 0; j < N; j++) for (i = 0; i < N; i++) m[j * N + i] = (s.fn ? s.fn(i * H, j * H) : inPoly(s.poly, i * H, j * H)) ? 1 : 0;
    return m;
  }
  function polyArea(p) { var a = 0, i; for (i = 0; i < p.length; i++) { var q = p[(i + 1) % p.length]; a += p[i][0] * q[1] - q[0] * p[i][1]; } return Math.abs(a) / 2; }
  function polyPerim(p) { var a = 0, i; for (i = 0; i < p.length; i++) { var q = p[(i + 1) % p.length]; a += Math.hypot(q[0] - p[i][0], q[1] - p[i][1]); } return a; }

  // ----- the solver: lowest KEEP tones of the grid skin. Returns {lam: [...], modes: [Float64Array over the N*N grid]}.
  function solve(mask) {
    var idx = new Int32Array(N * N).fill(-1), n = 0, i, j, k, a, b;
    for (i = 0; i < N * N; i++) { var x = i % N, y = (i / N) | 0; if (mask[i] && x > 0 && y > 0 && x < N - 1 && y < N - 1) idx[i] = n++; }
    if (n < 3) return { lam: [], modes: [], n: n };
    var cell = new Int32Array(n), nbr = new Int32Array(n * 4), bw = 1;
    for (i = 0; i < N * N; i++) if (idx[i] >= 0) { a = idx[i]; cell[a] = i; [i - 1, i + 1, i - N, i + N].forEach(function (q, t) { var bq = idx[q]; nbr[a * 4 + t] = bq; if (bq >= 0) bw = Math.max(bw, Math.abs(bq - a)); }); }
    // banded Cholesky of A = (4 on the diagonal, -1 to each neighbor) / h^2, stored by rows: Lb[i*(bw+1) + (j - i + bw)]
    var w1 = bw + 1, Lb = new Float64Array(n * w1), h2 = 1 / (H * H);
    for (i = 0; i < n; i++) { Lb[i * w1 + bw] = 4 * h2; for (k = 0; k < 4; k++) { b = nbr[i * 4 + k]; if (b >= 0 && b < i) Lb[i * w1 + (b - i + bw)] = -h2; } }
    for (i = 0; i < n; i++) {
      for (j = Math.max(0, i - bw); j <= i; j++) {
        var s = Lb[i * w1 + (j - i + bw)];
        for (k = Math.max(0, i - bw, j - bw); k < j; k++) s -= Lb[i * w1 + (k - i + bw)] * Lb[j * w1 + (k - j + bw)];
        Lb[i * w1 + (j - i + bw)] = i === j ? Math.sqrt(s) : s / Lb[j * w1 + bw];
      }
    }
    function solveA(v) {   // v := A^-1 v
      for (i = 0; i < n; i++) { var s = v[i]; for (k = Math.max(0, i - bw); k < i; k++) s -= Lb[i * w1 + (k - i + bw)] * v[k]; v[i] = s / Lb[i * w1 + bw]; }
      for (i = n - 1; i >= 0; i--) { var s2 = v[i]; for (k = i + 1; k <= Math.min(n - 1, i + bw); k++) s2 -= Lb[k * w1 + (i - k + bw)] * v[k]; v[i] = s2 / Lb[i * w1 + bw]; }
    }
    function applyA(v, out) { for (i = 0; i < n; i++) { var s = 4 * v[i]; for (k = 0; k < 4; k++) { b = nbr[i * 4 + k]; if (b >= 0) s -= v[b]; } out[i] = s * h2; } }
    var m = Math.min(BLOCK, n), Q = [], seed = 12345;
    function rnd() { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x7fffffff - 0.5; }
    for (j = 0; j < m; j++) { var v = new Float64Array(n); for (i = 0; i < n; i++) v[i] = rnd(); Q.push(v); }
    function ortho() { for (j = 0; j < m; j++) { for (k = 0; k < j; k++) { var d = 0; for (i = 0; i < n; i++) d += Q[j][i] * Q[k][i]; for (i = 0; i < n; i++) Q[j][i] -= d * Q[k][i]; } var nn = 0; for (i = 0; i < n; i++) nn += Q[j][i] * Q[j][i]; nn = Math.sqrt(nn) || 1; for (i = 0; i < n; i++) Q[j][i] /= nn; } }
    var lam = [], tmp = new Float64Array(n), it;
    for (it = 0; it < 34; it++) {
      for (j = 0; j < m; j++) solveA(Q[j]);
      ortho();
      // Rayleigh-Ritz: the best tones available inside the current block
      var Hm = [], AQ = [];
      for (j = 0; j < m; j++) { applyA(Q[j], tmp); AQ.push(Float64Array.from(tmp)); }
      for (j = 0; j < m; j++) { Hm.push(new Float64Array(m)); for (k = 0; k <= j; k++) { var d2 = 0; for (i = 0; i < n; i++) d2 += Q[j][i] * AQ[k][i]; Hm[j][k] = d2; Hm[k][j] = d2; } }
      var eg = jacobi(Hm, m), order = eg.val.map(function (v, t) { return t; }).sort(function (p, q) { return eg.val[p] - eg.val[q]; }), Q2 = [];
      for (j = 0; j < m; j++) { var col = order[j], nv = new Float64Array(n); for (k = 0; k < m; k++) { var cf = eg.vec[k][col]; if (cf) for (i = 0; i < n; i++) nv[i] += cf * Q[k][i]; } Q2.push(nv); }
      Q = Q2; lam = order.map(function (t) { return eg.val[t]; });
    }
    var modes = [], kk = Math.min(KEEP, m);
    for (j = 0; j < kk; j++) { var full = new Float64Array(N * N), mx = 0, sgn = 0; for (i = 0; i < n; i++) { if (Math.abs(Q[j][i]) > mx) { mx = Math.abs(Q[j][i]); sgn = Q[j][i] > 0 ? 1 : -1; } } for (i = 0; i < n; i++) full[cell[i]] = Q[j][i] / (mx * sgn); modes.push(full); }
    return { lam: lam.slice(0, kk), modes: modes, n: n };
  }
  function jacobi(A, m) {   // eigenvalues and eigenvectors of a small symmetric matrix
    var V = [], i, j, p, q, sweep;
    for (i = 0; i < m; i++) { V.push(new Float64Array(m)); V[i][i] = 1; }
    for (sweep = 0; sweep < 60; sweep++) {
      var off = 0; for (p = 0; p < m; p++) for (q = p + 1; q < m; q++) off += A[p][q] * A[p][q];
      if (off < 1e-22) break;
      for (p = 0; p < m; p++) for (q = p + 1; q < m; q++) {
        if (Math.abs(A[p][q]) < 1e-300) continue;
        var th = (A[q][q] - A[p][p]) / (2 * A[p][q]), t = (th >= 0 ? 1 : -1) / (Math.abs(th) + Math.sqrt(th * th + 1)), c = 1 / Math.sqrt(t * t + 1), s = t * c;
        for (i = 0; i < m; i++) { var aip = A[i][p], aiq = A[i][q]; A[i][p] = c * aip - s * aiq; A[i][q] = s * aip + c * aiq; }
        for (i = 0; i < m; i++) { var api = A[p][i], aqi = A[q][i]; A[p][i] = c * api - s * aqi; A[q][i] = s * api + c * aqi; }
        for (i = 0; i < m; i++) { var vip = V[i][p], viq = V[i][q]; V[i][p] = c * vip - s * viq; V[i][q] = s * vip + c * viq; }
      }
    }
    var val = []; for (i = 0; i < m; i++) val.push(A[i][i]);
    return { val: val, vec: V };
  }
  var Drum = { N: N, H: H, SHAPES: SHAPES, maskOf: maskOf, solve: solve, polyArea: polyArea, polyPerim: polyPerim };
  if (typeof module !== 'undefined' && module.exports) { module.exports = Drum; return; }
  root.DrumMath = Drum;

  // ===== the page
  var L = root.TRBLab, lab = document.getElementById('drum-lab'); if (!lab || !L) return;
  var $ = function (id) { return document.getElementById(id); };
  var view = $('dr-view'), cv = L.canvas($('dr-cv')), c = cv.c;
  var st = { key: 'square', mask: maskOf('square'), res: null, mode: 0, t: 0, strike: null, draw: false, paint: 1, sound: true, cache: {} };
  var actx = null;

  function compute() {
    st.res = st.key !== 'own' && st.cache[st.key] ? st.cache[st.key] : solve(st.mask);
    if (st.key !== 'own') st.cache[st.key] = st.res;
    st.mode = Math.min(st.mode, Math.max(0, st.res.lam.length - 1)); st.strike = null;
    thumbs(); readout();
  }
  var off = document.createElement('canvas'); off.width = N; off.height = N; var offx = off.getContext('2d');
  function rgbOf(v) {   // orange for up, blue for down, slate at rest
    var a = Math.pow(Math.min(1, Math.abs(v)), 0.75);
    return v >= 0 ? [53 + 202 * a, 86 + 90 * a, 107 - 70 * a] : [53 - 20 * a, 86 + 90 * a, 107 + 148 * a];
  }
  function color(v) { var q = rgbOf(v); return 'rgb(' + (q[0] | 0) + ',' + (q[1] | 0) + ',' + (q[2] | 0) + ')'; }
  function geom() { var s = Math.min(cv.w, cv.h) * 0.86 / 3, ox = (cv.w - 3 * s) / 2, oy = (cv.h - 3 * s) / 2; return { s: s, ox: ox, oy: oy, px: s * H }; }
  function field() {   // the height of every grid point right now
    var out = new Float64Array(N * N), r = st.res, i, k;
    if (!r || !r.lam.length) return out;
    if (st.strike) { var age = st.t - st.strike.t0; for (k = 0; k < r.lam.length; k++) { var amp = st.strike.amp[k] * Math.exp(-age * (0.5 + 0.12 * k)) * Math.cos(Math.sqrt(r.lam[k] / r.lam[0]) * 5 * age), md = r.modes[k]; if (Math.abs(amp) > 1e-4) for (i = 0; i < N * N; i++) out[i] += amp * md[i]; } }
    else { var cs = Math.cos(st.t * 3.2), m0 = r.modes[st.mode]; for (i = 0; i < N * N; i++) out[i] = cs * m0[i]; }
    return out;
  }
  function draw() {
    var g = geom(), f = field(), i, j;
    c.fillStyle = '#06111a'; c.fillRect(0, 0, cv.w, cv.h);
    c.fillStyle = 'rgba(120,170,200,.06)'; c.fillRect(g.ox, g.oy, 3 * g.s, 3 * g.s);
    if (st.draw || !st.res) { for (j = 0; j < N; j++) for (i = 0; i < N; i++) if (st.mask[j * N + i]) { c.fillStyle = '#35566b'; c.fillRect(g.ox + (i - 0.5) * g.px, g.oy + (N - 1 - j - 0.5) * g.px, g.px + 0.6, g.px + 0.6); } }
    else {   // paint the skin small, then let the browser smooth it up to size
      var im = offx.createImageData(N, N), dd = im.data; for (j = 0; j < N; j++) for (i = 0; i < N; i++) { var o = ((N - 1 - j) * N + i) * 4, rgb = st.mask[j * N + i] ? rgbOf(f[j * N + i]) : null; if (rgb) { dd[o] = rgb[0]; dd[o + 1] = rgb[1]; dd[o + 2] = rgb[2]; dd[o + 3] = 255; } }
      offx.putImageData(im, 0, 0); c.imageSmoothingEnabled = true; c.imageSmoothingQuality = 'high'; c.drawImage(off, g.ox - g.px / 2, g.oy - g.px / 2, N * g.px, N * g.px);
    }
    // the still lines of a pure tone: where the skin does not move
    if (!st.strike && st.res && st.res.modes.length) {
      var m0 = st.res.modes[st.mode]; c.strokeStyle = 'rgba(255,255,255,.75)'; c.lineWidth = 1.6; c.beginPath();
      for (j = 0; j < N - 1; j++) for (i = 0; i < N - 1; i++) {   // join the zero crossings on the sides of each little square
        var k0 = j * N + i, v = [m0[k0], m0[k0 + 1], m0[k0 + N + 1], m0[k0 + N]], x = g.ox + i * g.px, y = g.oy + (N - 1 - j) * g.px, cr = [];
        if (!(st.mask[k0] || st.mask[k0 + 1] || st.mask[k0 + N + 1] || st.mask[k0 + N])) continue;
        var corner = [[x, y], [x + g.px, y], [x + g.px, y - g.px], [x, y - g.px]], e;
        for (e = 0; e < 4; e++) { var a = v[e], b = v[(e + 1) % 4]; if (a * b < 0) { var t = a / (a - b), p = corner[e], q = corner[(e + 1) % 4]; cr.push([p[0] + t * (q[0] - p[0]), p[1] + t * (q[1] - p[1])]); } }
        if (cr.length >= 2) { c.moveTo(cr[0][0], cr[0][1]); c.lineTo(cr[1][0], cr[1][1]); } if (cr.length === 4) { c.moveTo(cr[2][0], cr[2][1]); c.lineTo(cr[3][0], cr[3][1]); }
      }
      c.stroke();
    }
    if (st.strike && st.t - st.strike.t0 < 0.5) { c.strokeStyle = 'rgba(255,212,121,' + (1 - (st.t - st.strike.t0) * 2) + ')'; c.lineWidth = 2; c.beginPath(); c.arc(st.strike.x, st.strike.y, 8 + (st.t - st.strike.t0) * 60, 0, 6.2832); c.stroke(); }
    var r = st.res, txt = !r || !r.lam.length ? 'Paint at least a few squares to make a drum' : st.draw ? 'Drawing: drag to ' + (st.paint ? 'add' : 'remove') + ' skin, then press “Hear this drum”' : st.strike ? 'Struck: all the tones ring together and die away' : 'Tone <b>' + (st.mode + 1) + '</b> · pitch <b>' + L.fmt(Math.sqrt(r.lam[st.mode] / r.lam[0]), 3) + '</b> × the lowest · white lines stay still';
    $('dr-hud').innerHTML = txt;
  }
  function thumbs() {
    var box = $('dr-modes'), r = st.res; box.innerHTML = '';
    if (!r) return;
    r.modes.forEach(function (md, k) {
      var b = document.createElement('button'), t = document.createElement('canvas'); b.type = 'button'; b.setAttribute('aria-pressed', k === st.mode && !st.strike); b.setAttribute('aria-label', 'Tone ' + (k + 1));
      t.width = N * 2; t.height = N * 2; var x = t.getContext('2d'), i, j;
      for (j = 0; j < N; j++) for (i = 0; i < N; i++) if (st.mask[j * N + i]) { x.fillStyle = color(md[j * N + i]); x.fillRect(i * 2, (N - 1 - j) * 2, 2, 2); }
      b.appendChild(t); b.appendChild(document.createTextNode((k + 1) + ' · ' + L.fmt(Math.sqrt(r.lam[k] / r.lam[0]), 2) + '×'));
      b.addEventListener('click', function () { st.mode = k; st.strike = null; thumbs(); readout(); tone([k]); });
      box.appendChild(b);
    });
  }
  function readout() {
    var r = st.res, s = SHAPES[st.key], area = 0, i; for (i = 0; i < N * N; i++) area += st.mask[i]; area *= H * H;
    var A = s ? (s.poly ? polyArea(s.poly) : s.area) : area, P = s ? (s.poly ? polyPerim(s.poly) : s.perim) : NaN, has = r && r.lam.length;
    $('dr-r-low').textContent = has ? L.fmt(r.lam[0], 3) : '–';
    $('dr-r-area').textContent = L.fmt(A, 2) + (s ? '' : ' (counted)');
    $('dr-r-perim').textContent = isFinite(P) ? L.fmt(P, 2) : '–';
    var lk = has ? r.lam[r.lam.length - 1] : 0, weyl = has ? A * lk / (4 * Math.PI) - (isFinite(P) ? P * Math.sqrt(lk) / (4 * Math.PI) : 0) : NaN;
    $('dr-r-weyl').textContent = has ? L.fmt(weyl, 1) + ' predicted, ' + r.lam.length + ' found' : '–';
    $('dr-list').innerHTML = has ? r.lam.map(function (v, k) { return '<li' + (k === st.mode && !st.strike ? ' class="on"' : '') + '><span>' + (k + 1) + '</span><b>' + L.fmt(v, 2) + '</b><i>' + L.fmt(Math.sqrt(v / r.lam[0]), 2) + '×</i></li>'; }).join('') : '';
  }
  // ----- sound: one sine wave per tone, pitch in proportion to the square root of its number
  function tone(ks, amps) {
    if (!st.sound || !st.res || !st.res.lam.length) return;
    try {
      actx = actx || new (root.AudioContext || root.webkitAudioContext)(); if (actx.state === 'suspended') actx.resume();
      var now = actx.currentTime, out = actx.createGain(); out.gain.value = 0.5 / Math.sqrt(ks.length); out.connect(actx.destination);
      ks.forEach(function (k, t) {
        var o = actx.createOscillator(), g = actx.createGain(), a = amps ? Math.abs(amps[t]) : 1, dec = amps ? 1.6 / (1 + 0.25 * k) : 1.4;
        o.type = 'sine'; o.frequency.value = 130.81 * Math.sqrt(st.res.lam[k] / st.res.lam[0]);
        g.gain.setValueAtTime(0, now); g.gain.linearRampToValueAtTime(0.9 * a, now + 0.008); g.gain.exponentialRampToValueAtTime(0.0008, now + dec);
        o.connect(g); g.connect(out); o.start(now); o.stop(now + dec + 0.05);
      });
    } catch (e) { }
  }
  function strikeAt(px, py) {
    var g = geom(), i = Math.round((px - g.ox) / g.px), j = N - 1 - Math.round((py - g.oy) / g.px), r = st.res;
    if (!r || !r.lam.length || i < 0 || j < 0 || i >= N || j >= N || !st.mask[j * N + i]) return;
    var amp = r.modes.map(function (m) { return m[j * N + i]; }), mx = Math.max.apply(null, amp.map(Math.abs)) || 1; amp = amp.map(function (v) { return v / mx * 0.8; });
    st.strike = { t0: st.t, amp: amp, x: px, y: py }; thumbs(); readout(); tone(amp.map(function (v, k) { return k; }), amp);
  }
  function paintAt(px, py) {
    var g = geom(), i = Math.round((px - g.ox) / g.px), j = N - 1 - Math.round((py - g.oy) / g.px), di, dj;
    for (dj = -1; dj <= 1; dj++) for (di = -1; di <= 1; di++) { var a = i + di, b = j + dj; if (a > 0 && b > 0 && a < N - 1 && b < N - 1) st.mask[b * N + a] = st.paint; }
    st.res = null;
  }
  var el = $('dr-cv'), down = false;
  function pos(e) { var r = el.getBoundingClientRect(); return [e.clientX - r.left, e.clientY - r.top]; }
  el.addEventListener('pointerdown', function (e) { var p = pos(e); down = true; try { el.setPointerCapture(e.pointerId); } catch (err) { } if (st.draw) paintAt(p[0], p[1]); else strikeAt(p[0], p[1]); });
  el.addEventListener('pointermove', function (e) { if (down && st.draw) { var p = pos(e); paintAt(p[0], p[1]); } });
  ['pointerup', 'pointercancel'].forEach(function (n) { el.addEventListener(n, function () { down = false; }); });
  el.addEventListener('keydown', function (e) { if (e.key === ' ' || e.key === 'Enter') { var g = geom(); strikeAt(g.ox + 1.5 * g.s, g.oy + 1.5 * g.s); e.preventDefault(); } if (e.key === 'ArrowRight' && st.res) { st.mode = Math.min(st.res.lam.length - 1, st.mode + 1); st.strike = null; thumbs(); readout(); tone([st.mode]); } if (e.key === 'ArrowLeft' && st.res) { st.mode = Math.max(0, st.mode - 1); st.strike = null; thumbs(); readout(); tone([st.mode]); } });
  function pick(key) {
    st.key = key; st.draw = false; $('dr-drawbox').hidden = true; if (key !== 'own') st.mask = maskOf(key);
    Array.prototype.forEach.call($('dr-shapes').querySelectorAll('button'), function (b) { b.setAttribute('aria-pressed', b.dataset.shape === key); });
    compute();
  }
  $('dr-shapes').addEventListener('click', function (e) { var b = e.target.closest('button'); if (!b) return; if (b.dataset.shape === 'own') { st.key = 'own'; st.draw = true; st.res = null; $('dr-drawbox').hidden = false; Array.prototype.forEach.call(this.querySelectorAll('button'), function (x) { x.setAttribute('aria-pressed', x === b); }); $('dr-modes').innerHTML = ''; readout(); } else pick(b.dataset.shape); });
  $('dr-paint').addEventListener('click', function (e) { var b = e.target.closest('button'); if (!b) return; st.paint = +b.dataset.p; Array.prototype.forEach.call(this.querySelectorAll('button'), function (x) { x.setAttribute('aria-pressed', x === b); }); });
  $('dr-clear').addEventListener('click', function () { st.mask = new Uint8Array(N * N); st.res = null; $('dr-modes').innerHTML = ''; readout(); });
  $('dr-done').addEventListener('click', function () { st.draw = false; compute(); if (st.res.lam.length) { var g = geom(); tone([0]); } });
  $('dr-strike').addEventListener('click', function () { var g = geom(), k, best = 0, bi = 0; if (!st.res) return; for (k = 0; k < N * N; k++) if (st.mask[k] && Math.abs(st.res.modes[0][k]) > best) { best = Math.abs(st.res.modes[0][k]); bi = k; } strikeAt(g.ox + (bi % N) * g.px, g.oy + (N - 1 - ((bi / N) | 0)) * g.px); });
  $('dr-scale').addEventListener('click', function () { if (!st.res) return; var r = st.res, k = 0; (function next() { if (k >= r.lam.length || st.res !== r) return; st.mode = k; st.strike = null; thumbs(); readout(); tone([k]); k++; setTimeout(next, 420); })(); });
  $('dr-sound').addEventListener('change', function () { st.sound = this.checked; });
  $('dr-twins').addEventListener('click', function () {
    var a = st.cache.twinA || (st.cache.twinA = solve(maskOf('twinA'))), b = st.cache.twinB || (st.cache.twinB = solve(maskOf('twinB'))), worst = 0;
    $('dr-twin-body').innerHTML = a.lam.map(function (v, k) { worst = Math.max(worst, Math.abs(v - b.lam[k])); return '<tr><td>' + (k + 1) + '</td><td>' + v.toFixed(6) + '</td><td>' + b.lam[k].toFixed(6) + '</td></tr>'; }).join('');
    $('dr-twin-note').textContent = 'Largest difference between the two columns: ' + worst.toExponential(1) + '. That is rounding in the last digits the computer keeps; the two lists are the same.';
    $('dr-twin-tbl').hidden = false;
  });
  root.DrumLab = { state: st, pick: pick };
  compute();
  L.loop(function (dt) { st.t += dt; draw(); }, view);
})(typeof window !== 'undefined' ? window : this);
