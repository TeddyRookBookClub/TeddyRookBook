/* No Charge Left Over (/science-lab/closed-universe-charge/). Electric field lines of point charges in a closed
   two-dimensional universe (the surface of a globe), beside the same charges on an endless flat sheet.
   On the globe the field of a charge q at c, felt at p, is q (p cos g - c) / (1 - cos g), where g is the angle between
   p and c. This is Gauss's law for a surface: it already includes the charge's own share of an even background. */
(function (root) {
  'use strict';
  function dot(a, b) { return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]; }
  function unit(a) { var n = Math.hypot(a[0], a[1], a[2]) || 1; return [a[0] / n, a[1] / n, a[2] / n]; }
  function fieldSphere(p, charges) {
    var e = [0, 0, 0], i;
    for (i = 0; i < charges.length; i++) { var c = charges[i].p, cg = dot(p, c), k = charges[i].q / Math.max(1e-9, 1 - cg); e[0] += k * (p[0] * cg - c[0]); e[1] += k * (p[1] * cg - c[1]); e[2] += k * (p[2] * cg - c[2]); }
    return e;
  }
  function fieldFlat(p, charges) {
    var e = [0, 0], i; for (i = 0; i < charges.length; i++) { var dx = p[0] - charges[i].p[0], dy = p[1] - charges[i].p[1], r2 = dx * dx + dy * dy || 1e-9; e[0] += charges[i].q * dx / r2; e[1] += charges[i].q * dy / r2; }
    return e;
  }
  /* Follow a field line on the globe from p. sign +1 follows the field, -1 runs it backward. Stops at a charge of the
     opposite kind (ends: 'charge'), where the field fades out (ends: 'fade'), or after too many steps. */
  function traceSphere(p0, charges, sign) {
    var p = p0.slice(), pts = [p], h = 0.02, i, j;
    for (i = 0; i < 900; i++) {
      var e = fieldSphere(p, charges), n = Math.hypot(e[0], e[1], e[2]); if (n < 0.02) return { pts: pts, end: 'fade' };
      var m = unit([p[0] + sign * h / 2 * e[0] / n, p[1] + sign * h / 2 * e[1] / n, p[2] + sign * h / 2 * e[2] / n]), e2 = fieldSphere(m, charges), n2 = Math.hypot(e2[0], e2[1], e2[2]) || 1;
      p = unit([p[0] + sign * h * e2[0] / n2, p[1] + sign * h * e2[1] / n2, p[2] + sign * h * e2[2] / n2]); pts.push(p);
      for (j = 0; j < charges.length; j++) if (charges[j].q * sign < 0 && dot(p, charges[j].p) > 0.9992) return { pts: pts, end: 'charge', at: j };
    }
    return { pts: pts, end: 'long' };
  }
  function traceFlat(p0, charges, sign, lim) {
    var p = p0.slice(), pts = [p], h = 0.02, i, j;
    for (i = 0; i < 1500; i++) {
      var e = fieldFlat(p, charges), n = Math.hypot(e[0], e[1]) || 1, m = [p[0] + sign * h / 2 * e[0] / n, p[1] + sign * h / 2 * e[1] / n], e2 = fieldFlat(m, charges), n2 = Math.hypot(e2[0], e2[1]) || 1;
      p = [p[0] + sign * h * e2[0] / n2, p[1] + sign * h * e2[1] / n2]; pts.push(p);
      if (Math.abs(p[0]) > lim || Math.abs(p[1]) > lim) return { pts: pts, end: 'away' };
      for (j = 0; j < charges.length; j++) if (charges[j].q * sign < 0 && Math.hypot(p[0] - charges[j].p[0], p[1] - charges[j].p[1]) < 0.035) return { pts: pts, end: 'charge', at: j };
    }
    return { pts: pts, end: 'long' };
  }
  var Charge = { fieldSphere: fieldSphere, fieldFlat: fieldFlat, traceSphere: traceSphere, traceFlat: traceFlat, unit: unit, dot: dot };
  if (typeof module !== 'undefined' && module.exports) { module.exports = Charge; return; }

  // ===== the page
  var L = root.TRBLab, lab = document.getElementById('charge-lab'); if (!lab || !L) return;
  var $ = function (id) { return document.getElementById(id); };
  var view = $('cu-view'), cv = L.canvas($('cu-cv')), c = cv.c, PER = 12;
  function ll(lat, lon) { var a = lat * Math.PI / 180, b = lon * Math.PI / 180; return [Math.cos(a) * Math.sin(b), Math.sin(a), Math.cos(a) * Math.cos(b)]; }
  var PRESETS = {
    one: [{ p: ll(15, -10), q: 1 }],
    pair: [{ p: ll(15, -35), q: 1 }, { p: ll(-5, 40), q: -1 }],
    three: [{ p: ll(30, -40), q: 1 }, { p: ll(-30, -30), q: 1 }, { p: ll(5, 45), q: -1 }],
    four: [{ p: ll(35, -40), q: 1 }, { p: ll(-35, 40), q: 1 }, { p: ll(35, 40), q: -1 }, { p: ll(-35, -40), q: -1 }]
  };
  var st = { world: 'sphere', charges: [], missing: 'point', yaw: 0, pitch: 0.25, spin: false, lines: null, dirty: true, grab: null, drag: null };
  function load(k) { st.charges = PRESETS[k].map(function (q) { return { p: q.p.slice(), q: q.q }; }); st.dirty = true; }
  load('one');

  function total() { return st.charges.reduce(function (s, q) { return s + q.q; }, 0); }
  /* The charges the field is drawn for. If the total is not zero on the globe, either a ghost charge is added opposite
     the middle of the leftover charge, or (missing = 'spread') nothing is added: the formula's even background does the job. */
  function effective() {
    var Q = total(), list = st.charges.slice();
    if (st.world === 'sphere' && Q !== 0 && st.missing === 'point') {
      var m = [0, 0, 0]; st.charges.forEach(function (q) { var w = q.q * (Q > 0 ? 1 : -1); if (w > 0) { m[0] += q.p[0]; m[1] += q.p[1]; m[2] += q.p[2]; } });
      if (Math.hypot(m[0], m[1], m[2]) < 1e-6) m = [0, 0, 1];
      var u = unit(m); list.push({ p: [-u[0], -u[1], -u[2]], q: -Q, ghost: true });
    }
    return list;
  }
  function rebuild() {
    var eff = effective(), lines = [], out = 0, arrive = 0, away = 0, fade = 0, k, a;
    if (st.world === 'sphere') {
      eff.forEach(function (q) {
        var n = Math.round(Math.abs(q.q) * PER), back = q.q < 0; if (back) return;
        // a small ring of starting points around the charge
        var ref = Math.abs(q.p[1]) < 0.9 ? [0, 1, 0] : [1, 0, 0], e1 = unit([ref[1] * q.p[2] - ref[2] * q.p[1], ref[2] * q.p[0] - ref[0] * q.p[2], ref[0] * q.p[1] - ref[1] * q.p[0]]), e2 = [q.p[1] * e1[2] - q.p[2] * e1[1], q.p[2] * e1[0] - q.p[0] * e1[2], q.p[0] * e1[1] - q.p[1] * e1[0]];
        for (k = 0; k < n; k++) { a = 2 * Math.PI * (k + 0.5) / n; var s = unit([q.p[0] + 0.045 * (Math.cos(a) * e1[0] + Math.sin(a) * e2[0]), q.p[1] + 0.045 * (Math.cos(a) * e1[1] + Math.sin(a) * e2[1]), q.p[2] + 0.045 * (Math.cos(a) * e1[2] + Math.sin(a) * e2[2])]), t = traceSphere(s, eff, back ? -1 : 1); t.ghost = !!q.ghost; lines.push(t); if (!back && !q.ghost) out++; if (t.end === 'charge' && !eff[t.at].ghost && !q.ghost) arrive++; else if (t.end === 'fade') fade++; }
      });
    } else {
      st.charges.forEach(function (q) {
        var n = Math.round(Math.abs(q.q) * PER), back = q.q < 0; if (back && total() >= 0) return;
        for (k = 0; k < n; k++) { a = 2 * Math.PI * (k + 0.5) / n; var t = traceFlat([q.p[0] + 0.045 * Math.cos(a), q.p[1] + 0.045 * Math.sin(a)], st.charges, back ? -1 : 1, 3.2); lines.push(t); if (!back) out++; if (t.end === 'charge') arrive++; else if (t.end === 'away') away++; }
      });
    }
    st.lines = { list: lines, eff: eff, out: out, arrive: arrive, away: away, fade: fade }; st.dirty = false; readout();
  }
  function readout() {
    var Q = total(), s = st.lines, ghost = s.eff.filter(function (q) { return q.ghost; })[0];
    $('cu-r-q').textContent = (Q > 0 ? '+' : Q < 0 ? '−' : '') + Math.abs(Q);
    $('cu-r-out').textContent = String(s.out); $('cu-r-in').textContent = String(s.arrive);
    $('cu-r-loose').textContent = st.world === 'flat' ? s.away + ' run off to infinity' : st.missing === 'spread' && Q !== 0 ? s.fade + ' end on the spread-out charge' : ghost ? Math.round(Math.abs(ghost.q) * PER) + (ghost.q < 0 ? ' end on the ghost' : ' start on the ghost') : '0';
    var v = $('cu-verdict');
    if (st.world === 'flat') v.innerHTML = Q === 0 ? '<b>Balanced.</b> Every line that starts on a + ends on a −, but on an endless sheet it would not have to.' : '<b>Allowed.</b> The total charge is ' + (Q > 0 ? '+' : '−') + Math.abs(Q) + ', and the leftover lines simply run off forever. An endless space can hold any total charge.';
    else v.innerHTML = Q === 0 ? '<b>Balanced.</b> Every line that leaves a + arrives at a −. This is the only kind of arrangement a closed universe allows.' : '<b>Not possible as it stands.</b> The total is ' + (Q > 0 ? '+' : '−') + Math.abs(Q) + ', so ' + Math.abs(Q) * PER + ' lines have nowhere to end. ' + (st.missing === 'point' ? 'The hollow circle is a ghost charge of ' + (Q > 0 ? '−' : '+') + Math.abs(Q) + ': the least that must exist somewhere.' : 'Here the missing ' + (Q > 0 ? '−' : '+') + Math.abs(Q) + ' is spread evenly over the whole globe, and the lines end on it.');
  }

  // ----- drawing
  function rotM() { var cy = Math.cos(st.yaw), sy = Math.sin(st.yaw), cp = Math.cos(st.pitch), sp = Math.sin(st.pitch); return function (p) { var x = p[0] * cy + p[2] * sy, z = -p[0] * sy + p[2] * cy, y = p[1] * cp - z * sp, z2 = p[1] * sp + z * cp; return [x, y, z2]; }; }
  function unrot(x, y, z) { var cy = Math.cos(st.yaw), sy = Math.sin(st.yaw), cp = Math.cos(st.pitch), sp = Math.sin(st.pitch), y1 = y * cp + z * sp, z1 = -y * sp + z * cp; return [x * cy - z1 * sy, y1, x * sy + z1 * cy]; }
  function draw() {
    if (st.dirty) rebuild();
    var w = cv.w, h = cv.h, cx = w / 2, cy = h / 2, R = Math.min(w, h) * 0.42, s = st.lines, i;
    c.fillStyle = '#06111a'; c.fillRect(0, 0, w, h); c.lineCap = 'round';
    function marker(x, y, q, ghost, dim) {
      c.globalAlpha = dim ? 0.35 : 1; c.beginPath(); c.arc(x, y, 11, 0, 6.2832);
      if (ghost) { c.strokeStyle = q.q > 0 ? '#ff8787' : '#74c0fc'; c.lineWidth = 2; c.setLineDash([4, 3]); c.stroke(); c.setLineDash([]); c.fillStyle = c.strokeStyle; }
      else { c.fillStyle = q.q > 0 ? '#e03131' : '#1c7ed6'; c.fill(); c.strokeStyle = '#fff'; c.lineWidth = 1.5; c.stroke(); c.fillStyle = '#fff'; }
      c.font = '700 15px system-ui, sans-serif'; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText(q.q > 0 ? '+' : '−', x, y + 0.5); c.textBaseline = 'alphabetic'; c.globalAlpha = 1;
    }
    if (st.world === 'sphere') {
      var M = rotM(), g = c.createRadialGradient(cx - R * 0.35, cy - R * 0.35, R * 0.1, cx, cy, R); g.addColorStop(0, '#173246'); g.addColorStop(1, '#0a1a26'); c.fillStyle = g; c.beginPath(); c.arc(cx, cy, R, 0, 6.2832); c.fill();
      // a faint grid so the turning shows
      c.strokeStyle = 'rgba(120,170,200,.13)'; c.lineWidth = 1; for (var la = -60; la <= 60; la += 30) { c.beginPath(); for (i = 0; i <= 72; i++) { var q0 = M(ll(la, i * 5)); if (q0[2] > 0) { if (i && M(ll(la, (i - 1) * 5))[2] > 0) c.lineTo(cx + R * q0[0], cy - R * q0[1]); else c.moveTo(cx + R * q0[0], cy - R * q0[1]); } } c.stroke(); }
      [0, 1].forEach(function (front) {   // back of the globe first, dimmer
        s.list.forEach(function (ln) {
          c.strokeStyle = front ? (ln.ghost ? 'rgba(255,212,121,.95)' : 'rgba(255,212,121,.9)') : 'rgba(255,212,121,.2)'; c.lineWidth = front ? 1.6 : 1.1; c.beginPath(); var prev = null;
          for (i = 0; i < ln.pts.length; i += 2) { var q = M(ln.pts[i]), on = (q[2] > 0) === !!front; if (on && prev) c.lineTo(cx + R * q[0], cy - R * q[1]); else if (on) c.moveTo(cx + R * q[0], cy - R * q[1]); prev = on; }
          c.stroke();
          if (front && ln.pts.length > 30) { var k = Math.floor(ln.pts.length * 0.45), a = M(ln.pts[k]), b = M(ln.pts[k + 3] || ln.pts[k]); if (a[2] > 0.15) arrow(cx + R * a[0], cy - R * a[1], cx + R * b[0], cy - R * b[1]); }
        });
        s.eff.forEach(function (q) { var m = M(q.p); if ((m[2] > 0) === !!front) marker(cx + R * m[0], cy - R * m[1], q, q.ghost, !front); });
        if (!front) { c.fillStyle = 'rgba(10,26,38,.35)'; c.beginPath(); c.arc(cx, cy, R, 0, 6.2832); c.fill(); }
      });
      c.strokeStyle = 'rgba(160,200,225,.55)'; c.lineWidth = 1.5; c.beginPath(); c.arc(cx, cy, R, 0, 6.2832); c.stroke();
    } else {
      var sc = Math.min(w, h) / 5.2;
      c.strokeStyle = 'rgba(120,170,200,.1)'; c.lineWidth = 1; for (i = -6; i <= 6; i++) { c.beginPath(); c.moveTo(cx + i * sc * 0.5, 0); c.lineTo(cx + i * sc * 0.5, h); c.moveTo(0, cy + i * sc * 0.5); c.lineTo(w, cy + i * sc * 0.5); c.stroke(); }
      s.list.forEach(function (ln) { c.strokeStyle = 'rgba(255,212,121,.9)'; c.lineWidth = 1.6; c.beginPath(); for (i = 0; i < ln.pts.length; i += 2) { var x = cx + sc * ln.pts[i][0], y = cy - sc * ln.pts[i][1]; if (i) c.lineTo(x, y); else c.moveTo(x, y); } c.stroke(); if (ln.pts.length > 30) { var k = Math.floor(ln.pts.length * 0.4), a = ln.pts[k], b = ln.pts[k + 3] || a; arrow(cx + sc * a[0], cy - sc * a[1], cx + sc * b[0], cy - sc * b[1]); } });
      st.charges.forEach(function (q) { marker(cx + sc * q.p[0], cy - sc * q.p[1], q, false, false); });
    }
    function arrow(x1, y1, x2, y2) { var an = Math.atan2(y2 - y1, x2 - x1); if (x1 === x2 && y1 === y2) return; c.fillStyle = '#ffd479'; c.beginPath(); c.moveTo(x2 + 6 * Math.cos(an), y2 + 6 * Math.sin(an)); c.lineTo(x2 + 5 * Math.cos(an + 2.5), y2 + 5 * Math.sin(an + 2.5)); c.lineTo(x2 + 5 * Math.cos(an - 2.5), y2 + 5 * Math.sin(an - 2.5)); c.fill(); }
    var Q = total();
    $('cu-hud').innerHTML = (st.world === 'sphere' ? 'A closed universe (the surface of a globe)' : 'An endless flat sheet') + ' · total charge <b>' + (Q > 0 ? '+' : Q < 0 ? '−' : '') + Math.abs(Q) + '</b> · drag a charge to move it';
  }

  // ----- controls: drag a charge, or drag empty space to turn the globe
  var el = $('cu-cv');
  function toWorld(e) {
    var r = el.getBoundingClientRect(), x = e.clientX - r.left - cv.w / 2, y = -(e.clientY - r.top - cv.h / 2);
    if (st.world === 'flat') { var sc = Math.min(cv.w, cv.h) / 5.2; return [x / sc, y / sc]; }
    var R = Math.min(cv.w, cv.h) * 0.42, X = x / R, Y = y / R, d = X * X + Y * Y; if (d > 0.985) return null; return unrot(X, Y, Math.sqrt(1 - d));
  }
  function near(p) { var best = -1, bd = st.world === 'flat' ? 0.25 : 0.14, i; for (i = 0; i < st.charges.length; i++) { var q = st.charges[i].p, d = st.world === 'flat' ? Math.hypot(p[0] - q[0], p[1] - q[1]) : Math.acos(Math.max(-1, Math.min(1, dot(p, q)))); if (d < bd) { bd = d; best = i; } } return best; }
  el.addEventListener('pointerdown', function (e) { var p = toWorld(e); try { el.setPointerCapture(e.pointerId); } catch (err) { } st.grab = p ? near(p) : -1; st.drag = { x: e.clientX, y: e.clientY }; });
  el.addEventListener('pointermove', function (e) {
    if (!st.drag) return;
    if (st.grab >= 0) { var p = toWorld(e); if (p) { st.charges[st.grab].p = st.world === 'flat' ? [Math.max(-2.4, Math.min(2.4, p[0])), Math.max(-2.4, Math.min(2.4, p[1]))] : p; st.dirty = true; } }
    else if (st.world === 'sphere') { st.yaw += (e.clientX - st.drag.x) * 0.008; st.pitch = Math.max(-1.5, Math.min(1.5, st.pitch + (e.clientY - st.drag.y) * 0.008)); }
    st.drag = { x: e.clientX, y: e.clientY };
  });
  ['pointerup', 'pointercancel'].forEach(function (n) { el.addEventListener(n, function () { st.drag = null; st.grab = -1; }); });
  el.addEventListener('keydown', function (e) { if (e.key === 'ArrowLeft') st.yaw -= 0.15; else if (e.key === 'ArrowRight') st.yaw += 0.15; else if (e.key === 'ArrowUp') st.pitch = Math.min(1.5, st.pitch + 0.15); else if (e.key === 'ArrowDown') st.pitch = Math.max(-1.5, st.pitch - 0.15); else return; e.preventDefault(); });
  function flatten() { st.charges.forEach(function (q, i) { q.p = st.world === 'flat' ? [q.p[0] * 1.6, q.p[1] * 1.6] : unit([q.p[0] / 1.6, q.p[1] / 1.6, Math.sqrt(Math.max(0.05, 1 - (q.p[0] * q.p[0] + q.p[1] * q.p[1]) / 2.56))]); }); }
  $('cu-world').addEventListener('click', function (e) { var b = e.target.closest('button'); if (!b || b.dataset.world === st.world) return; st.world = b.dataset.world; if (st.world === 'sphere') { st.yaw = 0; st.pitch = 0; } flatten(); Array.prototype.forEach.call(this.querySelectorAll('button'), function (x) { x.setAttribute('aria-pressed', x === b); }); st.dirty = true; });
  $('cu-presets').addEventListener('click', function (e) { var b = e.target.closest('button'); if (!b) return; load(b.dataset.k); if (st.world === 'flat') { st.charges.forEach(function (q) { q.p = [q.p[0] * 1.6, q.p[1] * 1.6]; }); } else { st.yaw = 0; st.pitch = 0.25; } });
  function add(q) { if (st.charges.length >= 8) { L.toast(view, 'Eight charges is the most this page draws.'); return; } var a = st.charges.length * 2.4; st.charges.push({ p: st.world === 'flat' ? [1.2 * Math.cos(a), 1.2 * Math.sin(a)] : unrot(0.55 * Math.cos(a), 0.55 * Math.sin(a), Math.sqrt(1 - 0.3025)), q: q }); st.dirty = true; }
  $('cu-plus').addEventListener('click', function () { add(1); }); $('cu-minus').addEventListener('click', function () { add(-1); });
  $('cu-undo').addEventListener('click', function () { if (st.charges.length > 1) { st.charges.pop(); st.dirty = true; } });
  $('cu-spin').addEventListener('click', function () { st.spin = !st.spin; this.textContent = st.spin ? '❚❚' : '▶'; this.setAttribute('aria-label', st.spin ? 'Stop turning the globe' : 'Turn the globe slowly'); });
  root.ChargeLab = { state: st, total: total };
  L.loop(function (dt) { if (st.spin && st.world === 'sphere' && !st.drag) st.yaw += dt * 0.3; draw(); }, view);
})(typeof window !== 'undefined' ? window : this);
