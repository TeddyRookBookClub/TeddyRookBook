/* Light Knots (/science-lab/light-knots/). Scene 1: the Hopf circles, drawn by flattening the 3-sphere into ordinary
   space. Scene 2: the knot of light, an exact solution of Maxwell's equations whose electric and magnetic field lines
   are those circles (A. F. Rañada, 1989). Units: the speed of light is 1 and the pulse is 1 unit wide at its tightest. */
(function () {
  'use strict';
  var L = window.TRBLab, S = window.S3, root = document.getElementById('knots-lab'); if (!root || !L || !S) return;
  var $ = function (id) { return document.getElementById(id); };
  var view = $('lk-view'), cv = L.canvas($('lk-cv')), c = cv.c;
  var st = { scene: 'circles', yaw: 0.6, pitch: 0.35, spin: !L.reduced, lat: 60, n: 12, tori: false, roll: 0, rollOn: false, t: 0, play: false, showE: true, showB: true, showS: false, lines: 7, dirty: true };
  var drag = null, cache = null;

  /* The knot of light: F = E + iB at the point (x, y, z) and time t. Returns [Ex, Ey, Ez, Bx, By, Bz]. */
  function field(x, y, z, t) {
    var p = x * x + y * y + z * z - t * t + 1, q = 2 * t, p2 = p * p - q * q, q2 = 2 * p * q, dr = p2 * p - q2 * q, di = p2 * q + q2 * p, dn = dr * dr + di * di;
    var ir = dr / dn, ii = -di / dn, u = t - z;
    var a2r = x * x - y * y, a2i = -2 * x * y, b2r = u * u - 1, b2i = -2 * u, abr = x * u - y, abi = -x - y * u;
    var n1r = a2r - b2r, n1i = a2i - b2i, n2r = -(a2i + b2i), n2i = a2r + b2r, n3r = -2 * abr, n3i = -2 * abi;
    return [n1r * ir - n1i * ii, n2r * ir - n2i * ii, n3r * ir - n3i * ii, n1r * ii + n1i * ir, n2r * ii + n2i * ir, n3r * ii + n3i * ir];
  }
  /* Follow one field line from a starting point until it closes. which: 0 electric, 1 magnetic, 2 energy flow. */
  function trace(p0, t, which, scale) {
    var pts = [p0.slice()], p = p0.slice(), h = 0.035 * scale, i, k;
    function dir(q) {
      var f = field(q[0], q[1], q[2], t), v = which === 0 ? [f[0], f[1], f[2]] : which === 1 ? [f[3], f[4], f[5]] : [f[1] * f[5] - f[2] * f[4], f[2] * f[3] - f[0] * f[5], f[0] * f[4] - f[1] * f[3]];
      var n = Math.hypot(v[0], v[1], v[2]) || 1; return [v[0] / n, v[1] / n, v[2] / n];
    }
    for (i = 0; i < 1400; i++) {
      var k1 = dir(p), m = [p[0] + h / 2 * k1[0], p[1] + h / 2 * k1[1], p[2] + h / 2 * k1[2]], k2 = dir(m);
      p = [p[0] + h * k2[0], p[1] + h * k2[1], p[2] + h * k2[2]]; pts.push(p);
      if (i > 20 && Math.hypot(p[0] - p0[0], p[1] - p0[1], p[2] - p0[2]) < h * 1.2) { pts.push(p0.slice()); return { pts: pts, closed: true }; }
      if (Math.hypot(p[0], p[1], p[2]) > 40 * scale) break;
    }
    return { pts: pts, closed: false };
  }
  /* Carry a point along with the light: it moves at the speed of light in the direction the energy flows. */
  function carry(p, t1) {
    var n = Math.max(1, Math.ceil(Math.abs(t1) / 0.01)), dt = t1 / n, t = 0, i, q = p.slice();
    function vel(q, t) { var f = field(q[0], q[1], q[2], t), s = [f[1] * f[5] - f[2] * f[4], f[2] * f[3] - f[0] * f[5], f[0] * f[4] - f[1] * f[3]], u = f[0] * f[0] + f[1] * f[1] + f[2] * f[2] || 1; return [s[0] / u, s[1] / u, s[2] / u]; }
    for (i = 0; i < n; i++) { var k1 = vel(q, t), m = [q[0] + dt / 2 * k1[0], q[1] + dt / 2 * k1[1], q[2] + dt / 2 * k1[2]], k2 = vel(m, t + dt / 2); q = [q[0] + dt * k2[0], q[1] + dt * k2[1], q[2] + dt * k2[2]]; t += dt; }
    return q;
  }
  /* How many times two closed loops wind through each other (Gauss's linking integral). */
  function linking(A, B) {
    var s = 0, i, j, n = A.length - 1, m = B.length - 1;
    for (i = 0; i < n; i++) for (j = 0; j < m; j++) {
      var a = A[i], b = B[j], da = [A[i + 1][0] - a[0], A[i + 1][1] - a[1], A[i + 1][2] - a[2]], db = [B[j + 1][0] - b[0], B[j + 1][1] - b[1], B[j + 1][2] - b[2]];
      var r = [a[0] + da[0] / 2 - b[0] - db[0] / 2, a[1] + da[1] / 2 - b[1] - db[1] / 2, a[2] + da[2] / 2 - b[2] - db[2] / 2], R = Math.hypot(r[0], r[1], r[2]);
      s += (r[0] * (da[1] * db[2] - da[2] * db[1]) + r[1] * (da[2] * db[0] - da[0] * db[2]) + r[2] * (da[0] * db[1] - da[1] * db[0])) / (R * R * R);
    }
    return s / (4 * Math.PI);
  }

  // ----- drawing: a simple turning camera
  function camera(scale, ctr) {
    ctr = ctr || [0, 0, 0];
    var w = cv.w, h = cv.h, cy = Math.cos(st.yaw), sy = Math.sin(st.yaw), cp = Math.cos(st.pitch), sp = Math.sin(st.pitch), sc = Math.min(w, h) * 0.2 / scale, D = 9 * scale;
    return function (p0) { var p = [p0[0] - ctr[0], p0[1] - ctr[1], p0[2] - ctr[2]], x = p[0] * cy + p[1] * sy, y = -p[0] * sy + p[1] * cy, z = p[2], y2 = y * cp - z * sp, z2 = y * sp + z * cp, k = D / (D + y2); return y2 < -D * 0.9 ? null : [w / 2 + sc * x * k, h / 2 - sc * z2 * k, y2]; };
  }
  function strokeLoop(P, pts, color, width) {
    var i, prev = null, zs = 0, n = 0;
    c.beginPath();
    for (i = 0; i < pts.length; i++) { var q = P(pts[i]); if (q && prev && Math.abs(q[0] - prev[0]) < cv.w) { c.moveTo(prev[0], prev[1]); c.lineTo(q[0], q[1]); zs += q[2]; n++; } prev = q; }
    c.strokeStyle = color; c.lineWidth = width; c.stroke();
  }
  function hue(phi) { return 'hsl(' + Math.round(((phi / (2 * Math.PI)) % 1 + 1) % 1 * 360) + ',85%,65%)'; }

  function drawCircles() {
    var P = camera(1.45), lats = st.tori ? [25, 52, 80, 108] : [st.lat], R = S.rot(0, 3, st.roll), items = [], i, k;
    lats.forEach(function (lat, li) {
      var n = st.tori ? Math.max(6, Math.round(st.n * 0.75)) : st.n;
      for (i = 0; i < n; i++) {
        var phi = 2 * Math.PI * i / n, pts = [], ok = true;
        for (k = 0; k <= 96; k++) { var q = S.stereo(S.mapply(R, S.hopf(lat * Math.PI / 180, phi, 2 * Math.PI * k / 96))); if (Math.hypot(q[0], q[1], q[2]) > 9) { ok = false; } pts.push(q); }
        items.push({ pts: pts, col: st.tori ? 'hsl(' + [45, 160, 205, 320][li] + ',80%,' + (58 + 10 * Math.sin(phi)) + '%)' : hue(phi), big: !ok });
      }
    });
    items.forEach(function (it) { c.globalAlpha = it.big ? 0.45 : 0.95; strokeLoop(P, it.pts, it.col, 2); });
    c.globalAlpha = 1;
    // the small globe: each circle is one point of an ordinary sphere
    var gx = 62, gy = cv.h - 62, gr = 44;
    c.fillStyle = 'rgba(11,27,39,.9)'; c.strokeStyle = 'rgba(120,170,200,.5)'; c.lineWidth = 1; c.beginPath(); c.arc(gx, gy, gr, 0, 6.2832); c.fill(); c.stroke();
    c.beginPath(); c.ellipse(gx, gy, gr, gr * 0.3, 0, 0, 6.2832); c.stroke();
    lats.forEach(function (lat, li) {
      var n = st.tori ? Math.max(6, Math.round(st.n * 0.75)) : st.n, th = lat * Math.PI / 180;
      for (i = 0; i < n; i++) { var phi = 2 * Math.PI * i / n, x = Math.sin(th) * Math.cos(phi), y = Math.sin(th) * Math.sin(phi), z = Math.cos(th); c.globalAlpha = y > 0 ? 0.4 : 1; c.fillStyle = st.tori ? 'hsl(' + [45, 160, 205, 320][li] + ',80%,62%)' : hue(phi); c.beginPath(); c.arc(gx + gr * x, gy - gr * (z * 0.954 - y * 0.3), 3, 0, 6.2832); c.fill(); }
    });
    c.globalAlpha = 1; c.fillStyle = '#8fb3c6'; c.font = '11px system-ui, sans-serif'; c.textAlign = 'center'; c.fillText('one dot = one circle', gx, gy - gr - 8);
    $('lk-hud').innerHTML = (st.tori ? 'Four rings of dots on the globe make <b>four nested doughnuts</b>' : '<b>' + st.n + '</b> circles from one ring of the globe') + ' · every pair is linked <b>once</b>';
  }

  function rebuild() {
    var scale = Math.sqrt(1 + st.t * st.t), t = st.t, lines = { E: [], B: [], S: [] }, i;
    for (i = 0; i < st.lines; i++) {
      var r0 = 0.35 + 1.5 * i / Math.max(1, st.lines - 1), seedE = carry([0, r0, 0], t), seedB = carry([r0, 0, 0], t);   // each family has one straight line (x for electric, y for magnetic), so start off it
      if (st.showE) lines.E.push(trace(seedE, t, 0, scale));
      if (st.showB) lines.B.push(trace(seedB, t, 1, scale));
      if (st.showS && i % 2 === 0) lines.S.push(trace(seedE, t, 2, scale));
    }
    var a = trace(carry([0, 0.5, 0], t), t, 0, scale), b = trace(carry([0, 1.3, 0], t), t, 0, scale), bm = trace(carry([0.8, 0, 0], t), t, 1, scale);
    cache = { lines: lines, scale: scale, linkEE: a.closed && b.closed ? linking(a.pts, b.pts) : NaN, linkEB: a.closed && bm.closed ? linking(a.pts, bm.pts) : NaN, center: carry([0, 0, 0.001], t) };
    var mid = [0, 0, 0], cnt = 0; ['E', 'B'].forEach(function (k) { lines[k].forEach(function (l) { l.pts.forEach(function (q) { mid[0] += q[0]; mid[1] += q[1]; mid[2] += q[2]; cnt++; }); }); }); cache.mid = cnt ? [mid[0] / cnt, mid[1] / cnt, mid[2] / cnt] : [0, 0, st.t];
    st.dirty = false;
    var f = field(0.7, 0.2, 0.1 + t, t), eb = f[0] * f[3] + f[1] * f[4] + f[2] * f[5], e2 = f[0] * f[0] + f[1] * f[1] + f[2] * f[2], b2 = f[3] * f[3] + f[4] * f[4] + f[5] * f[5];
    $('lk-r-t').textContent = L.fmt(t, 2); $('lk-r-size').textContent = L.fmt(scale, 2) + ' × its tightest';
    $('lk-r-ee').textContent = isFinite(cache.linkEE) ? L.fmt(Math.abs(cache.linkEE), 3) : '–'; $('lk-r-eb').textContent = isFinite(cache.linkEB) ? L.fmt(Math.abs(cache.linkEB), 3) : '–';
    $('lk-r-perp').textContent = Math.abs(eb / e2) < 5e-7 ? 'yes' : 'no'; $('lk-r-eq').textContent = Math.abs(1 - b2 / e2) < 1e-6 ? 'yes' : 'no';
  }
  function drawKnot() {
    if (st.dirty || !cache) rebuild();
    var P = camera(cache.scale * 1.35, cache.mid);
    cache.lines.S.forEach(function (l) { c.globalAlpha = 0.7; strokeLoop(P, l.pts, '#63e6be', 1.4); });
    cache.lines.B.forEach(function (l, i) { c.globalAlpha = 0.9; strokeLoop(P, l.pts, 'hsl(205,90%,' + (55 + i * 3) + '%)', 1.9); });
    cache.lines.E.forEach(function (l, i) { c.globalAlpha = 0.95; strokeLoop(P, l.pts, 'hsl(42,100%,' + (55 + i * 3) + '%)', 1.9); });
    c.globalAlpha = 1;
    $('lk-hud').innerHTML = 'Time <b>' + L.fmt(st.t, 2) + '</b> · <span style="color:#ffd479">electric</span> and <span style="color:#74c0fc">magnetic</span> lines' + (st.showS ? ' · <span style="color:#63e6be">energy flow</span>' : '');
  }
  function step(dt) {
    if (st.spin && !drag) st.yaw += dt * 0.25;
    if (st.scene === 'circles' && st.rollOn) st.roll += dt * 0.35;
    if (st.scene === 'knot' && st.play) { st.t += dt * 0.35; if (st.t > 2) { st.t = 2; st.play = false; $('lk-play').textContent = '▶ Play'; } $('lk-t').value = Math.round(st.t * 100); st.dirty = true; }
    var w = cv.w, h = cv.h, g = c.createRadialGradient(w / 2, h / 2, 10, w / 2, h / 2, Math.max(w, h) * 0.7); g.addColorStop(0, '#0a1a28'); g.addColorStop(1, '#03080d'); c.fillStyle = g; c.fillRect(0, 0, w, h);
    c.lineCap = 'round';
    if (st.scene === 'circles') drawCircles(); else drawKnot();
  }

  // ----- controls
  var el = $('lk-cv');
  el.addEventListener('pointerdown', function (e) { drag = { x: e.clientX, y: e.clientY }; try { el.setPointerCapture(e.pointerId); } catch (err) { } });
  el.addEventListener('pointermove', function (e) { if (!drag) return; st.yaw += (e.clientX - drag.x) * 0.008; st.pitch = Math.max(-1.5, Math.min(1.5, st.pitch + (e.clientY - drag.y) * 0.008)); drag = { x: e.clientX, y: e.clientY }; });
  ['pointerup', 'pointercancel'].forEach(function (n) { el.addEventListener(n, function () { drag = null; }); });
  el.addEventListener('keydown', function (e) { var k = e.key; if (k === 'ArrowLeft') st.yaw -= 0.1; else if (k === 'ArrowRight') st.yaw += 0.1; else if (k === 'ArrowUp') st.pitch = Math.min(1.5, st.pitch + 0.1); else if (k === 'ArrowDown') st.pitch = Math.max(-1.5, st.pitch - 0.1); else if (k === ' ') $('lk-spin').click(); else return; e.preventDefault(); });
  $('lk-spin').addEventListener('click', function () { st.spin = !st.spin; this.textContent = st.spin ? '❚❚' : '▶'; this.setAttribute('aria-label', st.spin ? 'Stop the slow spin' : 'Start the slow spin'); });
  $('lk-spin').textContent = st.spin ? '❚❚' : '▶';
  $('lk-scene').addEventListener('click', function (e) {
    var b = e.target.closest('button'); if (!b) return; st.scene = b.dataset.scene;
    Array.prototype.forEach.call(this.querySelectorAll('button'), function (x) { x.setAttribute('aria-pressed', x === b); });
    $('lk-c-circles').hidden = st.scene !== 'circles'; $('lk-c-knot').hidden = st.scene !== 'knot'; $('lk-note').textContent = NOTES[st.scene]; st.dirty = true;
  });
  $('lk-lat').addEventListener('input', function () { st.lat = +this.value; st.tori = false; $('lk-tori').setAttribute('aria-pressed', 'false'); $('lk-lat-o').textContent = this.value + '° from the top'; });
  $('lk-n').addEventListener('input', function () { st.n = +this.value; $('lk-n-o').textContent = this.value; });
  $('lk-tori').addEventListener('click', function () { st.tori = !st.tori; this.setAttribute('aria-pressed', st.tori); });
  $('lk-roll').addEventListener('change', function () { st.rollOn = this.checked; });
  $('lk-t').addEventListener('input', function () { st.t = +this.value / 100; st.dirty = true; });
  $('lk-play').addEventListener('click', function () { if (st.t >= 2) st.t = 0; st.play = !st.play; this.textContent = st.play ? '❚❚ Pause' : '▶ Play'; });
  [['lk-e', 'showE'], ['lk-b', 'showB'], ['lk-s', 'showS']].forEach(function (p) { $(p[0]).addEventListener('change', function () { st[p[1]] = this.checked; st.dirty = true; }); });
  $('lk-lines').addEventListener('input', function () { st.lines = +this.value; $('lk-lines-o').textContent = this.value; st.dirty = true; });
  var NOTES = { circles: 'Each colored circle here comes from one dot on the small globe. Drag to turn the picture.', knot: 'A pulse of light whose electric and magnetic field lines are all closed loops, each linked with every other. Press play and watch it spread while the links hold.' };
  $('lk-note').textContent = NOTES.circles; $('lk-lat-o').textContent = st.lat + '° from the top'; $('lk-n-o').textContent = st.n; $('lk-lines-o').textContent = st.lines;
  window.LightKnots = { state: st, field: field, trace: trace, linking: linking, carry: carry };
  L.loop(step, view);
})();
