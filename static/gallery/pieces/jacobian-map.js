/* The Jacobian conjecture's 2026 counterexample. A polynomial map of 3-space whose Jacobian determinant is the
   constant −2 at every point, yet which sends three different points to the same place. Type any point (fractions
   allowed): the page works out the image and the determinant exactly, with whole-number fractions (BigInt).
   The picture follows the map along the closed path through the three points. The map is the one in T. Tao's
   digest of 21 July 2026; the arithmetic and drawing are our own. */
Gallery.piece('jacobian-map', function (g) {
  var M = Math, c = g.canvas({ aspect: 0.5, max: 300, min: 200, label: 'The three outputs of the map along a path through three special points' });
  // exact fractions [numerator, denominator] with BigInt
  function gcd(a, b) { a = a < 0n ? -a : a; b = b < 0n ? -b : b; while (b) { var t = a % b; a = b; b = t; } return a; }
  function fr(n, d) { if (d < 0n) { n = -n; d = -d; } var k = gcd(n, d) || 1n; return [n / k, d / k]; }
  function add(a, b) { return fr(a[0] * b[1] + b[0] * a[1], a[1] * b[1]); }
  function sub(a, b) { return fr(a[0] * b[1] - b[0] * a[1], a[1] * b[1]); }
  function mul(a, b) { return fr(a[0] * b[0], a[1] * b[1]); }
  function I(n) { return [BigInt(n), 1n]; }
  function pw(a, k) { var r = I(1); while (k--) r = mul(r, a); return r; }
  function sum() { var r = I(0); for (var i = 0; i < arguments.length; i++) r = add(r, arguments[i]); return r; }
  function pr() { var r = I(1); for (var i = 0; i < arguments.length; i++) r = mul(r, arguments[i]); return r; }
  function show(a) { return a[1] === 1n ? String(a[0]) : a[0] + '/' + a[1]; }
  function parse(s) { s = String(s).trim(); var m = /^(-?\d+)(?:\s*\/\s*(\d+))?$/.exec(s), d = /^(-?)(\d*)\.(\d+)$/.exec(s);
    if (m) { if (m[2] && BigInt(m[2]) === 0n) return null; return fr(BigInt(m[1]), BigInt(m[2] || 1)); }
    if (d) { return fr(BigInt((d[1] || '') + (d[2] || '0') + d[3]), 10n ** BigInt(d[3].length)); } return null; }
  function F(a, b, cc) {
    var u = add(I(1), mul(a, b)), w = add(I(4), pr(I(3), a, b));
    return [add(mul(pw(u, 3), cc), pr(pw(b, 2), u, w)),
            sum(b, pr(I(3), a, pw(u, 2), cc), pr(I(3), a, pw(b, 2), w)),
            sub(sub(mul(I(2), a), pr(I(3), pw(a, 2), b)), mul(pw(a, 3), cc))];
  }
  function det(a, b, cc) { // the nine partial derivatives, then the 3 × 3 determinant
    var u = add(I(1), mul(a, b)), a2 = pw(a, 2), a3 = pw(a, 3), b2 = pw(b, 2), b3 = pw(b, 3);
    var J = [
      [mul(b, sum(pr(I(3), a2, b2, cc), pr(I(6), a, b3), pr(I(6), a, b, cc), mul(I(7), b2), mul(I(3), cc))),
       sum(pr(I(3), a3, b2, cc), pr(I(12), a2, b3), pr(I(6), a2, b, cc), pr(I(21), a, b2), pr(I(3), a, cc), mul(I(8), b)), pw(u, 3)],
      [mul(I(3), sum(pr(I(3), a2, b2, cc), pr(I(6), a, b3), pr(I(4), a, b, cc), mul(I(4), b2), cc)),
       sum(pr(I(6), a3, b, cc), pr(I(27), a2, b2), pr(I(6), a2, cc), pr(I(24), a, b), I(1)), pr(I(3), a, pw(u, 2))],
      [add(sub(I(2), pr(I(3), a2, cc)), pr(I(-6), a, b)), mul(I(-3), a2), mul(I(-1), a3)]];
    function m2(p, q, r, s) { return sub(mul(p, s), mul(q, r)); }
    return add(sub(mul(J[0][0], m2(J[1][1], J[1][2], J[2][1], J[2][2])), mul(J[0][1], m2(J[1][0], J[1][2], J[2][0], J[2][2]))), mul(J[0][2], m2(J[1][0], J[1][1], J[2][0], J[2][1])));
  }
  var PTS = [['0', '0', '-1/4'], ['1', '-3/2', '13/2'], ['-1', '3/2', '13/2']];
  var ins = [], row = g.group();
  ['z₁', 'z₂', 'z₃'].forEach(function (nm, i) { var f = g.el('label', 'gx-field'); f.appendChild(g.el('span', 'gx-lbl', nm)); var t = g.el('input'); t.type = 'text'; t.value = PTS[0][i]; t.setAttribute('inputmode', 'text'); t.setAttribute('autocomplete', 'off'); t.style.cssText = 'font:inherit;min-height:36px;padding:.2rem .4rem;border-radius:8px;border:1.5px solid var(--gx-bd);background:var(--gx-card);color:var(--gx-tx);width:6.5rem'; t.addEventListener('input', calc); f.appendChild(t); row.appendChild(f); ins.push(t); });
  var row2 = g.group();
  ['Point A', 'Point B', 'Point C'].forEach(function (nm, i) { g.button(nm + ' (' + PTS[i].join(', ') + ')', function () { PTS[i].forEach(function (v, k) { ins[k].value = v; }); calc(); }, { parent: row2 }); });
  g.button('A random point', function () { var r = g.rng(Date.now() & 0xfffff); ins.forEach(function (t) { t.value = (M.round(r() * 12 - 6)) + '/' + (1 + M.floor(r() * 4)); }); calc(); }, { parent: row2 });
  var out = g.out(), dt = g.out();
  function calc() {
    var v = ins.map(function (t) { return parse(t.value); });
    if (v.some(function (q) { return !q; })) { out.textContent = 'Type whole numbers, fractions like -3/2, or decimals.'; dt.textContent = ''; return; }
    var w = F(v[0], v[1], v[2]), d = det(v[0], v[1], v[2]), big = w.some(function (q) { return String(q[0]).length > 40; });
    out.innerHTML = 'The map sends (' + v.map(show).join(', ') + ') to <b>(' + (big ? w.map(function (q) { return (Number(q[0]) / Number(q[1])).toPrecision(6); }) : w.map(show)).join(', ') + ')</b>';
    dt.innerHTML = 'Jacobian determinant at this point, worked out exactly: <b>' + show(d) + '</b>';
    g.say('Image ' + w.map(show).join(', ') + '. Determinant ' + show(d));
  }
  // picture: outputs along the path A → B → C → A (straight segments), with ordinary numbers
  function Ff(p) { var a = p[0], b = p[1], z = p[2], u = 1 + a * b, w = 4 + 3 * a * b; return [u * u * u * z + b * b * u * w, b + 3 * a * u * u * z + 3 * a * b * b * w, 2 * a - 3 * a * a * b - a * a * a * z]; }
  var A = [[0, 0, -0.25], [1, -1.5, 6.5], [-1, 1.5, 6.5]];
  g.draw(function (col) {
    var x = c.ctx, W = c.w, Hh = c.h, l = 44, r = 12, t = 16, b = 30, S = 240, i, k, vals = [[], [], []], lo = 0, hi = 0;
    c.clear(col.bg);
    for (i = 0; i <= 3 * S; i++) { var s = M.min(2, M.floor(i / S)), f = i / S - s, p = A[s], q = A[(s + 1) % 3], pt = [p[0] + f * (q[0] - p[0]), p[1] + f * (q[1] - p[1]), p[2] + f * (q[2] - p[2])], w = Ff(pt), tg = [-0.25, 0, 0];
      for (k = 0; k < 3; k++) { var v = w[k] - tg[k]; v = M.sign(v) * M.log(1 + M.abs(v)); vals[k].push(v); lo = M.min(lo, v); hi = M.max(hi, v); } }
    function X(i) { return l + (W - l - r) * i / (3 * S); } function Y(v) { return t + (Hh - t - b) * (hi - v) / (hi - lo); }
    x.strokeStyle = col.grid; x.lineWidth = 1; for (i = 0; i <= 3; i++) { x.beginPath(); x.moveTo(X(i * S), t); x.lineTo(X(i * S), Hh - b); x.stroke(); }
    x.strokeStyle = col.axis; x.beginPath(); x.moveTo(l, Y(0)); x.lineTo(W - r, Y(0)); x.stroke();
    [col.green, col.blue, col.orange].forEach(function (cl, k) { x.strokeStyle = cl; x.lineWidth = 2; x.beginPath(); vals[k].forEach(function (v, i) { if (i) x.lineTo(X(i), Y(v)); else x.moveTo(X(i), Y(v)); }); x.stroke(); });
    x.fillStyle = col.red; for (i = 0; i <= 3; i++) { x.beginPath(); x.arc(X(i * S), Y(0), 5, 0, 7); x.fill(); }
    x.fillStyle = col.muted; x.font = '12px system-ui, sans-serif'; x.textAlign = 'center'; ['A', 'B', 'C', 'A'].forEach(function (nm, i) { x.fillText(nm, X(i * S), Hh - 10); });
    x.textAlign = 'left'; x.fillText('how far each output is from the common image (stretched scale)', l, 12);
  });
  var cap = g.out(); cap.textContent = 'The three colors are the three outputs of the map. Walking from A to B to C and back, all three return to the same values (red dots) at each of the three points.';
  c.onresize = function () { g.redraw(); };
  calc(); g.redraw();
});
