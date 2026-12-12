/* Unit distances: how many pairs among n points in the plane can be exactly one "unit" apart? Rows, grids and
   Erdős's trick of choosing the unit so that many grid steps have that length. Counts are exact (whole-number
   arithmetic on grid coordinates). Our own drawing. */
Gallery.piece('unit-distances', function (g) {
  var M = Math, c = g.canvas({ aspect: 0.8, max: 540, min: 300, label: 'Points in the plane with every pair exactly one unit apart joined by a line' });
  var mode = 'grid', k = 6, D = 1, sel = -1, pts = [], pairs = [], deg = [];
  var UN = [1, 5, 25, 65, 325, 1105];
  function build() {
    pts = []; pairs = []; var i, j, a, b;
    if (mode === 'line') { for (i = 0; i < k * k; i++) pts.push([i, 0, i, 0]); }
    else if (mode === 'tri') { // triangular lattice in a hexagon: integer coordinates (a, b), position (a + b/2, b·√3/2)
      var r = M.max(1, M.round(k / 2));
      for (a = -r; a <= r; a++) for (b = -r; b <= r; b++) if (M.abs(a + b) <= r) pts.push([a + b / 2, b * M.sqrt(3) / 2, a, b]);
    } else { for (i = 0; i < k; i++) for (j = 0; j < k; j++) pts.push([i, j, i, j]); }
    deg = new Array(pts.length).fill(0);
    for (i = 0; i < pts.length; i++) for (j = i + 1; j < pts.length; j++) {
      var da = pts[i][2] - pts[j][2], db = pts[i][3] - pts[j][3], d2 = mode === 'tri' ? da * da + da * db + db * db : da * da + db * db;
      if (d2 === (mode === 'grid' ? D : 1)) { pairs.push([i, j]); deg[i]++; deg[j]++; }
    }
    if (sel >= pts.length) sel = -1;
    var n = pts.length, u = pairs.length;
    st.innerHTML = 'Points <b>n = ' + g.fmt(n) + '</b> · pairs exactly one unit apart <b>' + g.fmt(u) + '</b> · that is <b>' + (u / n).toFixed(2) + '</b> per point' + (n > 1 && u > 1 ? ' · u = n<sup>' + (M.log(u) / M.log(n)).toFixed(3) + '</sup>' : '');
    un.textContent = mode === 'grid' ? (D === 1 ? 'The unit here is 1 grid step' : 'The unit here is √' + D + ' grid steps') + (D === 1 ? '.' : ': a step of (a, b) counts when a² + b² = ' + D + '.') : mode === 'tri' ? 'A grid of triangles: every point has up to 6 neighbors one unit away.' : 'A row: each point has at most 2 neighbors one unit away.';
    g.redraw();
  }
  function geo() {
    var x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9; pts.forEach(function (p) { x0 = M.min(x0, p[0]); x1 = M.max(x1, p[0]); y0 = M.min(y0, p[1]); y1 = M.max(y1, p[1]); });
    var w = M.max(1, x1 - x0), h = M.max(1, y1 - y0), s = M.min((c.w - 40) / w, (c.h - 40) / h);
    return { s: s, ox: (c.w - w * s) / 2 - x0 * s, oy: (c.h - h * s) / 2 - y0 * s };
  }
  function P(G, p) { return [G.ox + p[0] * G.s, c.h - (G.oy + p[1] * G.s)]; }
  g.draw(function (col) {
    var x = c.ctx, G = geo(), i; c.clear(col.bg);
    x.lineWidth = pairs.length > 3000 ? 0.5 : 1; x.strokeStyle = col.a(col.green, pairs.length > 3000 ? 0.18 : pairs.length > 600 ? 0.3 : 0.55);
    x.beginPath(); pairs.forEach(function (e) { if (e[0] === sel || e[1] === sel) return; var a = P(G, pts[e[0]]), b = P(G, pts[e[1]]); x.moveTo(a[0], a[1]); x.lineTo(b[0], b[1]); }); x.stroke();
    var r = M.max(1.6, M.min(5, G.s * 0.16));
    x.fillStyle = col.ink; pts.forEach(function (p) { var a = P(G, p); x.beginPath(); x.arc(a[0], a[1], r, 0, 7); x.fill(); });
    if (sel >= 0) {
      var s0 = P(G, pts[sel]), R = G.s * (mode === 'grid' ? M.sqrt(D) : 1);
      x.strokeStyle = col.gold; x.lineWidth = 1.5; x.beginPath(); x.arc(s0[0], s0[1], R, 0, 7); x.stroke();
      x.strokeStyle = col.red; x.lineWidth = 2; x.beginPath();
      pairs.forEach(function (e) { if (e[0] !== sel && e[1] !== sel) return; var b = P(G, pts[e[0] === sel ? e[1] : e[0]]); x.moveTo(s0[0], s0[1]); x.lineTo(b[0], b[1]); }); x.stroke();
      x.fillStyle = col.red; x.beginPath(); x.arc(s0[0], s0[1], r + 2, 0, 7); x.fill();
    }
  });
  function pick(X, Y) { var G = geo(), best = -1, bd = 900; pts.forEach(function (p, i) { var a = P(G, p), d = (a[0] - X) * (a[0] - X) + (a[1] - Y) * (a[1] - Y); if (d < bd) { bd = d; best = i; } }); sel = best; here.innerHTML = sel < 0 ? 'Tap a point to draw its circle of radius one unit.' : 'This point has <b>' + deg[sel] + '</b> other points exactly one unit away (on the gold circle).'; g.say(sel < 0 ? '' : deg[sel] + ' points one unit away'); g.redraw(); }
  g.drag(c.el, { touch: 'pan-y', down: pick });
  var row = g.group();
  g.select({ label: 'Arrange the points', parent: row, value: mode, options: [['line', 'in a row'], ['grid', 'in a square grid'], ['tri', 'in a grid of triangles']], change: function (v) { mode = v; sel = -1; ds.disabled = v !== 'grid'; build(); } });
  g.slider({ label: 'Size', parent: row, min: 2, max: 40, step: 1, value: k, input: function (v) { k = v; build(); } });
  var ds = g.select({ label: 'One unit =', value: '1', options: UN.map(function (d) { return [String(d), d === 1 ? '1 grid step' : '√' + d + ' grid steps']; }), change: function (v) { D = +v; build(); } });
  var st = g.out(), un = g.out(), here = g.out(); here.textContent = 'Tap a point to draw its circle of radius one unit.';
  c.onresize = function () { g.redraw(); };
  build();
});
