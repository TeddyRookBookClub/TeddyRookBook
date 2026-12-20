/* Crossing numbers of complete graphs: join every pair of n points and count where the lines cross. All chords inside
   a circle give C(n,4) crossings. Sending about half of the edges around the outside gives Hill's number Z(n).
   Crossings are counted exactly from the order of the endpoints. Our own drawing; the inside/outside rule (which matches Blažek and Koman's construction of 1964) was checked
   by our own count to give exactly Z(n) for every n from 5 to 40. */
Gallery.piece('crossing-numbers', function (g) {
  var M = Math, c = g.canvas({ aspect: 0.9, max: 560, min: 320, label: 'Every pair of points on a circle joined, with crossings marked' });
  var n = 8, mode = 'two', hot = -1;
  function Z(m) { return M.floor(m / 2) * M.floor((m - 1) / 2) * M.floor((m - 2) / 2) * M.floor((m - 3) / 2) / 4; }
  function C4(m) { return m * (m - 1) * (m - 2) * (m - 3) / 24; }
  function inside(i, j) { return mode === 'all' || ((i + j) % n) < M.floor(n / 2); }
  function edges() { var e = [], i, j; for (i = 0; i < n; i++) for (j = i + 1; j < n; j++) e.push([i, j, inside(i, j)]); return e; }
  function count(E) { var t = 0, a, b; for (a = 0; a < E.length; a++) for (b = a + 1; b < E.length; b++) if (X(E[a], E[b])) t++; return t; }
  function X(p, q) { if (p[2] !== q[2] || p[0] === q[0] || p[0] === q[1] || p[1] === q[0] || p[1] === q[1]) return false; return (p[0] < q[0] && q[0] < p[1]) !== (p[0] < q[1] && q[1] < p[1]); }
  function ang(i) { return -M.PI / 2 + (i + 0.5) * 2 * M.PI / n; }
  function path(e, R, cx, cy) { // points of the drawn curve
    var a = ang(e[0]), b = ang(e[1]), p = [], t;
    if (e[2]) return [[cx + R * M.cos(a), cy + R * M.sin(a)], [cx + R * M.cos(b), cy + R * M.sin(b)]];
    // an outside edge is a half circle over the stretch of the rim from one end to the other, wrapped around the circle
    var half = (b - a) / 2, mid = (a + b) / 2, S = 48;
    for (t = 0; t <= S; t++) { var ph = M.PI * t / S, th = mid - half * M.cos(ph), r = R * (1 + 0.4 * half * M.sin(ph)); p.push([cx + r * M.cos(th), cy + r * M.sin(th)]); }
    return p;
  }
  function meet(P, Q) { // first crossing point of two polylines
    for (var i = 0; i + 1 < P.length; i++) for (var j = 0; j + 1 < Q.length; j++) {
      var a = P[i], b = P[i + 1], u = Q[j], v = Q[j + 1], d = (b[0] - a[0]) * (v[1] - u[1]) - (b[1] - a[1]) * (v[0] - u[0]); if (M.abs(d) < 1e-12) continue;
      var s = ((u[0] - a[0]) * (v[1] - u[1]) - (u[1] - a[1]) * (v[0] - u[0])) / d, t = ((u[0] - a[0]) * (b[1] - a[1]) - (u[1] - a[1]) * (b[0] - a[0])) / d;
      if (s >= 0 && s < 1 && t >= 0 && t < 1) return [a[0] + s * (b[0] - a[0]), a[1] + s * (b[1] - a[1])];
    }
    return null;
  }
  g.draw(function (col) {
    var x = c.ctx, cx = c.w / 2, cy = c.h / 2, R = M.min(c.w, c.h) / 2 / (mode === 'all' ? 1.12 : 2.35), E = edges(), i, k;
    c.clear(col.bg);
    var PP = E.map(function (e) { return path(e, R, cx, cy); });
    for (k = 0; k < 2; k++) {
      x.lineWidth = 1.2; x.strokeStyle = k ? col.a(col.blue, 0.75) : col.a(col.green, 0.75); x.beginPath();
      E.forEach(function (e, q) { if ((e[2] ? 0 : 1) !== k || e[0] === hot || e[1] === hot) return; var p = PP[q]; x.moveTo(p[0][0], p[0][1]); for (i = 1; i < p.length; i++) x.lineTo(p[i][0], p[i][1]); }); x.stroke();
    }
    if (hot >= 0) { x.lineWidth = 2.2; x.strokeStyle = col.gold; x.beginPath(); E.forEach(function (e, q) { if (e[0] !== hot && e[1] !== hot) return; var p = PP[q]; x.moveTo(p[0][0], p[0][1]); for (i = 1; i < p.length; i++) x.lineTo(p[i][0], p[i][1]); }); x.stroke(); }
    x.fillStyle = col.red; var a, b;
    for (a = 0; a < E.length; a++) for (b = a + 1; b < E.length; b++) if (X(E[a], E[b])) { var m = meet(PP[a], PP[b]); if (m) { x.beginPath(); x.arc(m[0], m[1], n > 10 ? 1.8 : 2.6, 0, 7); x.fill(); } }
    for (i = 0; i < n; i++) { var t = ang(i); x.fillStyle = i === hot ? col.gold : col.ink; x.beginPath(); x.arc(cx + R * M.cos(t), cy + R * M.sin(t), 5, 0, 7); x.fill(); }
    var cr = count(E);
    st.innerHTML = '<b>' + n + '</b> points, <b>' + (n * (n - 1) / 2) + '</b> lines · crossings in this drawing <b>' + g.fmt(cr) + '</b> · Hill’s number Z(' + n + ') = <b>' + g.fmt(Z(n)) + '</b> · all chords inside would give <b>' + g.fmt(C4(n)) + '</b>';
  });
  g.drag(c.el, { touch: 'pan-y', down: function (X0, Y0) { var cx = c.w / 2, cy = c.h / 2, R = M.min(c.w, c.h) / 2 / (mode === 'all' ? 1.12 : 2.35), best = -1, bd = 700; for (var i = 0; i < n; i++) { var t = ang(i), dx = cx + R * M.cos(t) - X0, dy = cy + R * M.sin(t) - Y0, d = dx * dx + dy * dy; if (d < bd) { bd = d; best = i; } } hot = best === hot ? -1 : best; g.redraw(); } });
  var row = g.group();
  g.slider({ label: 'Points', parent: row, min: 4, max: 16, step: 1, value: n, input: function (v) { n = v; hot = -1; g.redraw(); } });
  g.select({ label: 'Draw the lines', parent: row, value: mode, options: [['all', 'all inside'], ['two', 'inside and outside']], change: function (v) { mode = v; g.redraw(); } });
  var st = g.out(), tip = g.out(); tip.textContent = 'Red dots are crossings. Tap a point to pick out its lines.';
  c.onresize = function () { g.redraw(); };
  g.redraw();
});
