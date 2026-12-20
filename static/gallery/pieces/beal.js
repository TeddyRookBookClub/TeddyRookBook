/* Beal's conjecture: every way of writing power + power = power (exponents 3 and up) uses three numbers that share a
   prime factor. The page lists every perfect power up to a limit, tries every pair, and marks each pair whose sum is
   again a power: gold when the three numbers share a factor, blue when they do not. With exponents 3 and up no blue
   dot ever appears; allow squares and they appear at once. Every dot is found by search in your browser. Our own
   drawing. */
Gallery.piece('beal', function (g) {
  var M = Math, c = g.canvas({ aspect: 1, max: 540, min: 290, label: 'A square chart of dots: each dot is a pair of powers whose sum is also a power' });
  var L = 1e6, minE = 3, vals = [], rep = {}, rank = {}, sols = [], sel = -1, clamped = false;
  function gcd(a, b) { while (b) { var t = a % b; a = b; b = t; } return a; }
  function primes(n) { var out = [], d; for (d = 2; d * d <= n; d++) if (n % d === 0) { out.push(d); while (n % d === 0) n /= d; } if (n > 1) out.push(n); return out; }
  function build() {
    clamped = minE === 2 && L > 1e6; var lim = clamped ? 1e6 : L, a, e, v, i, j, s;
    rep = { 1: [1, minE] };
    for (a = 2; (minE === 3 ? a * a * a : a * a) <= lim; a++) for (e = minE, v = minE === 3 ? a * a * a : a * a; v <= lim; e++, v *= a) if (!rep[v] || rep[v][0] > a) rep[v] = [a, e];
    vals = Object.keys(rep).map(Number).sort(function (x, y) { return x - y; });
    rank = {}; vals.forEach(function (x, k) { rank[x] = k; });
    sols = [];
    for (i = 0; i < vals.length; i++) for (j = i; j < vals.length; j++) { s = vals[i] + vals[j]; if (s > lim) break; if (rep[s]) sols.push({ u: vals[i], w: vals[j], s: s, f: gcd(vals[i], vals[j]) }); }
    sel = -1; for (i = 0; i < sols.length; i++) if (sols[i].u === 27 && sols[i].w === 216) sel = i;
    if (sel < 0 && sols.length) sel = 0;
    report(); g.redraw();
  }
  function pw(v) { var r = rep[v]; return r[0] === 1 ? '1' : r[0] + '<sup>' + r[1] + '</sup>'; }
  function eq(o) { return pw(o.u) + ' + ' + pw(o.w) + ' = ' + pw(o.s); }
  function report() {
    var lim = clamped ? 1e6 : L, shared = sols.filter(function (o) { return o.f > 1; }).length, free = sols.length - shared;
    st.innerHTML = 'Powers up to <b>' + g.fmt(lim) + '</b> with exponent ' + minE + ' or more: <b>' + g.fmt(vals.length) + '</b>. Pairs whose sum is also such a power: <b>' + g.fmt(sols.length) + '</b>. Sharing a factor (gold): <b>' + g.fmt(shared) + '</b>. Sharing none (blue): <b>' + g.fmt(free) + '</b>.' + (clamped ? ' With squares allowed this page stops at 1,000,000.' : '');
    if (sel >= 0) {
      var o = sols[sel], A = rep[o.u][0], B = rep[o.w][0], C = rep[o.s][0], f = gcd(gcd(A, B), C);
      pr.innerHTML = '<b>' + eq(o) + '</b> &nbsp;(' + g.fmt(o.u) + ' + ' + g.fmt(o.w) + ' = ' + g.fmt(o.s) + '). ' + (f > 1 ? 'All three are multiples of <b>' + primes(f).join('</b> and of <b>') + '</b>.' : '<b>No prime divides all three.</b>');
    } else pr.textContent = 'No pair adds up to another power here.';
    var show = minE === 2 ? sols.filter(function (o) { return o.f === 1; }) : sols;
    ls.innerHTML = (minE === 2 ? 'Some with no shared factor: ' : 'The first few: ') + show.slice(0, 9).map(eq).join(' &nbsp;·&nbsp; ') + (show.length > 9 ? ' &nbsp;· …' : '');
  }
  function geo() { var m = 34, S = M.min(c.w, c.h) - m - 12; return { ox: m, oy: 8, S: S }; }
  function pos(G, k) { return vals.length > 1 ? k / (vals.length - 1) * G.S : 0; }
  g.draw(function (col) {
    var x = c.ctx, G = geo(), i, o, px, py, r = sols.length > 400 ? 2 : sols.length > 60 ? 3 : 4.5;
    c.clear(col.bg);
    x.fillStyle = col.panel; x.fillRect(G.ox, G.oy, G.S, G.S); x.strokeStyle = col.grid; x.lineWidth = 1; x.strokeRect(G.ox + 0.5, G.oy + 0.5, G.S, G.S);
    x.beginPath(); x.moveTo(G.ox, G.oy + G.S); x.lineTo(G.ox + G.S, G.oy); x.strokeStyle = col.grid; x.stroke();
    x.fillStyle = col.muted; x.font = '11px system-ui, sans-serif'; x.textBaseline = 'top';
    (G.S < 400 ? [0, 0.33, 0.66, 1] : [0, 0.25, 0.5, 0.75, 1]).forEach(function (t, q, arr) { var k = M.round(t * (vals.length - 1)), lab = g.fmt(vals[k]); x.textAlign = q === 0 ? 'left' : q === arr.length - 1 ? 'right' : 'center'; x.fillText(lab, G.ox + pos(G, k), G.oy + G.S + 5); });
    x.save(); x.translate(12, G.oy + G.S / 2); x.rotate(-M.PI / 2); x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText('second power (in order, not to scale)', 0, 0); x.restore();
    function dot(k1, k2, o, on) { px = G.ox + pos(G, k1); py = G.oy + G.S - pos(G, k2); x.beginPath(); x.arc(px, py, on ? r + 2.5 : r, 0, 2 * M.PI); x.fillStyle = o.f > 1 ? col.gold : col.blue; x.globalAlpha = on ? 1 : 0.85; x.fill(); x.globalAlpha = 1; if (on) { x.strokeStyle = col.ink; x.lineWidth = 2; x.stroke(); } }
    for (i = 0; i < sols.length; i++) { if (i === sel) continue; o = sols[i]; dot(rank[o.u], rank[o.w], o, false); if (o.u !== o.w) dot(rank[o.w], rank[o.u], o, false); }
    if (sel >= 0) { o = sols[sel]; dot(rank[o.u], rank[o.w], o, true); if (o.u !== o.w) dot(rank[o.w], rank[o.u], o, true); }
  });
  g.drag(c.el, { touch: 'pan-y', down: function (X, Y) {
    var G = geo(), best = -1, bd = 22 * 22, i, o, d;
    function tryIt(k1, k2, i) { var dx = G.ox + pos(G, k1) - X, dy = G.oy + G.S - pos(G, k2) - Y; d = dx * dx + dy * dy; if (d < bd) { bd = d; best = i; } }
    for (i = 0; i < sols.length; i++) { o = sols[i]; tryIt(rank[o.u], rank[o.w], i); tryIt(rank[o.w], rank[o.u], i); }
    if (best >= 0) { sel = best; report(); g.redraw(); }
  } });
  g.select({ label: 'Exponents allowed', value: '3', options: [['3', '3 and up (Beal’s rule)'], ['2', '2 and up (squares too)']], change: function (v) { minE = +v; build(); } });
  g.select({ label: 'Numbers up to', value: '1000000', options: [['10000', '10,000'], ['1000000', '1,000,000'], ['100000000', '100,000,000'], ['10000000000', '10,000,000,000']], change: function (v) { L = +v; build(); } });
  var st = g.out(), pr = g.out(), ls = g.out();
  c.onresize = function () { g.redraw(); };
  build();
});
