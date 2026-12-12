/* Hadamard matrices: square grids of +1 and −1 in which any two rows agree in exactly half their places.
   Built in your browser two ways: Sylvester's doubling (sizes 1, 2, 4, 8, …) and Paley's recipe from squares modulo a
   prime p that leaves remainder 3 when divided by 4 (size p + 1), and products of the two. Every matrix shown is
   checked: each pair of rows is compared. Our own drawing. */
Gallery.piece('hadamard', function (g) {
  var M = Math, c = g.canvas({ aspect: 1, max: 520, min: 280, label: 'A square grid of two colors: a Hadamard matrix' });
  var H = [[1]], n = 1, how = '', rowA = -1, rowB = -1, ok = true;
  function sylv(k) { var h = [[1]], i; for (i = 0; i < k; i++) h = kron([[1, 1], [1, -1]], h); return h; }
  function kron(A, B) { var a = A.length, b = B.length, R = [], i, j; for (i = 0; i < a * b; i++) { R.push(new Array(a * b)); for (j = 0; j < a * b; j++) R[i][j] = A[(i / b) | 0][(j / b) | 0] * B[i % b][j % b]; } return R; }
  function paley(p) { // p prime, p ≡ 3 (mod 4): size p + 1
    var sq = {}, i, j; for (i = 1; i < p; i++) sq[(i * i) % p] = 1;
    function chi(a) { a = ((a % p) + p) % p; return a === 0 ? 0 : sq[a] ? 1 : -1; }
    var R = []; for (i = 0; i <= p; i++) { R.push(new Array(p + 1)); for (j = 0; j <= p; j++) R[i][j] = i === j ? 1 : i === 0 ? 1 : j === 0 ? -1 : chi(i - j); }
    return R;
  }
  function isPrime(m) { if (m < 2) return false; for (var d = 2; d * d <= m; d++) if (m % d === 0) return false; return true; }
  // sizes this page can build, up to 256: 2^a times 1 or times (p + 1)
  var SIZES = {}, a, p;
  for (a = 0; a <= 8; a++) SIZES[1 << a] = SIZES[1 << a] || { a: a, p: 0 };
  for (p = 3; p < 256; p += 4) if (isPrime(p)) for (a = 0; (p + 1) << a <= 256; a++) { var s = (p + 1) << a; if (!SIZES[s] || SIZES[s].a > a && SIZES[s].p === 0) { if (!SIZES[s]) SIZES[s] = { a: a, p: p }; } }
  var LIST = Object.keys(SIZES).map(Number).sort(function (x, y) { return x - y; });
  function build(m) {
    var s = SIZES[m]; n = m;
    H = s.p ? (s.a ? kron(sylv(s.a), paley(s.p)) : paley(s.p)) : sylv(s.a);
    how = s.p ? (s.a ? 'Paley’s recipe for the prime ' + s.p + ', doubled ' + s.a + (s.a === 1 ? ' time' : ' times') : 'Paley’s recipe for the prime ' + s.p) : (s.a ? 'Sylvester’s doubling, ' + s.a + (s.a === 1 ? ' time' : ' times') : 'the 1 × 1 matrix');
    ok = true; var i, j, k, d;
    for (i = 0; i < n && ok; i++) for (j = i + 1; j < n; j++) { d = 0; for (k = 0; k < n; k++) d += H[i][k] * H[j][k]; if (d !== 0) { ok = false; break; } }
    rowA = rowB = -1; report(); g.redraw();
  }
  function report() {
    st.innerHTML = 'Size <b>' + n + ' × ' + n + '</b>, made by ' + how + ' · checked here: ' + (ok ? '<b>all ' + g.fmt(n * (n - 1) / 2) + ' pairs of rows agree in exactly half their places</b>' : '<b>the check failed</b>');
    if (rowA >= 0 && rowB >= 0 && rowA !== rowB) { var s = 0; for (var k = 0; k < n; k++) if (H[rowA][k] === H[rowB][k]) s++; pr.innerHTML = 'Rows <b>' + (rowA + 1) + '</b> and <b>' + (rowB + 1) + '</b> agree in <b>' + s + '</b> places and differ in <b>' + (n - s) + '</b>.'; }
    else pr.textContent = n > 1 ? 'Tap two rows to compare them.' : '';
  }
  function geo() { var S = M.min(c.w, c.h) - 16, cs = S / n; return { cs: cs, ox: (c.w - S) / 2, oy: (c.h - S) / 2, S: S }; }
  g.draw(function (col) {
    var x = c.ctx, G = geo(), i, j; c.clear(col.bg);
    for (i = 0; i < n; i++) for (j = 0; j < n; j++) { x.fillStyle = H[i][j] > 0 ? col.green : (col.dark ? '#22332a' : '#e7efe9'); x.fillRect(G.ox + j * G.cs, G.oy + i * G.cs, M.ceil(G.cs) - (G.cs > 5 ? 1 : 0), M.ceil(G.cs) - (G.cs > 5 ? 1 : 0)); }
    [rowA, rowB].forEach(function (r, q) { if (r < 0) return; x.strokeStyle = q ? col.red : col.gold; x.lineWidth = 2.5; x.strokeRect(G.ox - 2, G.oy + r * G.cs - 1, G.S + 3, G.cs + 1); });
  });
  g.drag(c.el, { touch: 'pan-y', down: function (X, Y) { var G = geo(), r = M.floor((Y - G.oy) / G.cs); if (r < 0 || r >= n) return; if (rowA < 0 || (rowA >= 0 && rowB >= 0)) { rowA = r; rowB = -1; } else rowB = r; report(); g.redraw(); } });
  g.select({ label: 'Size', value: '12', options: LIST.map(function (m) { return [String(m), m + ' × ' + m]; }), change: function (v) { build(+v); } });
  var st = g.out(), pr = g.out(), mis = g.out();
  var miss = []; for (a = 4; a <= 256; a += 4) if (!SIZES[a]) miss.push(a);
  mis.innerHTML = 'These two recipes reach <b>' + LIST.filter(function (m) { return m >= 4; }).length + '</b> of the 64 multiples of 4 up to 256. They miss: ' + miss.join(', ') + '. Other recipes fill those in.';
  c.onresize = function () { g.redraw(); };
  build(12);
});
