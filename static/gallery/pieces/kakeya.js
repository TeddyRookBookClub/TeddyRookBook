/* The Kakeya needle problem: turn a needle of length 1 around completely inside a region, using as little area as
   you can. A disk, then Kakeya's three-pointed deltoid (half the area), then the idea behind Besicovitch's answer:
   cut a triangle into thin triangles and slide them over one another. The area of the slid figure is measured here
   by counting pixels. Our own drawing. */
Gallery.piece('kakeya', function (g) {
  var M = Math, c = g.canvas({ aspect: 0.72, max: 480, min: 300, label: 'A needle turning inside a region' });
  var mode = 'deltoid', ph = 0, N = 8, slide = 0.7, area = 0.5, trail = true, off = null;
  function needle(p) { // endpoints for turning angle p (0..π turns it end for end)
    if (mode === 'disk') return [[-0.5 * M.cos(p), -0.5 * M.sin(p)], [0.5 * M.cos(p), 0.5 * M.sin(p)]];
    var a = 0.25, cx = a * M.cos(-2 * p), cy = a * M.sin(-2 * p); return [[cx - 2 * a * M.cos(p), cy - 2 * a * M.sin(p)], [cx + 2 * a * M.cos(p), cy + 2 * a * M.sin(p)]];
  }
  function tris() { var T = [], i; for (i = 0; i < N; i++) { var sh = -slide * i / N; T.push([[i / N + sh, 0], [(i + 1) / N + sh, 0], [0.5 + sh, 1]]); } return T; }
  function measure() { // area of the union of the slid triangles, by pixels on a hidden canvas
    off = off || document.createElement('canvas'); var W = 700, Hh = 400, sc = 380, x = off.getContext('2d', { willReadFrequently: true }); off.width = W; off.height = Hh;
    x.fillStyle = '#000'; x.fillRect(0, 0, W, Hh); x.fillStyle = '#fff';
    tris().forEach(function (t) { x.beginPath(); t.forEach(function (p, i) { var X = 330 + p[0] * sc, Y = 395 - p[1] * sc; if (i) x.lineTo(X, Y); else x.moveTo(X, Y); }); x.closePath(); x.fill(); });
    var d = x.getImageData(0, 0, W, Hh).data, n = 0; for (var i = 0; i < d.length; i += 4) n += d[i] / 255; area = n / (sc * sc);
  }
  g.draw(function (col) {
    var x = c.ctx, W = c.w, Hh = c.h, i; c.clear(col.bg);
    if (mode === 'slide') {
      var T = tris(), x0 = 1e9, x1 = -1e9; T.forEach(function (t) { t.forEach(function (p) { x0 = M.min(x0, p[0]); x1 = M.max(x1, p[0]); }); });
      var s = M.min((W - 40) / (x1 - x0), (Hh - 40) / 1), ox = (W - (x1 - x0) * s) / 2 - x0 * s, oy = Hh - 20;
      T.forEach(function (t, k) { x.fillStyle = col.a(col.green, 0.28); x.strokeStyle = col.a(col.green, 0.9); x.lineWidth = 1; x.beginPath(); t.forEach(function (p, i) { if (i) x.lineTo(ox + p[0] * s, oy - p[1] * s); else x.moveTo(ox + p[0] * s, oy - p[1] * s); }); x.closePath(); x.fill(); x.stroke(); });
      // one needle, lying in the thin triangle whose directions include it
      var k = M.min(N - 1, M.floor(((M.sin(ph) + 1) / 2) * N)), t = T[k], f = ((M.sin(ph) + 1) / 2) * N - k, bx = t[0][0] + f * (t[1][0] - t[0][0]), dx = t[2][0] - bx, dy = 1, L = M.hypot(dx, dy);
      x.strokeStyle = col.red; x.lineWidth = 3; x.beginPath(); x.moveTo(ox + t[2][0] * s, oy - s); x.lineTo(ox + (t[2][0] - dx / L) * s, oy - (1 - dy / L) * s); x.stroke();
      return;
    }
    var R = M.min(W, Hh) / 2 / (mode === 'disk' ? 0.62 : 0.86), cx = W / 2, cy = Hh / 2;
    function P(p) { return [cx + p[0] * R, cy - p[1] * R]; }
    x.fillStyle = col.a(col.green, 0.16); x.strokeStyle = col.green; x.lineWidth = 2; x.beginPath();
    for (i = 0; i <= 240; i++) { var t = 2 * M.PI * i / 240, q = mode === 'disk' ? [0.5 * M.cos(t), 0.5 * M.sin(t)] : [0.5 * M.cos(t) + 0.25 * M.cos(2 * t), 0.5 * M.sin(t) - 0.25 * M.sin(2 * t)], w = P(q); if (i) x.lineTo(w[0], w[1]); else x.moveTo(w[0], w[1]); }
    x.closePath(); x.fill(); x.stroke();
    if (trail) { x.strokeStyle = col.a(col.gold, 0.35); x.lineWidth = 1; for (i = 0; i < 48; i++) { var e = needle(M.PI * i / 48), a = P(e[0]), b = P(e[1]); x.beginPath(); x.moveTo(a[0], a[1]); x.lineTo(b[0], b[1]); x.stroke(); } }
    var e2 = needle(ph), a2 = P(e2[0]), b2 = P(e2[1]);
    x.strokeStyle = col.red; x.lineWidth = 3.5; x.beginPath(); x.moveTo(a2[0], a2[1]); x.lineTo(b2[0], b2[1]); x.stroke();
    x.fillStyle = col.red; x.beginPath(); x.arc(b2[0], b2[1], 5, 0, 7); x.fill();
  });
  function report() {
    if (mode === 'slide') { measure(); st.innerHTML = 'A triangle of height 1 cut into <b>' + N + '</b> thin triangles and slid together · area now about <b>' + area.toFixed(3) + '</b> (it was 0.500) · every thin triangle is still whole, so a needle can still point in every direction the triangle allowed'; }
    else st.innerHTML = mode === 'disk' ? 'A disk 1 wide · area π/4 ≈ <b>0.785</b> · the needle spins about its middle' : 'Kakeya’s deltoid · area π/8 ≈ <b>0.393</b>, half the disk · the needle (length 1) always just fits, touching the curve at both ends';
  }
  var row = g.group();
  g.select({ label: 'Region', parent: row, value: mode, options: [['disk', 'a disk'], ['deltoid', 'the three-pointed deltoid'], ['slide', 'cut a triangle and slide the pieces']], change: function (v) { mode = v; sN.el.hidden = sS.el.hidden = v !== 'slide'; report(); g.redraw(); } });
  var lp = g.loop(function (dt) { ph += dt * 0.6; g.redraw(); }, { parent: row, stepSize: 1 / 12, stepText: 'Turn a little' });
  var sN = g.slider({ label: 'Pieces', min: 2, max: 32, step: 1, value: N, input: function (v) { N = v; report(); g.redraw(); } });
  var sS = g.slider({ label: 'Slide together', min: 0, max: 1, step: 0.01, value: slide, fmt: function (v) { return M.round(v * 100) + '%'; }, input: function (v) { slide = v; report(); g.redraw(); } });
  sN.el.hidden = sS.el.hidden = true;
  g.toggle('Show where the needle has been', trail, function (v) { trail = v; g.redraw(); });
  var st = g.out();
  c.onresize = function () { g.redraw(); };
  report(); g.redraw();
});
