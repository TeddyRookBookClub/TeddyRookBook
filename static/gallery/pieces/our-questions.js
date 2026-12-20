/* Questions of our own: the count of "gold dots" from the Beal piece. G(N) is the number of pairs of perfect powers
   (exponent 3 or more) whose sum is again such a power and is at most N. The counts below come from our own program
   (a C program that tries every pair; 13 values, N = 10^4 to 10^16); the Beal piece recounts the first four live.
   Drawn on logarithmic axes with a line of slope 1/6 for comparison. Our own drawing. */
Gallery.piece('our-questions', function (g) {
  var M = Math, c = g.canvas({ aspect: 0.62, max: 440, min: 280, label: 'A chart of how many pairs of powers add up to a power, as the limit grows' });
  // [exponent of 10, total, doubles (u = w), cube + cube, difference of cubes, other]
  var D = [[4, 13, 10, 2, 1, 0], [5, 16, 13, 2, 1, 0], [6, 25, 16, 4, 4, 1], [7, 36, 21, 7, 6, 2], [8, 48, 24, 10, 11, 3], [9, 68, 29, 15, 20, 4], [10, 101, 34, 28, 29, 10], [11, 142, 39, 45, 46, 12], [12, 198, 45, 61, 74, 18], [13, 290, 54, 95, 117, 24], [14, 416, 61, 139, 179, 37], [15, 599, 73, 210, 263, 53], [16, 858, 84, 307, 398, 69]];
  var mode = 'count', pick = D.length - 1;
  function val(r, k) { var v = k === 'rest' ? r[1] - r[2] : r[k]; return mode === 'count' ? v : v / M.pow(10, r[0] / 6); }
  function report() {
    var r = D[pick], n6 = M.pow(10, r[0] / 6);
    st.innerHTML = 'Up to <b>10<sup>' + r[0] + '</sup></b>: <b>' + g.fmt(r[1]) + '</b> pairs. A power added to itself: <b>' + r[2] + '</b>. Two cubes: <b>' + r[3] + '</b>. A cube plus a power making a cube: <b>' + r[4] + '</b>. Other: <b>' + r[5] + '</b>.';
    pr.innerHTML = 'N<sup>1/6</sup> is ' + g.fmt(n6, 1) + '. All pairs divided by that: <b>' + g.fmt(r[1] / n6, 2) + '</b>. Leaving out a power added to itself: <b>' + g.fmt((r[1] - r[2]) / n6, 2) + '</b>. Our proved floor, two cubes only: ' + g.fmt(M.pow(M.floor(M.pow(M.pow(10, r[0] / 4) / 2, 1 / 3)), 2) / 2, 1) + '.';
  }
  function geo() { return { x0: 46, x1: c.w - 14, y0: 14, y1: c.h - 34 }; }
  g.draw(function (col) {
    var x = c.ctx, G = geo(), i, lo, hi;
    c.clear(col.bg);
    if (mode === 'count') { lo = 0; hi = 3; } else { lo = 0; hi = 3; }
    function X(e) { return G.x0 + (e - 4) / 12 * (G.x1 - G.x0); }
    function Y(v) { var t = mode === 'count' ? (M.log(M.max(v, 1)) / M.LN10 - lo) / (hi - lo) : (v - lo) / (hi - lo); return G.y1 - t * (G.y1 - G.y0); }
    x.font = '11px system-ui, sans-serif'; x.fillStyle = col.muted; x.strokeStyle = col.grid; x.lineWidth = 1;
    for (i = 4; i <= 16; i += 2) { x.beginPath(); x.moveTo(X(i), G.y0); x.lineTo(X(i), G.y1); x.stroke(); x.textAlign = 'center'; x.textBaseline = 'top'; x.fillText('10^' + i, X(i), G.y1 + 6); }
    (mode === 'count' ? [1, 10, 100, 1000] : [0, 0.5, 1, 1.5, 2, 2.5, 3]).forEach(function (v) { x.beginPath(); x.moveTo(G.x0, Y(v)); x.lineTo(G.x1, Y(v)); x.stroke(); x.textAlign = 'right'; x.textBaseline = 'middle'; x.fillText(g.fmt(v, mode === 'count' ? 0 : 1), G.x0 - 6, Y(v)); });
    x.textAlign = 'center'; x.textBaseline = 'bottom'; x.fillText('numbers up to N', (G.x0 + G.x1) / 2, c.h - 2);
    // reference: slope 1/6
    x.setLineDash([5, 4]); x.strokeStyle = col.muted; x.lineWidth = 1.5; x.beginPath();
    for (i = 4; i <= 16; i++) { var ref = mode === 'count' ? 1.7 * M.pow(10, i / 6) : 1.7; if (i === 4) x.moveTo(X(i), Y(ref)); else x.lineTo(X(i), Y(ref)); }
    x.stroke(); x.setLineDash([]);
    function series(k, color, w) { x.strokeStyle = color; x.fillStyle = color; x.lineWidth = w; x.beginPath(); D.forEach(function (r, q) { var px = X(r[0]), py = Y(val(r, k)); if (q) x.lineTo(px, py); else x.moveTo(px, py); }); x.stroke(); D.forEach(function (r, q) { x.beginPath(); x.arc(X(r[0]), Y(val(r, k)), q === pick ? 5 : 3, 0, 2 * M.PI); x.fill(); }); }
    series(2, col.blue, 1.5); series('rest', col.green, 2); series(1, col.gold, 2.5);
    lg.innerHTML = [['all pairs', col.gold], ['without a power added to itself', col.green], ['a power added to itself', col.blue], [mode === 'count' ? 'dashed: 1.7 × N<sup>1/6</sup>, for the slope' : 'dashed: the level 1.7', col.muted]].map(function (L) { return '<span style="white-space:nowrap"><span style="display:inline-block;width:14px;height:4px;border-radius:2px;vertical-align:middle;margin-right:5px;background:' + L[1] + '"></span>' + L[0] + '</span>'; }).join(' &nbsp; ');
  });
  g.drag(c.el, { touch: 'pan-y', down: function (X) { var G = geo(), e = M.round(4 + (X - G.x0) / (G.x1 - G.x0) * 12); pick = M.max(0, M.min(D.length - 1, e - 4)); report(); g.redraw(); } });
  g.select({ label: 'Show', value: 'count', options: [['count', 'the counts'], ['ratio', 'the counts divided by N^(1/6)']], change: function (v) { mode = v; g.redraw(); } });
  var lg = g.out(), st = g.out(), pr = g.out();
  c.onresize = function () { g.redraw(); };
  report();
});
