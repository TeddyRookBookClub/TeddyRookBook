/* The light curve on /earth-and-space/vanishing-star/. Reads j1223.json: { "a:W1": [[mjd, mag], …], "n:W1", "a:W2", "n:W2",
   "s:SkyMapper i", … } (a = AllWISE 2010, n = NEOWISE 2014–2023, s = SkyMapper) and draws magnitude against date, brighter up.
   Buttons choose the view (all years, August 2010, August 2016); a box turns the visible-light points on or off. */
(function () {
  'use strict';
  var host = document.getElementById('sh-lc'); if (!host) return;
  function css(n, d) { var v = getComputedStyle(document.documentElement).getPropertyValue(n).trim(); return v || d; }
  function year(mjd) { return 2000 + (mjd - 51544.5) / 365.25; }
  function dateStr(mjd) { var d = new Date((mjd - 40587) * 86400000); return d.getUTCDate() + ' ' + ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][d.getUTCMonth()] + ' ' + d.getUTCFullYear(); }
  var VIEWS = { all: { t: [55100, 60300], label: 'All years' }, y2010: { t: [55410, 55424], label: 'August 2010' }, y2016: { t: [57598, 57614], label: 'August 2016' } };
  var view = 'all', showVis = true, D = null, usual = { W1: 10.47, W2: 9.80 };
  var bar = document.createElement('div'); bar.className = 'sh-lc-bar';
  Object.keys(VIEWS).forEach(function (k) { var b = document.createElement('button'); b.type = 'button'; b.textContent = VIEWS[k].label; b.setAttribute('aria-pressed', k === view ? 'true' : 'false'); b.addEventListener('click', function () { view = k; [].forEach.call(bar.querySelectorAll('button'), function (x) { x.setAttribute('aria-pressed', x === b ? 'true' : 'false'); }); draw(); }); bar.appendChild(b); });
  var lab = document.createElement('label'), cb = document.createElement('input'); cb.type = 'checkbox'; cb.checked = true; lab.appendChild(cb); lab.appendChild(document.createTextNode(' Visible light')); bar.appendChild(lab);
  cb.addEventListener('change', function () { showVis = cb.checked; draw(); });
  var cv = document.createElement('canvas'), note = document.createElement('p'); note.className = 'sh-lc-note'; cv.setAttribute('role', 'img');
  host.appendChild(bar); host.appendChild(cv); host.appendChild(note);
  function series() {
    var S = [{ k: 'a:W1', c: '#1d5fb8', n: '3.4 µm (infrared)', sq: true }, { k: 'n:W1', c: '#1d5fb8', n: '3.4 µm (infrared)' }, { k: 'a:W2', c: '#c0561b', n: '4.6 µm (infrared)', sq: true }, { k: 'n:W2', c: '#c0561b', n: '4.6 µm (infrared)' }];
    if (showVis) S.push({ k: 's:SkyMapper z', c: css('--muted', '#555'), n: 'SkyMapper z (red visible light)', tri: -1 }, { k: 's:SkyMapper i', c: '#6d3fc4', n: 'SkyMapper i (red visible light)', tri: 1 });
    return S;
  }
  function draw() {
    if (!D) return;
    var W = Math.max(280, host.clientWidth - 14), H = W < 520 ? 300 : 400, dpr = window.devicePixelRatio || 1, x = cv.getContext('2d');
    cv.width = W * dpr; cv.height = H * dpr; cv.style.height = H + 'px'; x.setTransform(dpr, 0, 0, dpr, 0, 0);
    var ink = css('--ink', '#1e1e1e'), mut = css('--muted', '#566159'), line = css('--line', '#d5ddd8');
    var m = { l: 46, r: 12, t: 12, b: 56 }, t0 = VIEWS[view].t[0], t1 = VIEWS[view].t[1], S = series(), lo = 99, hi = -99, n = 0;
    S.forEach(function (s) { (D[s.k] || []).forEach(function (p) { if (p[0] >= t0 && p[0] <= t1) { lo = Math.min(lo, p[1]); hi = Math.max(hi, p[1]); n++; } }); });
    if (view !== 'all') { lo = Math.min(lo, usual.W2); hi = Math.max(hi, usual.W1); }
    lo = Math.floor(lo - 0.4); hi = Math.ceil(hi + 0.4);
    function px(t) { return m.l + (t - t0) / (t1 - t0) * (W - m.l - m.r); } function py(v) { return m.t + (v - lo) / (hi - lo) * (H - m.t - m.b); }
    x.clearRect(0, 0, W, H); x.font = '12px system-ui,sans-serif'; x.lineWidth = 1;
    for (var v = lo; v <= hi; v++) { x.strokeStyle = line; x.beginPath(); x.moveTo(m.l, py(v)); x.lineTo(W - m.r, py(v)); x.stroke(); x.fillStyle = mut; x.textAlign = 'right'; x.fillText(String(v), m.l - 6, py(v) + 4); }
    x.textAlign = 'center';
    if (view === 'all') { for (var y = 2010; y <= 2024; y += (W < 520 ? 4 : 2)) { var t = 51544.5 + (y - 2000) * 365.25, X = px(t); if (X < m.l || X > W - m.r) continue; x.strokeStyle = line; x.beginPath(); x.moveTo(X, m.t); x.lineTo(X, H - m.b); x.stroke(); x.fillStyle = mut; x.fillText(String(y), X, H - m.b + 15); } }
    else { var step = W < 520 ? 4 : 2; for (var d = Math.ceil(t0); d <= t1; d += step) { var X2 = px(d); if (X2 > W - m.r - 18) continue; x.strokeStyle = line; x.beginPath(); x.moveTo(X2, m.t); x.lineTo(X2, H - m.b); x.stroke(); x.fillStyle = mut; x.fillText(dateStr(d).replace(/ \d{4}$/, ''), X2, H - m.b + 15); }
      [['W1', '#1d5fb8'], ['W2', '#c0561b']].forEach(function (u) { x.strokeStyle = u[1]; x.setLineDash([5, 4]); x.beginPath(); x.moveTo(m.l, py(usual[u[0]])); x.lineTo(W - m.r, py(usual[u[0]])); x.stroke(); x.setLineDash([]); });
      x.fillStyle = mut; x.textAlign = 'right'; x.fillText('dashed: usual brightness', W - m.r - 4, py(usual.W2) - 6); }
    x.save(); x.translate(13, (m.t + H - m.b) / 2); x.rotate(-Math.PI / 2); x.textAlign = 'center'; x.fillStyle = mut; x.fillText('magnitude (brighter ↑)', 0, 0); x.restore();
    S.forEach(function (s) { x.fillStyle = s.c; x.strokeStyle = s.c; x.lineWidth = 1.4; (D[s.k] || []).forEach(function (p) { if (p[0] < t0 || p[0] > t1) return; var a = px(p[0]), b = py(p[1]), r = view === 'all' ? 2.6 : 4;
      if (s.tri) { x.beginPath(); x.moveTo(a, b - s.tri * (r + 2)); x.lineTo(a - r - 1, b + s.tri * r); x.lineTo(a + r + 1, b + s.tri * r); x.closePath(); x.fill(); }
      else if (s.sq) { x.strokeRect(a - r, b - r, 2 * r, 2 * r); } else { x.beginPath(); x.arc(a, b, r, 0, 7); x.fill(); } }); });
    // legend
    var names = [], lx = m.l, ly = H - 22; S.forEach(function (s) { if (names.indexOf(s.n) < 0) names.push(s.n); });
    x.textAlign = 'left'; names.forEach(function (nm) { var s = S.filter(function (q) { return q.n === nm; })[0], w = x.measureText(nm).width + 26; if (lx + w > W - m.r) { lx = m.l; ly += 16; } x.fillStyle = s.c; x.beginPath(); x.arc(lx + 5, ly - 4, 4, 0, 7); x.fill(); x.fillStyle = ink; x.fillText(nm, lx + 14, ly); lx += w; });
    cv.setAttribute('aria-label', 'Brightness of the star, ' + VIEWS[view].label + ': ' + n + ' measurements.');
    note.textContent = view === 'all' ? 'Two deep drops stand out, in August 2010 and August 2016. Open squares are the 2010 mission; dots are 2014 to 2023.'
      : view === 'y2016' ? 'August 2016: twenty exposures over a day and a half, all about 3 magnitudes below the usual level, and one more ten days later, partly recovered.'
      : 'August 2010: the star changes by 2 magnitudes within six days. The satellite caught the event partway through.';
  }
  var src = host.getAttribute('data-src');
  fetch(src).then(function (r) { return r.json(); }).then(function (j) { D = j; draw(); }).catch(function () { note.textContent = 'The chart could not be loaded.'; });
  var tm; window.addEventListener('resize', function () { clearTimeout(tm); tm = setTimeout(draw, 150); });
  try { new MutationObserver(draw).observe(document.documentElement, { attributes: true, attributeFilter: ['data-theme'] }); } catch (e) { }
})();
