/* Sendov's conjecture: put the roots of a polynomial anywhere in the unit disk; then every root has a critical point
   (a root of the derivative) within distance 1. Drag the roots. The critical points are found numerically from the
   derivative's coefficients (Durand–Kerner iteration). Our own drawing. */
Gallery.piece('sendov', function (g) {
  var M = Math, c = g.canvas({ aspect: 0.86, max: 540, min: 320, label: 'Roots of a polynomial in the unit disk, with the roots of its derivative' });
  var n = 5, roots = [], crit = [], sel = 0, hull = true, grab = -1;
  function preset(kind) {
    roots = []; var i, r = g.rng(n * 97 + (kind === 'rand' ? (Date.now() & 0xffff) : 3));
    for (i = 0; i < n; i++) {
      if (kind === 'unity') roots.push([M.cos(2 * M.PI * i / n), M.sin(2 * M.PI * i / n)]);
      else if (kind === 'line') roots.push([-0.9 + 1.8 * i / (n - 1), 0]);
      else { var a = r() * 2 * M.PI, d = M.sqrt(r()) * 0.98; roots.push([d * M.cos(a), d * M.sin(a)]); }
    }
    sel = 0; solve();
  }
  function mul(a, b) { return [a[0] * b[0] - a[1] * b[1], a[0] * b[1] + a[1] * b[0]]; }
  function div(a, b) { var d = b[0] * b[0] + b[1] * b[1]; return [(a[0] * b[0] + a[1] * b[1]) / d, (a[1] * b[0] - a[0] * b[1]) / d]; }
  function solve() {
    // coefficients of p(z) = prod (z - r_k), highest first
    var p = [[1, 0]], i, k, it;
    roots.forEach(function (r) { var q = p.map(function (v) { return v.slice(); }); q.push([0, 0]); for (i = 0; i < p.length; i++) { var t = mul(p[i], r); q[i + 1][0] -= t[0]; q[i + 1][1] -= t[1]; } p = q; });
    var d = [], m = n - 1; for (i = 0; i < n; i++) d.push([p[i][0] * (n - i) / n, p[i][1] * (n - i) / n]); // p'/n, monic of degree n-1
    var z = []; for (k = 0; k < m; k++) { var a = 0.4 + 2 * M.PI * k / m; z.push([0.5 * M.cos(a), 0.5 * M.sin(a)]); }
    function ev(w) { var v = [1, 0]; for (var j = 1; j <= m; j++) { v = mul(v, w); v[0] += d[j][0]; v[1] += d[j][1]; } return v; }
    for (it = 0; it < 300; it++) {
      var mv = 0;
      for (k = 0; k < m; k++) {
        var den = [1, 0]; for (i = 0; i < m; i++) if (i !== k) den = mul(den, [z[k][0] - z[i][0], z[k][1] - z[i][1]]);
        if (den[0] === 0 && den[1] === 0) { z[k][0] += 1e-3; continue; }
        var s = div(ev(z[k]), den); z[k] = [z[k][0] - s[0], z[k][1] - s[1]]; mv = M.max(mv, M.abs(s[0]) + M.abs(s[1]));
      }
      if (mv < 1e-13) break;
    }
    crit = z; report(); g.redraw();
  }
  function near(r) { var b = 1e9, w = -1; crit.forEach(function (q, i) { var dd = M.hypot(q[0] - r[0], q[1] - r[1]); if (dd < b) { b = dd; w = i; } }); return [b, w]; }
  function report() {
    var worst = 0; roots.forEach(function (r) { worst = M.max(worst, near(r)[0]); });
    var d = near(roots[sel])[0];
    st.innerHTML = 'Degree <b>' + n + '</b>: ' + n + ' roots (green), ' + (n - 1) + ' critical points (gold) · the chosen root’s nearest critical point is <b>' + d.toFixed(3) + '</b> away · the farthest any root has to look is <b>' + worst.toFixed(3) + '</b>' + (worst > 1.0005 ? ' (more than 1?)' : ', never more than 1');
  }
  function geo() { var R = M.min(c.w, c.h) / 2 / 1.25; return { R: R, cx: c.w / 2, cy: c.h / 2 }; }
  function hullOf(P) { var p = P.slice().sort(function (a, b) { return a[0] - b[0] || a[1] - b[1]; }), h = [], i, t; function cr(o, a, b) { return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0]); }
    for (i = 0; i < p.length; i++) { while (h.length >= 2 && cr(h[h.length - 2], h[h.length - 1], p[i]) <= 0) h.pop(); h.push(p[i]); }
    t = h.length + 1; for (i = p.length - 2; i >= 0; i--) { while (h.length >= t && cr(h[h.length - 2], h[h.length - 1], p[i]) <= 0) h.pop(); h.push(p[i]); } h.pop(); return h; }
  g.draw(function (col) {
    var x = c.ctx, G = geo(); c.clear(col.bg);
    function X(p) { return [G.cx + p[0] * G.R, G.cy - p[1] * G.R]; }
    x.fillStyle = col.panel; x.beginPath(); x.arc(G.cx, G.cy, G.R, 0, 7); x.fill(); x.strokeStyle = col.axis; x.lineWidth = 1.5; x.stroke();
    if (hull && n >= 3) { var H = hullOf(roots); x.fillStyle = col.a(col.green, 0.12); x.strokeStyle = col.a(col.green, 0.5); x.lineWidth = 1; x.beginPath(); H.forEach(function (p, i) { var q = X(p); if (i) x.lineTo(q[0], q[1]); else x.moveTo(q[0], q[1]); }); x.closePath(); x.fill(); x.stroke(); }
    var s = X(roots[sel]), nb = near(roots[sel]);
    x.strokeStyle = col.a(col.red, 0.8); x.setLineDash([6, 5]); x.lineWidth = 1.5; x.beginPath(); x.arc(s[0], s[1], G.R, 0, 7); x.stroke(); x.setLineDash([]);
    if (nb[1] >= 0) { var q = X(crit[nb[1]]); x.strokeStyle = col.red; x.lineWidth = 2; x.beginPath(); x.moveTo(s[0], s[1]); x.lineTo(q[0], q[1]); x.stroke(); }
    crit.forEach(function (p) { var q = X(p); x.fillStyle = col.gold; x.beginPath(); x.moveTo(q[0], q[1] - 7); x.lineTo(q[0] + 6, q[1]); x.lineTo(q[0], q[1] + 7); x.lineTo(q[0] - 6, q[1]); x.closePath(); x.fill(); });
    roots.forEach(function (p, i) { var q = X(p); x.fillStyle = col.green; x.beginPath(); x.arc(q[0], q[1], i === sel ? 9 : 7, 0, 7); x.fill(); if (i === sel) { x.strokeStyle = col.red; x.lineWidth = 2.5; x.stroke(); } });
  });
  function at(X0, Y0) { var G = geo(), b = -1, bd = 1e9; roots.forEach(function (p, i) { var d = M.hypot(G.cx + p[0] * G.R - X0, G.cy - p[1] * G.R - Y0); if (d < bd) { bd = d; b = i; } }); return bd < 28 ? b : -1; }
  function put(i, X0, Y0) { var G = geo(), a = (X0 - G.cx) / G.R, b = (G.cy - Y0) / G.R, r = M.hypot(a, b); if (r > 1) { a /= r; b /= r; } roots[i] = [a, b]; solve(); }
  g.drag(c.el, { down: function (X0, Y0) { grab = at(X0, Y0); if (grab >= 0) { sel = grab; report(); g.redraw(); } }, move: function (X0, Y0) { if (grab >= 0) put(grab, X0, Y0); }, up: function () { grab = -1; } });
  g.keys(c.el, { ArrowLeft: function () { nudge(-0.05, 0); }, ArrowRight: function () { nudge(0.05, 0); }, ArrowUp: function () { nudge(0, 0.05); }, ArrowDown: function () { nudge(0, -0.05); } });
  function nudge(a, b) { var p = roots[sel], q = [p[0] + a, p[1] + b], r = M.hypot(q[0], q[1]); if (r > 1) { q[0] /= r; q[1] /= r; } roots[sel] = q; solve(); }
  c.el.setAttribute('aria-label', 'Roots of a polynomial in the unit disk with its critical points. Drag a root, or use the arrow keys to move the chosen root.');
  var row = g.group();
  g.slider({ label: 'Degree', parent: row, min: 2, max: 9, step: 1, value: n, input: function (v) { n = v; preset('rand'); } });
  g.button('Scatter the roots', function () { preset('rand'); }, { parent: row });
  g.button('Roots evenly on the rim', function () { preset('unity'); }, { parent: row });
  g.button('Roots in a line', function () { preset('line'); }, { parent: row });
  g.toggle('Shade the hull of the roots', hull, function (v) { hull = v; g.redraw(); });
  g.button('Choose the next root', function () { sel = (sel + 1) % n; report(); g.redraw(); });
  var st = g.out();
  c.onresize = function () { g.redraw(); };
  preset('fixed');
});
