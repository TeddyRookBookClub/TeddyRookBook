/* Skies of the Past (/science-lab/skies-of-the-past/): the sky for any place and any moment from 3000 BC to AD 2100.
   Astronomy in core.js, star data in data.js. Two views: the whole sky as a round chart, and looking toward the horizon. */
(function () {
  'use strict';
  var L = window.TRBLab, C = window.SkyCore, SD = window.SKYDATA, D = Math.PI / 180, $ = function (i) { return document.getElementById(i); };
  if (!$('sp-cv')) return;
  var STARS = C.Stars(SD.s), NAMES = SD.n, CON = SD.c, IX = {}, k;
  for (k in NAMES) IX[NAMES[k]] = +k;
  var EN = { UMa: 'Great Bear', UMi: 'Little Bear', Vir: 'Maiden', Pup: 'Ship’s Stern', Cae: 'Chisel', Ser: 'Serpent' };
  var PLACES = [['Giza, Egypt', 29.98, 31.13], ['Babylon', 32.54, 44.42], ['Jerusalem', 31.78, 35.23], ['Athens', 37.97, 23.73], ['Alexandria', 31.2, 29.92], ['Rome', 41.89, 12.49], ['Kaifeng, China', 34.8, 114.31], ['Tepeyac, Mexico City', 19.48, -99.12], ['Cusco, Peru', -13.52, -71.98], ['Rapa Nui (Easter Island)', -27.11, -109.35], ['Padua, Italy', 45.41, 11.88], ['Philadelphia', 39.95, -75.15], ['Houston', 29.76, -95.37], ['London', 51.48, 0], ['Nairobi, Kenya', -1.29, 36.82], ['Sydney, Australia', -33.87, 151.21], ['Tromsø, Norway', 69.65, 18.96], ['South Pole', -90, 0]];
  // [id, menu text, place, year (astronomical), month, day, hour, view, azimuth, note]
  var MOM = [
    ['giza', 'Giza, 2560 BC: another pole star', 0, -2559, 3, 21, 22, 'look', 0, 'Look due north. The sky turns around a point near Thuban, a star in the Dragon. Polaris, our pole star, is far from the center.'],
    ['cross', 'Jerusalem, 1000 BC: the Southern Cross', 2, -999, 5, 1, 21, 'look', 180, 'Look due south. The whole Southern Cross stands above the horizon. From Jerusalem today only its top star ever clears it, by about one degree.'],
    ['pair', 'Jerusalem, 17 June 2 BC: two planets as one', 2, -1, 6, 17, 20, 'look', 290, 'Venus and Jupiter, the two brightest planets, stand almost on top of each other after sunset. Some people have suggested this as the Star of Bethlehem. Others prefer a different event, or none.'],
    ['guest', 'Kaifeng, 4 July 1054: a new star', 6, 1054, 7, 4, 3.6, 'look', 72, 'Chinese astronomers recorded a “guest star” near the horn of the Bull. It could be seen by day for 23 days. It was a star exploding, and its remains are the Crab Nebula. Tap it.'],
    ['tepeyac', 'Tepeyac, 12 December 1531: before dawn', 7, 1531, 12, 12, 5.5, 'dome', 0, 'The hours before sunrise on the day tradition gives for the image of Our Lady of Guadalupe. In the calendar then in use, it was also the day of the winter solstice.'],
    ['galileo', 'Padua, 7 January 1610: Galileo and Jupiter', 10, 1610, 1, 7, 19, 'look', 100, 'The night Galileo first saw small stars beside Jupiter. They were its moons. Tap Jupiter to find it.'],
    ['phila', 'Philadelphia, 4 July 1776', 11, 1776, 7, 4, 22, 'dome', 0, 'The sky on the evening of the day the Declaration of Independence was adopted.'],
    ['moonday', 'Houston, 20 July 1969: people on the Moon', 12, 1969, 7, 20, 20.9, 'look', 250, 'The Moon over Houston on the evening of the first Moon walk. The two astronauts were on the part of it you can see.'],
    ['midnight', 'Tromsø, 21 June 2026: the midnight Sun', 16, 2026, 6, 21, 0, 'look', 0, 'Midnight by the Sun, and the Sun is up. It stays up all day and all night here in early summer.']
  ];
  var MON = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
  var S = { jdl: 0, lat: 40, lon: -75, place: 'Your part of the world', view: 'dome', az: 180, alt: 28, fov: 95, lines: true, names: true, stars: false, eng: false, day: false, path: false, speed: '0', play: false, sel: null, mom: null };
  var BIG = CON.slice().sort(function (a, b) { function n(o) { return (/^(Ori|UMa|Cru|Sco|Leo|Tau|Cas|Boo|Vir|Gem|Dra|UMi|Sgr|Aqr|Lib|Cen)$/.test(o[0]) ? 100 : 0) + o[3].reduce(function (t, l) { return t + l.length; }, 0); } return n(b) - n(a); });
  var cv = L.canvas($('sp-cv')), M, BO, POS = [], PT = [], dirty = true, acc = 0, F = {}, hits = [];
  var YMIN = -2999, YMAX = 2100;

  // ---------- state
  function yearText(y) { return y > 0 ? (y < 1000 ? 'AD ' + y : String(y)) : (1 - y) + ' BC'; }
  function clock(h) { var m = Math.round(h * 60) % 1440; return ('0' + Math.floor(m / 60)).slice(-2) + ':' + ('0' + m % 60).slice(-2); }
  function set(jdl) {
    var lo = C.jdOf(YMIN, 1, 1, 0), hi = C.jdOf(YMAX, 12, 31, 23.98);
    if (jdl <= lo || jdl >= hi) { jdl = Math.max(lo, Math.min(hi, jdl)); play(false); }
    S.jdl = jdl; dirty = true;
  }
  function calc() {
    M = C.moment(S.jdl, S.lat, S.lon); BO = C.bodies(M);
    for (var i = 0; i < STARS.length; i++) { var v = C.starAt(STARS[i], M.t), n = C.neu(M, v); POS[i] = n; }
    var d = C.dateOf(S.jdl), g = guest(); F.date = d;
    F.sun = C.altaz(BO[0].n); F.guest = g ? { n: C.neu(M, C.vec(83.633 * D, 22.0145 * D)), m: g } : null;
    F.pole = [Math.cos(S.lat * D), 0, Math.sin(S.lat * D)];
  }
  function guest() { // the supernova of 1054: seen from 4 July 1054, by day for 23 days, at night for about 653 days
    var t = Math.floor(S.jdl + 0.5) - Math.floor(C.jdOf(1054, 7, 4, 0) + 0.5); if (t < 0 || t > 653) return null;
    return t <= 23 ? -5 : -5 + (t - 23) / 630 * 11;
  }

  // ---------- projection: unit [north, east, up] -> screen
  function proj(n) {
    if (S.view === 'dome') { if (n[2] < 0) return null; var r = F.R * (90 - Math.asin(n[2]) / D) / 90, h = Math.hypot(n[0], n[1]) || 1; return [F.cx - r * n[1] / h, F.cy - r * n[0] / h]; }
    var f = C.dot(n, F.f); if (f < -0.35) return null; var q = F.k / (1 + f); return [F.cx + C.dot(n, F.r) * q, F.cy - C.dot(n, F.u) * q];
  }
  function camera() {
    F.w = cv.w; F.h = cv.h; F.cx = cv.w / 2; F.cy = cv.h / 2;
    if (S.view === 'dome') { F.R = Math.min(cv.w, cv.h) / 2 - 24; return; }
    var a = S.az * D, b = S.alt * D, ca = Math.cos(a), sa = Math.sin(a), cb = Math.cos(b), sb = Math.sin(b);
    F.f = [cb * ca, cb * sa, sb]; F.r = [-sa, ca, 0]; F.u = [-sb * ca, -sb * sa, cb];
    F.k = Math.max(cv.w, cv.h) / 2 / Math.tan(S.fov * D / 4);
  }
  function mix(a, b, t) { t = Math.max(0, Math.min(1, t)); return 'rgb(' + [0, 1, 2].map(function (i) { return Math.round(a[i] + (b[i] - a[i]) * t); }).join(',') + ')'; }
  function skyColor() { var s = S.day ? -20 : F.sun.alt; return s < -6 ? mix([20, 42, 74], [8, 17, 32], (-6 - s) / 12) : mix([20, 42, 74], [92, 150, 205], (s + 6) / 12); }
  function limit() { var s = S.day ? -20 : F.sun.alt; return s > 0 ? -4.4 : s > -6 ? -4 + (-s) / 6 * 5.2 : Math.min(6.5, 1.2 + (-6 - s) / 10 * 5.3); }
  function tint(ci) { return ci < 0 ? '#cfe0ff' : ci < 0.35 ? '#f2f6ff' : ci < 0.8 ? '#fff8e6' : ci < 1.3 ? '#ffe3b8' : '#ffc896'; }

  function text(c, s, x, y, col, size, align, bold) { c.font = (bold ? '600 ' : '') + (size || 12) + 'px system-ui,sans-serif'; c.textAlign = align || 'left'; c.textBaseline = 'middle'; c.lineWidth = 3; c.strokeStyle = 'rgba(6,14,26,.75)'; c.strokeText(s, x, y); c.fillStyle = col; c.fillText(s, x, y); }

  function draw() {
    var c = cv.c, i, j, p, q, lim = limit(), dome = S.view === 'dome', ground = '#0c1a14'; camera(); hits = [];
    c.setTransform(cv.dpr, 0, 0, cv.dpr, 0, 0); c.fillStyle = ground; c.fillRect(0, 0, cv.w, cv.h);
    c.save(); c.beginPath();
    if (dome) c.arc(F.cx, F.cy, F.R, 0, 7);
    else { var sb = Math.sin(S.alt * D), rr = F.k / sb, up = F.k * Math.cos(S.alt * D) / sb; c.arc(F.cx, F.cy - up, rr, 0, 7); } // the horizon is a circle in this projection
    c.fillStyle = skyColor(); c.fill(); c.clip();
    if (S.path) polePath(c);
    // constellation figures
    var fade = Math.max(0, Math.min(1, (lim + 1) / 5)), p0 = proj(S.lat >= 0 ? F.pole : [-F.pole[0], 0, -F.pole[2]]);
    if (S.lines && fade > 0) {
      c.strokeStyle = 'rgba(108,199,154,' + (0.5 * fade) + ')'; c.lineWidth = 1.2; c.beginPath();
      CON.forEach(function (o) { o[3].forEach(function (l) { for (j = 1; j < l.length; j++) { if (POS[l[j - 1]][2] < 0 && POS[l[j]][2] < 0) continue; p = proj(POS[l[j - 1]]); q = proj(POS[l[j]]); if (p && q && Math.hypot(p[0] - q[0], p[1] - q[1]) < F.w) { c.moveTo(p[0], p[1]); c.lineTo(q[0], q[1]); } } }); });
      c.stroke();
    }
    // stars
    var zoom = dome ? Math.min(1.15, F.R / 300) : Math.min(1.5, 95 / S.fov * 0.95);
    for (i = STARS.length - 1; i >= 0; i--) {
      var s = STARS[i]; if (s.m > lim || POS[i][2] < 0) continue; p = proj(POS[i]); if (!p || p[0] < -5 || p[1] < -5 || p[0] > cv.w + 5 || p[1] > cv.h + 5) continue;
      c.globalAlpha = Math.min(1, 0.35 + (lim - s.m) * 0.35); c.fillStyle = tint(s.ci); c.beginPath(); c.arc(p[0], p[1], Math.max(0.65, (3.6 - s.m * 0.62) * zoom), 0, 7); c.fill();
      if (s.m < 4) hits.push({ x: p[0], y: p[1], star: i, r: 14 });
    }
    c.globalAlpha = 1;
    // names
    var boxes = [], put = function (w, x, y) { for (var b = 0; b < boxes.length; b++) if (Math.abs(boxes[b][0] - x) < (boxes[b][2] + w) / 2 + 4 && Math.abs(boxes[b][1] - y) < 14) return false; boxes.push([x, y, w]); return true; };
    BO.forEach(function (b) { if (b.n[2] > 0 && b.mag < lim + 0.5 && (q = proj(b.n))) boxes.push([q[0] + 30, q[1], 80]); }); // keep planet names clear
    if (p0 && Math.abs(S.lat) > 3) boxes.push([p0[0] + 55, p0[1] + 11, 100]);
    if (S.names && fade > 0.2) BIG.forEach(function (o) { // biggest figures first; a name that would cover another is left out
      var x = 0, y = 0, n = 0, z = 0; o[3].forEach(function (l) { l.forEach(function (m) { z++; if (POS[m][2] > 0.02) { q = proj(POS[m]); if (q) { x += q[0]; y += q[1]; n++; } } }); });
      if (n < 2 || n < z * 0.45) return; x /= n; y /= n; if (x < 0 || y < 0 || x > cv.w || y > cv.h) return;
      var size = dome ? 11.5 : 13, nm = S.eng ? EN[o[0]] || o[2].replace(/\u2005/g, ' ') : o[1], w; c.font = size + 'px system-ui,sans-serif'; w = c.measureText(nm).width;
      if (dome && Math.hypot(Math.abs(x - F.cx) + w / 2, y - F.cy) > F.R - 3) return; if (!put(w, x, y)) return;
      text(c, nm, x, y, 'rgba(226,192,114,' + Math.min(1, fade + 0.15) + ')', size, 'center');
    });
    if (S.stars) for (k in NAMES) { i = +k; if (STARS[i].m > Math.min(lim, 2.6) || POS[i][2] < 0) continue; p = proj(POS[i]); if (p) text(c, NAMES[k], p[0] + 7, p[1] - 7, '#dfe9f5', 11); }
    // pole of the sky
    var pn = S.lat >= 0 ? F.pole : [-F.pole[0], 0, -F.pole[2]]; p = proj(pn);
    if (p && Math.abs(S.lat) > 3) { c.strokeStyle = '#ff9d8a'; c.lineWidth = 1.6; c.beginPath(); c.moveTo(p[0] - 7, p[1]); c.lineTo(p[0] + 7, p[1]); c.moveTo(p[0], p[1] - 7); c.lineTo(p[0], p[1] + 7); c.stroke(); text(c, 'the sky turns here', p[0] + 10, p[1] + 11, '#ffb8a8', 11); }
    // guest star, planets, Moon, Sun
    if (F.guest && F.guest.n[2] > 0 && F.guest.m < Math.max(lim, -4.4)) { p = proj(F.guest.n); if (p) { c.fillStyle = '#fff'; c.shadowColor = '#fff'; c.shadowBlur = 14; c.beginPath(); c.arc(p[0], p[1], Math.max(2, 5 - F.guest.m * 0.5), 0, 7); c.fill(); c.shadowBlur = 0; text(c, 'Guest star', p[0] + 12, p[1], '#fff', 13, 'left', true); hits.push({ x: p[0], y: p[1], guest: true, r: 26 }); } }
    var used = [];
    BO.slice().reverse().forEach(function (b) {
      if (b.n[2] < (b.name === 'Sun' ? -0.01 : 0)) return; p = proj(b.n); if (!p) return;
      if (b.name === 'Sun') { c.fillStyle = '#ffd65c'; c.shadowColor = '#ffd65c'; c.shadowBlur = 24; c.beginPath(); c.arc(p[0], p[1], 11, 0, 7); c.fill(); c.shadowBlur = 0; text(c, 'Sun', p[0] + 15, p[1], '#ffe9a8', 13, 'left', true); }
      else if (b.name === 'Moon') { moon(c, p); text(c, 'Moon', p[0] + 14, p[1], '#f4f4ee', 13, 'left', true); }
      else {
        if (b.mag > lim + 0.5) return; c.fillStyle = { Mars: '#ff8a5c', Saturn: '#ffe0a0', Jupiter: '#fff1d0', Venus: '#ffffff', Mercury: '#e6ddd0' }[b.name]; c.beginPath(); c.arc(p[0], p[1], Math.max(2.4, 4.2 - b.mag * 0.55), 0, 7); c.fill();
        var ty = p[1]; used.forEach(function (u) { if (Math.abs(u[0] - p[0]) < 60 && Math.abs(u[1] - ty) < 14) ty = u[1] + 15; }); used.push([p[0], ty]); var left2 = dome && Math.hypot(p[0] + 65 - F.cx, p[1] - F.cy) > F.R; text(c, b.name, p[0] + (left2 ? -10 : 10), ty, '#ffc9a3', 13, left2 ? 'right' : 'left', true);
      }
      hits.push({ x: p[0], y: p[1], body: b.name, r: 20 });
    });
    if (S.sel) { var h = selPos(); if (h && h[2] > 0 && (p = proj(h))) { c.strokeStyle = '#ffd37a'; c.lineWidth = 2; c.beginPath(); c.arc(p[0], p[1], 13, 0, 7); c.stroke(); } }
    c.restore();
    // horizon and directions
    c.strokeStyle = '#b8963e'; c.lineWidth = 2;
    if (dome) { c.beginPath(); c.arc(F.cx, F.cy, F.R, 0, 7); c.stroke(); [['N', 0, -1], ['E', -1, 0], ['S', 0, 1], ['W', 1, 0]].forEach(function (a) { text(c, a[0], F.cx + a[1] * (F.R + 13), F.cy + a[2] * (F.R + 13), '#e6ece8', 15, 'center', true); }); }
    else {
      var sb2 = Math.sin(S.alt * D); c.beginPath(); c.arc(F.cx, F.cy - F.k * Math.cos(S.alt * D) / sb2, F.k / sb2, 0, 7); c.stroke();
      ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'].forEach(function (n, a) { q = proj([Math.cos(a * 45 * D), Math.sin(a * 45 * D), 0]); if (q && q[0] > 5 && q[0] < cv.w - 5 && q[1] < cv.h + 20) text(c, n, q[0], Math.min(cv.h - 12, q[1] + 15), '#e6ece8', n.length > 1 ? 12 : 16, 'center', true); });
    }
    hud(); info(); check();
  }
  function moon(c, p) {
    var m = BO[1], s = BO[0], e = C.sepDeg(m.v, s.v), q = null, a, kf = (1 - Math.cos(e * D)) / 2, R = 9; // lit fraction from the angle to the Sun
    // direction on the screen toward the Sun: step a little along the great circle
    var t = [0, 1, 2].map(function (i) { return m.n[i] + 0.02 * s.n[i]; }), l = Math.hypot(t[0], t[1], t[2]); t = t.map(function (x) { return x / l; }); q = proj(t);
    a = q ? Math.atan2(q[1] - p[1], q[0] - p[0]) : 0;
    c.save(); c.translate(p[0], p[1]); c.rotate(a); c.fillStyle = '#5b6470'; c.beginPath(); c.arc(0, 0, R, 0, 7); c.fill();
    c.fillStyle = '#f7f5e8'; c.beginPath(); c.arc(0, 0, R, -Math.PI / 2, Math.PI / 2); c.ellipse(0, 0, Math.abs(1 - 2 * kf) * R, R, 0, Math.PI / 2, -Math.PI / 2, kf < 0.5); c.fill(); c.restore();
    F.moonLit = kf;
  }
  function polePath(c) {
    var y, p, q, n; c.strokeStyle = 'rgba(255,157,138,.75)'; c.lineWidth = 2; c.setLineDash([5, 4]); c.beginPath(); q = null;
    for (y = -3000; y <= 2100; y += 50) { n = C.neu(M, C.pole((y - 2000) / 100)); if (S.lat < 0) n = [-n[0], -n[1], -n[2]]; p = proj(n); if (p && q) c.lineTo(p[0], p[1]); else if (p) c.moveTo(p[0], p[1]); q = p; }
    c.stroke(); c.setLineDash([]);
    [[-2999, '3000 BC'], [-1999, '2000 BC'], [-999, '1000 BC'], [1, 'AD 1'], [1000, '1000'], [2000, '2000']].forEach(function (a) { n = C.neu(M, C.pole((a[0] - 2000) / 100)); if (S.lat < 0) n = [-n[0], -n[1], -n[2]]; p = proj(n); if (p) { c.fillStyle = '#ff9d8a'; c.beginPath(); c.arc(p[0], p[1], 3, 0, 7); c.fill(); var pp = proj(S.lat >= 0 ? F.pole : [-F.pole[0], 0, -F.pole[2]]); if (!pp || Math.hypot(pp[0] - p[0], pp[1] - p[1]) > 45) text(c, a[1], p[0] + 6, p[1] - 8, '#ffb8a8', 10.5); } });
  }

  // ---------- words
  function selPos() { return S.sel.guest ? (F.guest && F.guest.n) : S.sel.body ? BO.filter(function (b) { return b.name === S.sel.body; })[0].n : POS[S.sel.star]; }
  function dirName(az) { return ['north', 'northeast', 'east', 'southeast', 'south', 'southwest', 'west', 'northwest'][Math.round(az / 45) % 8]; }
  function sunWord() { var a = F.sun.alt; return a > -0.8 ? 'The Sun is up' : a > -6 ? 'Bright twilight' : a > -12 ? 'Twilight: the brightest stars show' : a > -18 ? 'Almost fully dark' : 'Full night'; }
  function dateText() { var d = F.date; return d.d + ' ' + MON[d.m - 1] + ' ' + yearText(d.y); }
  function hud() { $('sp-hud').innerHTML = '<b>' + S.place + '</b><br>' + dateText() + ', ' + clock(F.date.h) + '<br>' + sunWord(); }
  function info() {
    var o = $('sp-info'), h, a; if (!S.sel) { o.textContent = 'Tap a star, a planet or the Moon to see what it is.'; return; }
    h = selPos(); if (!h) { o.textContent = 'That star is not in the sky on this date.'; return; } a = C.altaz(h);
    var nm = S.sel.guest ? 'The guest star of 1054' : S.sel.body || NAMES[S.sel.star] || 'A star', con = '';
    if (S.sel.star != null) CON.forEach(function (c) { if (!con && c[3].some(function (l) { return l.indexOf(S.sel.star) >= 0; })) con = c[1]; });
    var t = '<b>' + nm + '</b>' + (con ? ', in the figure of ' + con : '') + '. ' + (a.alt > 0 ? Math.round(a.alt) + '° above the horizon in the ' + dirName(a.az) + '.' : 'It is below the horizon now.');
    if (S.sel.star != null) { var pd = C.sepDeg(C.pole(M.t), C.starAt(STARS[S.sel.star], M.t)); if (pd < 15) t += ' It is ' + pd.toFixed(1) + '° from the north pole of the sky.'; }
    if (S.sel.body === 'Moon') t += ' ' + Math.round((1 - Math.cos(C.sepDeg(BO[1].v, BO[0].v) * D)) / 2 * 100) + '% of its face is lit.';
    o.innerHTML = t;
  }
  function readout() {
    var d = F.date, best = [99, ''], t = M.t, P = C.pole(t); if (S.lat < 0) P = P.map(function (x) { return -x; });
    for (var i = 0; i < STARS.length; i++) { if (STARS[i].m > 4.0) continue; var s = C.sepDeg(P, C.starAt(STARS[i], t)); if (s < best[0]) best = [s, i]; }
    var up = 0; for (i = 0; i < STARS.length; i++) if (STARS[i].m <= 5 && POS[i][2] > 0) up++;
    var nm = NAMES[best[1]]; if (!nm) { CON.forEach(function (c) { if (!nm && c[3].some(function (l) { return l.indexOf(best[1]) >= 0; })) nm = 'a star in ' + c[1]; }); }
    $('sp-read').innerHTML = [['Calendar', d.julian ? 'Julian' : 'Gregorian (today’s)'], ['Sun’s height', L.fmt(F.sun.alt, 0) + '°'], ['Nearest fairly bright star to the ' + (S.lat < 0 ? 'south' : 'north') + ' pole of the sky', (nm || 'an unnamed star') + ', ' + best[0].toFixed(1) + '° away'], ['Stars above the horizon that a good eye could see at night (to magnitude 5)', String(up)]].map(function (r) { return '<dt>' + r[0] + '</dt><dd>' + r[1] + '</dd>'; }).join('');
  }
  function sync() {
    var d = F.date, ae = document.activeElement; $('sp-tm').value = Math.round(d.h * 60) % 1440; $('sp-tm-o').textContent = clock(d.h);
    if (ae !== $('sp-d')) $('sp-d').value = d.d; $('sp-m').value = d.m; if (ae !== $('sp-y')) $('sp-y').value = d.y > 0 ? d.y : 1 - d.y; $('sp-era').value = d.y > 0 ? 'AD' : 'BC';
    if (ae !== $('sp-lat')) $('sp-lat').value = +S.lat.toFixed(2); if (ae !== $('sp-lon')) $('sp-lon').value = +S.lon.toFixed(2); readout();
  }

  // ---------- missions
  var MIS = [
    { id: 'pole', title: 'Find the old pole star', goal: 'Stand north of the equator and go to a year when Thuban is within half a degree of the point the sky turns around.' },
    { id: 'cross', title: 'The Cross over Athens', goal: 'See the whole Southern Cross above the horizon, in the dark, from Athens. You will have to travel in time.' },
    { id: 'guest', title: 'The guest star', goal: 'Find and tap the star that appeared in 1054.' },
    { id: 'mid', title: 'Sun at midnight', goal: 'Find a place and date where the Sun is up at 00:00, without using the list of moments.' },
    { id: 'north', title: 'Noon Sun in the north', goal: 'Stand where the Sun is in the north at 12:00.' },
    { id: 'pair', title: 'Two planets together', goal: 'Find two planets less than 1° apart in a dark sky, on a date that is not in the list of moments.' }
  ], MI = L.missions($('sp-missions'), 'skies-past', MIS);
  function win(id) { if (MI.done(id)) L.toast($('sp-view'), 'Mission done: ' + MIS.filter(function (m) { return m.id === id; })[0].title); }
  var CRUX = CON.filter(function (c) { return c[0] === 'Cru'; })[0], touched = false;
  function check() {
    if (!touched) return; var d = F.date, i, j;
    if (S.lat > 5 && C.sepDeg(C.pole(M.t), C.starAt(STARS[IX.Thuban], M.t)) < 0.5) win('pole');
    if (S.lat > 37.4 && S.lat < 38.6 && F.sun.alt < -12 && CRUX[3].every(function (l) { return l.every(function (n) { return POS[n][2] > 0; }); })) win('cross');
    var mins = Math.round(d.h * 60) % 1440;
    if (!S.mom && mins === 0 && F.sun.alt > 0.3) win('mid');
    if (mins >= 710 && mins <= 730 && F.sun.alt > 5 && (F.sun.az < 25 || F.sun.az > 335)) win('north');
    if (!S.mom && !S.play && F.sun.alt < -8) for (i = 2; i < 7; i++) for (j = i + 1; j < 7; j++) if (BO[i].n[2] > 0 && BO[j].n[2] > 0 && C.sepDeg(BO[i].v, BO[j].v) < 1) win('pair');
  }

  // ---------- controls
  function press(g, a, v) { [].forEach.call(g.querySelectorAll('button'), function (b) { b.setAttribute('aria-pressed', b.getAttribute(a) === v ? 'true' : 'false'); }); }
  function view(v) { S.view = v; press($('sp-views'), 'data-view', v); $('sp-tip').textContent = v === 'dome' ? 'The whole sky at once, as if you lay on your back. The middle is straight up and the edge is the horizon. East is on the left because you are looking up, not down at a map.' : 'Drag to look around. Pinch, scroll or use + and − to zoom.'; dirty = true; }
  function play(on) { S.play = on; if (on && S.speed === '0') { S.speed = 'h'; press($('sp-speed'), 'data-speed', 'h'); } var b = $('sp-play'); b.textContent = on ? '❚❚' : '▶'; b.setAttribute('aria-label', on ? 'Pause' : 'Play'); acc = 0; }
  function mark(m) { S.mom = m; if (!m) { $('sp-scene').value = ''; $('sp-note').textContent = ''; } touched = true; }
  function moment(id) {
    var m = MOM.filter(function (x) { return x[0] === id; })[0]; if (!m) return; play(false); var p = PLACES[m[2]]; S.place = p[0]; S.lat = p[1]; S.lon = p[2]; $('sp-place').value = String(m[2]);
    if (m[8] != null) { S.az = m[8]; S.alt = 28; S.fov = 95; } S.sel = null; mark(m); $('sp-scene').value = id; $('sp-note').textContent = m[9]; view(m[7]); S.path = id === 'giza'; $('sp-path').checked = S.path; set(C.jdOf(m[3], m[4], m[5], m[6]));
  }
  function now() { var t = new Date(); S.lon = -t.getTimezoneOffset() / 4; if (S.lon > 180) S.lon -= 360; S.lat = 40; S.place = 'Now, at latitude 40° N in your time zone'; $('sp-place').value = ''; set(t.getTime() / 86400000 + 2440587.5 + S.lon / 360); }
  function readDate() {
    var y = Math.max(1, Math.round(+$('sp-y').value || 1)), m = +$('sp-m').value, d = Math.max(1, Math.min(31, Math.round(+$('sp-d').value || 1))), bc = $('sp-era').value === 'BC'; y = bc ? 1 - y : y; y = Math.max(YMIN, Math.min(YMAX, y));
    var h = C.dateOf(S.jdl).h, dim = [31, y % 4 === 0 && (y <= 1582 || y % 100 !== 0 || y % 400 === 0) ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m - 1]; mark(null); set(C.jdOf(y, m, Math.min(d, dim), h));
  }
  $('sp-m').innerHTML = MON.map(function (m, i) { return '<option value="' + (i + 1) + '">' + m + '</option>'; }).join('');
  $('sp-place').innerHTML = '<option value="">Other</option>' + PLACES.map(function (p, i) { return '<option value="' + i + '">' + p[0] + '</option>'; }).join('');
  $('sp-scene').innerHTML = '<option value="">Choose…</option>' + MOM.map(function (m) { return '<option value="' + m[0] + '">' + m[1] + '</option>'; }).join('');
  $('sp-views').onclick = function (e) { var b = e.target.closest('button'); if (b) view(b.dataset.view); };
  $('sp-speed').onclick = function (e) { var b = e.target.closest('button'); if (!b) return; S.speed = b.dataset.speed; press(this, 'data-speed', S.speed); play(S.speed !== '0'); if (S.speed !== '0') mark(null); };
  $('sp-play').onclick = function () { play(!S.play); if (S.play) mark(null); };
  $('sp-now').onclick = function () { play(false); mark(null); now(); };
  function zoom(f) { if (S.view === 'dome') { view('look'); return; } S.fov = Math.max(12, Math.min(130, S.fov * f)); dirty = true; }
  $('sp-zin').onclick = function () { zoom(0.75); }; $('sp-zout').onclick = function () { if (S.view === 'look' && S.fov >= 129) view('dome'); else if (S.view === 'look') zoom(1.34); };
  $('sp-tm').oninput = function () { var d = C.dateOf(S.jdl); mark(null); play(false); set(C.jdOf(d.y, d.m, d.d, +this.value / 60)); };
  ['sp-d', 'sp-m', 'sp-y', 'sp-era'].forEach(function (i) { $(i).onchange = readDate; });
  function step(n) { var d = C.dateOf(S.jdl), y = d.y + n; if (y < YMIN || y > YMAX) return; mark(null); set(C.jdOf(y, d.m, d.m === 2 ? Math.min(28, d.d) : d.d, d.h)); }
  [['sp-c1', -100], ['sp-y1', -1], ['sp-y2', 1], ['sp-c2', 100]].forEach(function (a) { $(a[0]).onclick = function () { step(a[1]); }; });
  $('sp-place').onchange = function () { if (this.value === '') return; var p = PLACES[+this.value], h = C.dateOf(S.jdl); S.place = p[0]; S.lat = p[1]; S.lon = p[2]; mark(null); set(C.jdOf(h.y, h.m, h.d, h.h)); };
  ['sp-lat', 'sp-lon'].forEach(function (i) { $(i).onchange = function () { S.lat = Math.max(-90, Math.min(90, +$('sp-lat').value || 0)); S.lon = Math.max(-180, Math.min(180, +$('sp-lon').value || 0)); S.place = Math.abs(S.lat).toFixed(1) + '° ' + (S.lat < 0 ? 'S' : 'N') + ', ' + Math.abs(S.lon).toFixed(1) + '° ' + (S.lon < 0 ? 'W' : 'E'); $('sp-place').value = ''; mark(null); dirty = true; }; });
  $('sp-scene').onchange = function () { if (this.value) moment(this.value); };
  [['sp-lines', 'lines'], ['sp-names', 'names'], ['sp-stars', 'stars'], ['sp-eng', 'eng'], ['sp-dayl', 'day'], ['sp-path', 'path']].forEach(function (a) { $(a[0]).onchange = function () { S[a[1]] = this.checked; dirty = true; }; });
  // pointer: drag to look, tap to pick, pinch to zoom
  var el = $('sp-cv'), ptr = {}, moved = 0, pinch = 0;
  function count() { return Object.keys(ptr).length; }
  function dist() { var a = Object.keys(ptr).map(function (x) { return ptr[x]; }); return Math.hypot(a[0][0] - a[1][0], a[0][1] - a[1][1]); }
  el.addEventListener('pointerdown', function (e) { ptr[e.pointerId] = [e.clientX, e.clientY]; moved = count() > 1 ? 99 : 0; if (S.view === 'look') try { el.setPointerCapture(e.pointerId); } catch (x) { } if (count() === 2) pinch = dist(); });
  el.addEventListener('pointermove', function (e) {
    var p = ptr[e.pointerId]; if (!p) return; var dx = e.clientX - p[0], dy = e.clientY - p[1]; p[0] = e.clientX; p[1] = e.clientY; moved += Math.abs(dx) + Math.abs(dy); if (S.view !== 'look') return;
    if (count() === 2) { var d = dist(); if (pinch) { S.fov = Math.max(12, Math.min(130, S.fov * pinch / d)); dirty = true; } pinch = d; return; }
    var g = S.fov / Math.max(cv.w, cv.h); S.az = (S.az - dx * g / Math.max(0.35, Math.cos(S.alt * D)) + 360) % 360; S.alt = Math.max(3, Math.min(88, S.alt + dy * g)); dirty = true;
  });
  function upEv(e) {
    if (!ptr[e.pointerId]) return; delete ptr[e.pointerId]; pinch = 0; if (e.type !== 'pointerup' || moved > 8) return; var r = el.getBoundingClientRect(), x = e.clientX - r.left, y = e.clientY - r.top, b = null, bd = 1e9;
    hits.forEach(function (h) { var q = Math.hypot(h.x - x, h.y - y); if (q < h.r + 6 && q - (h.star == null ? 8 : 0) < bd) { bd = q - (h.star == null ? 8 : 0); b = h; } });
    S.sel = b ? { star: b.star, body: b.body, guest: b.guest } : null; if (b && b.guest) win('guest'); dirty = true;
  }
  ['pointerup', 'pointercancel', 'pointerleave'].forEach(function (n) { el.addEventListener(n, upEv); });
  el.addEventListener('wheel', function (e) { if (S.view !== 'look' || !(e.ctrlKey || document.activeElement === el)) return; e.preventDefault(); zoom(e.deltaY > 0 ? 1.08 : 0.926); }, { passive: false });
  el.addEventListener('keydown', function (e) {
    var k = e.key, d = { ArrowLeft: [-5, 0], ArrowRight: [5, 0], ArrowUp: [0, 5], ArrowDown: [0, -5] }[k];
    if (d) { e.preventDefault(); if (S.view === 'look') { S.az = (S.az + d[0] + 360) % 360; S.alt = Math.max(3, Math.min(88, S.alt + d[1])); dirty = true; } else { mark(null); set(S.jdl + (d[0] ? d[0] / 5 / 24 : d[1] / 5)); } }
    else if (k === ' ') { e.preventDefault(); $('sp-play').click(); } else if (k === '+' || k === '=') zoom(0.8); else if (k === '-') $('sp-zout').click(); else if (k === '1') view('dome'); else if (k === '2') view('look');
  });
  function touch() { el.style.touchAction = S.view === 'look' ? 'none' : 'pan-y'; }

  var lastW = 0, lastH = 0, slow = 0, left = 0; // left: the part of a day carried over between year steps
  L.loop(function (dt) {
    if (S.play) {
      if (S.speed === 'h') set(S.jdl + dt / 24);
      else { acc += dt * (S.speed === 'd' ? 5 : 100); var n = Math.floor(acc); if (n) { acc -= n; if (S.speed === 'd') set(S.jdl + n); else { left += n * 365.2422; var days = Math.floor(left); left -= days; set(S.jdl + days); } } }
    }
    if (cv.w !== lastW || cv.h !== lastH) { lastW = cv.w; lastH = cv.h; dirty = true; }
    if (!dirty) return; dirty = false; touch(); calc(); draw(); slow++; if (!S.play || slow % 8 === 0) sync();
  }, el);
  view('dome'); moment('giza'); touched = false;
  if (/[?&]debug\b/.test(location.search)) window.SkiesDebug = { S: S, F: F, moment: moment, view: view, set: function (j) { mark(null); set(j); }, touch: function () { dirty = true; }, get M() { return M; }, get BO() { return BO; }, POS: POS, CRUX: CRUX, IX: IX, hits: function () { return hits; } };
})();
