/* Sewing & Knitting: "work out your numbers" for the knit-to-wear guides.
   The arithmetic follows the sources listed on each guide: hat circumference 13% under the head (Purl Soho hat sizing),
   Elizabeth Zimmermann's percentage system (hem 90%, cuff 20-25%, upper sleeve 35-50%, underarm 8%, neck 40% of K),
   and the top-down raglan rule of 8 increases every other round. */
(function (root) {
  'use strict';
  function mult(x, m) { var v = Math.round(x / m) * m; return v < m ? m : v; }
  function even(x) { return mult(x, 2); }
  function pct(a, k) { return Math.round(a / k * 100); }

  function beanie(i) {
    var g = i.gauge / 4, circ = i.head * 0.87, co = mult(circ * g, 8), sec = co / 8;
    return {
      co: co, sec: sec, circ: co / g, decRounds: sec - 1, crownRounds: 2 * (sec - 1), left: 8,
      rows: [
        ['Finished hat, around', {len: co / g}, 'about 13% smaller than the head'],
        ['Cast on', co + ' stitches', 'a multiple of 8'],
        ['Crown markers', 'every ' + sec + ' stitches', '8 sections'],
        ['Decrease rounds', (sec - 1) + ', with a plain round after each', 'ending with 8 stitches']
      ]
    };
  }

  function body(i) {
    var g = i.gauge / 4, fin = i.chest + i.ease, K = mult(fin * g, 4);
    return { g: g, rg: i.rows / 4, fin: K / g, K: K };
  }
  /* spacing of n shaping rounds over a length of rounds */
  function every(rounds, n) { return n > 0 ? Math.max(1, Math.floor(rounds / n)) : 0; }

  function drop(i, tee) {
    var b = body(i), K = b.K, g = b.g, rg = b.rg;
    var hem = tee ? K : mult(0.9 * K, 4);
    var B = even(0.475 * K), D = even(0.40 * K);
    if (((K / 2 - D / 2) % 2) !== 0) D += 2;
    var sh = (K / 2 - D / 2) / 2, depth = (B / 2) / g, A = mult(0.22 * K, 4);
    var o = { K: K, hem: hem, B: B, D: D, shoulder: sh, neckEach: D / 2, armRows: even(depth * rg), A: A, depth: depth };
    o.rows = [
      ['Finished chest', {len: b.fin}, 'body chest plus ease'],
      ['K, stitches around the body', K + ' stitches', ''],
    ];
    if (!tee) o.rows.push(['Cast on for the hem', hem + ' stitches', 'about 90% of K; increase ' + (K - hem) + ' after the ribbing']);
    else o.rows.push(['Cast on', K + ' stitches', '']);
    o.rows.push(['Front and back', (K / 2) + ' stitches each', 'half of K']);
    o.rows.push(['Armhole depth', {len: depth, extra: ', about ' + o.armRows + ' rows'}, 'half the top of the sleeve']);
    o.rows.push(['Each shoulder', sh + ' stitches', 'joined front to back']);
    o.rows.push(['Neck', (D / 2) + ' stitches on the front and ' + (D / 2) + ' on the back', D + ' in all, ' + pct(D, K) + '% of K']);
    o.rows.push(['Top of sleeve', 'pick up ' + B + ' stitches', pct(B, K) + '% of K']);
    if (tee) {
      o.rows.push(['Sleeve length', {len: 3.5, to: 4}, 'no shaping']);
    } else {
      var slen = i.cbw - (K / 2 / g) / 2, rib = 2, top = 1;
      var dec = (B - A) / 2, avail = (slen - rib - top) * rg;
      o.sleeveLen = slen; o.dec = dec; o.decEvery = every(avail, dec);
      o.rows.push(['Cuff', A + ' stitches', pct(A, K) + '% of K']);
      o.rows.push(['Sleeve length', {len: slen}, 'neck-to-wrist less half the body width']);
      o.rows.push(['Sleeve decreases', dec + ' decrease rounds, one about every ' + o.decEvery + ' rounds', '2 stitches each time']);
    }
    return o;
  }

  function raglan(i, hoodie) {
    var b = body(i), K = b.K, g = b.g, rg = b.rg;
    var U = Math.round(0.08 * K), CO = mult(0.40 * K, 6), F0 = CO / 3, S0 = CO / 6;
    var target = K / 2 - U;
    if (((target - F0) % 2) !== 0) { U += 1; target -= 1; }
    var N = (target - F0) / 2;
    var cap = even(0.40 * K) - U, Ns = N;
    if (S0 + 2 * N > cap) Ns = Math.max(0, Math.ceil((cap - S0) / 2));
    var S = S0 + 2 * Ns, upper = S + U, A = even(0.22 * K);
    if (((upper - A) % 2) !== 0) A += 1;
    var dec = (upper - A) / 2, rib = 2, top = 2, avail = (i.arm - rib - top) * rg;
    var o = { K: K, U: U, CO: CO, front0: F0, sleeve0: S0, N: N, Ns: Ns, front: target, sleeve: S, upper: upper, A: A, dec: dec,
      decEvery: every(avail, dec), yokeRounds: 2 * N, yokeDepth: 2 * N / rg, bodyTotal: 2 * target + 2 * U };
    o.rows = [
      ['Finished chest', {len: b.fin}, 'body chest plus ease'],
      ['K, stitches around the body', K + ' stitches', ''],
      ['Cast on at the neck', CO + ' stitches', pct(CO, K) + '% of K, a multiple of 6'],
      ['Markers', 'back ' + F0 + ', sleeve ' + S0 + ', front ' + F0 + ', sleeve ' + S0, 'thirds and sixths'],
      ['Increase rounds', N + ', every other round', '8 stitches each' + (Ns < N ? '; on the sleeves stop after ' + Ns : '')],
      ['Yoke when the increases end', {len: o.yokeDepth, extra: ' deep, ' + o.yokeRounds + ' rounds'}, 'front ' + target + ', back ' + target + ', sleeves ' + S + ' each'],
      ['Cast on at each underarm', U + ' stitches', 'about 8% of K'],
      ['Body after the split', o.bodyTotal + ' stitches', 'K'],
      ['Top of sleeve', upper + ' stitches', pct(upper, K) + '% of K'],
      ['Cuff', A + ' stitches', pct(A, K) + '% of K'],
      ['Sleeve decreases', dec + ' decrease rounds, one about every ' + o.decEvery + ' rounds', '2 stitches each time']
    ];
    if (hoodie) {
      var pb = even(14 * g), pt = even(7 * g), prow = even(7.5 * rg);
      o.pocketBottom = pb; o.pocketTop = pt; o.pocketDec = (pb - pt) / 2; o.pocketRows = prow;
      o.rows.push(['Hood', 'pick up ' + CO + ' stitches', 'one in each cast-on stitch']);
      o.rows.push(['Pocket, bottom edge', 'pick up ' + pb + ' stitches', 'about 14 inches wide']);
      o.rows.push(['Pocket shaping', o.pocketDec + ' decrease rows over about ' + prow + ' rows', 'ending with ' + pt + ' stitches']);
    }
    return o;
  }

  function yoke(i) {
    var b = body(i), K = b.K, g = b.g, rg = b.rg;
    var hem = even(0.9 * K), U = Math.round(0.08 * K), cuff = even(0.20 * K), S = even(0.40 * K);
    var inc = (S - cuff) / 2, rib = 2, avail = (i.arm - rib - 1) * rg;
    var joined = K + 2 * S - 4 * U, depth = b.fin / 4, rounds = Math.round(depth * rg);
    var d1 = joined - Math.floor(joined / 4), d2 = d1 - Math.floor(d1 / 3), d3 = d2 - Math.floor(d2 / 3);
    var o = { K: K, hem: hem, U: U, cuff: cuff, S: S, inc: inc, incEvery: every(avail, inc), joined: joined, depth: depth, rounds: rounds, d1: d1, d2: d2, d3: d3 };
    o.rows = [
      ['Finished chest', {len: b.fin}, 'body chest plus ease'],
      ['K, stitches around the body', K + ' stitches', ''],
      ['Cast on for the hem', hem + ' stitches', 'about 90% of K; increase ' + (K - hem) + ' after the ribbing'],
      ['Cuff', cuff + ' stitches', pct(cuff, K) + '% of K'],
      ['Sleeve increases', inc + ' increase rounds, one about every ' + o.incEvery + ' rounds', '2 stitches each time, up to ' + S + ' stitches'],
      ['Underarm stitches to set aside', U + ' on each sleeve and ' + U + ' at each side of the body', 'about 8% of K'],
      ['Stitches after joining', joined + ' stitches', K + ' + ' + S + ' + ' + S + ' − ' + (4 * U)],
      ['Yoke depth', {len: depth, extra: ', about ' + rounds + ' rounds'}, 'a quarter of the finished chest'],
      ['First decrease', 'after ' + Math.round(rounds / 2) + ' rounds: ' + joined + ' → ' + d1 + ' stitches', 'knit 2, knit 2 together'],
      ['Second decrease', 'after ' + Math.round(rounds * 0.75) + ' rounds: ' + d1 + ' → ' + d2 + ' stitches', 'knit 1, knit 2 together'],
      ['Third decrease', 'after ' + rounds + ' rounds: ' + d2 + ' → ' + d3 + ' stitches', pct(d3, K) + '% of K at the neck']
    ];
    return o;
  }

  var KINDS = {
    beanie: { f: beanie, fields: ['head', 'gauge'] },
    drop: { f: function (i) { return drop(i, false); }, fields: ['chest', 'ease', 'gauge', 'rows', 'cbw'], ease: 5 },
    tee: { f: function (i) { return drop(i, true); }, fields: ['chest', 'ease', 'gauge', 'rows'], ease: 2 },
    raglan: { f: function (i) { return raglan(i, false); }, fields: ['chest', 'ease', 'gauge', 'rows', 'arm'], ease: 3 },
    hoodie: { f: function (i) { return raglan(i, true); }, fields: ['chest', 'ease', 'gauge', 'rows', 'arm'], ease: 5 },
    yoke: { f: yoke, fields: ['chest', 'ease', 'gauge', 'rows', 'arm'], ease: 3 }
  };
  var FIELDS = {
    head: { label: 'Head, around', v: 22, len: 1, min: 9, max: 30 },
    chest: { label: 'Chest, body measurement', v: 38, len: 1, min: 16, max: 70 },
    ease: { label: 'Ease to add', v: 3, len: 1, min: -4, max: 30 },
    gauge: { label: 'Stitches in 4 in (10 cm)', v: 16, min: 6, max: 40 },
    rows: { label: 'Rows in 4 in (10 cm)', v: 20, min: 8, max: 60 },
    cbw: { label: 'Center back neck to wrist', v: 28, len: 1, min: 10, max: 45 },
    arm: { label: 'Arm length, armpit to wrist', v: 17, len: 1, min: 5, max: 30 }
  };
  var api = { compute: function (kind, i) { return KINDS[kind].f(i); }, KINDS: KINDS, FIELDS: FIELDS };
  if (typeof module !== 'undefined' && module.exports) { module.exports = api; return; }
  root.SWCALC = api;

  var D = root.document, box = D.querySelector('.sw-calc[data-calc]');
  if (!box) return;
  var kind = box.dataset.calc, spec = KINDS[kind], cm = false, vals = {};
  var KEY = 'trb-sewing-calc-v1';
  try { var sv = JSON.parse(root.localStorage.getItem(KEY) || 'null'); if (sv) { cm = !!sv.cm; vals = sv.vals || {}; } } catch (e) { }
  function save() { try { root.localStorage.setItem(KEY, JSON.stringify({ cm: cm, vals: vals })); } catch (e) { } }
  function frac(x) { /* nearest quarter inch as a mixed number */
    var q = Math.round(x * 4), w = Math.floor(q / 4), r = q - w * 4, f = ['', '¼', '½', '¾'][r];
    return (w || !f ? w : '') + f;
  }
  function len(x) { return cm ? (Math.round(x * 2.54 * 2) / 2) + ' cm' : frac(x) + ' in'; }
  function val(v) {
    if (typeof v === 'string') return v;
    return len(v.len) + (v.to ? ' to ' + len(v.to) : '') + (v.extra || '');
  }
  var form = box.querySelector('.sw-calc-in'), out = box.querySelector('.sw-calc-out');
  function get(k) { var f = FIELDS[k]; return (k in vals) ? vals[k] : (k === 'ease' && spec.ease != null ? spec.ease : f.v); }
  function build() {
    var h = '<div class="sw-calc-units" role="group" aria-label="Units"><button type="button" data-cu="in" aria-pressed="' + (!cm) + '">inches</button><button type="button" data-cu="cm" aria-pressed="' + cm + '">cm</button></div>';
    spec.fields.forEach(function (k) {
      var f = FIELDS[k], v = get(k);
      if (f.len && cm) v = Math.round(v * 2.54 * 2) / 2;
      h += '<label><span>' + f.label + (f.len ? ' (' + (cm ? 'cm' : 'in') + ')' : '') + '</span><input type="number" inputmode="decimal" step="' + (f.len ? '0.5' : '1') + '" data-k="' + k + '" value="' + v + '"></label>';
    });
    form.innerHTML = h; show();
  }
  function show() {
    var i = {}, bad = false;
    spec.fields.forEach(function (k) {
      var f = FIELDS[k], v = get(k);
      if (!isFinite(v) || v < f.min || v > f.max) bad = true;
      i[k] = v;
    });
    if (bad) { out.innerHTML = '<p class="hs-small">Enter your measurements and gauge to see the numbers.</p>'; return; }
    var r = spec.f(i), h = '<table class="hs-table sw-calc-t"><tbody>';
    r.rows.forEach(function (row) { h += '<tr><th scope="row">' + row[0] + '</th><td><b>' + val(row[1]) + '</b>' + (row[2] ? '<small>' + row[2] + '</small>' : '') + '</td></tr>'; });
    out.innerHTML = h + '</tbody></table>';
  }
  form.addEventListener('input', function (e) {
    var k = e.target.dataset.k; if (!k) return;
    var v = parseFloat(e.target.value);
    vals[k] = FIELDS[k].len && cm ? v / 2.54 : v; save(); show();
  });
  form.addEventListener('click', function (e) {
    var b = e.target.closest('button[data-cu]'); if (!b) return;
    cm = b.dataset.cu === "cm"; save(); build();
  });
  build();
})(typeof window !== 'undefined' ? window : this);
