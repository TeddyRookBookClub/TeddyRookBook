/* Skies of the Past: the astronomy, with no drawing (window.SkyCore; also loads in Node for tests).
   Stars: J2000 places moved by proper motion, turned to the equator of the date with the long-term precession model of
   J. Vondrak, N. Capitaine and P. Wallace, Astronomy & Astrophysics 534, A22 (2011), as coded in the ERFA library
   (github.com/liberfa/erfa, routines ltpequ and ltpecl; Copyright (C) 2013-2023 NumFOCUS Foundation, BSD-style licence).
   Sun, Moon, planets: Astronomy Engine (Don Cross, MIT). Clock: local mean time, UT = local - longitude/15.
   Years are astronomical inside the code: 1 BC = 0, 2 BC = -1. Dates before 15 October 1582 are in the Julian calendar.
   Refraction, nutation and aberration of starlight are left out (each well under a degree). */
(function (root) {
  'use strict';
  var D = Math.PI / 180, AS = D / 3600, TAU = 2 * Math.PI, A = root.Astronomy || (typeof require === 'function' ? require('./astronomy.min.js') : null);
  function floor(x) { return Math.floor(x); }
  // ---- calendar
  var GREG = 2299160.5; // 15 Oct 1582
  function jdOf(y, m, d, h) { // date at local clock h (hours) -> day number at that place (a "local" JD)
    var greg = y > 1582 || (y === 1582 && (m > 10 || (m === 10 && d >= 15))), Y = y, M = m;
    if (M <= 2) { Y--; M += 12; }
    var B = greg ? 2 - floor(Y / 100) + floor(floor(Y / 100) / 4) : 0;
    return floor(365.25 * (Y + 4716)) + floor(30.6001 * (M + 1)) + d + B - 1524.5 + (h || 0) / 24;
  }
  function dateOf(jd) {
    var j = jd + 0.5, Z = floor(j + 1e-9), F = Math.max(0, j - Z), a = Z;
    if (Z >= 2299161) { var al = floor((Z - 1867216.25) / 36524.25); a = Z + 1 + al - floor(al / 4); }
    var B = a + 1524, C = floor((B - 122.1) / 365.25), E = floor(365.25 * C), G = floor((B - E) / 30.6001), m = G < 14 ? G - 1 : G - 13;
    return { y: m > 2 ? C - 4716 : C - 4715, m: m, d: B - E - floor(30.6001 * G), h: F * 24, julian: Z < 2299161 };
  }
  // ---- vectors and matrices
  function vec(ra, de) { var c = Math.cos(de); return [c * Math.cos(ra), c * Math.sin(ra), Math.sin(de)]; }
  function cross(a, b) { return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]; }
  function unit(a) { var n = Math.hypot(a[0], a[1], a[2]); return [a[0] / n, a[1] / n, a[2] / n]; }
  function dot(a, b) { return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]; }
  function mul(M, v) { return [dot(M[0], v), dot(M[1], v), dot(M[2], v)]; }
  // ---- long-term precession: the poles of the equator and of the ecliptic, in J2000 axes
  var QP = [[5453.282155, 0.4252841, -0.00037173, -0.000000152], [-73750.930350, -0.7675452, -0.00018725, 0.000000231]],
    QE = [[256.75, -819.940624, 75004.344875, 81491.287984, 1558.515853], [708.15, -8444.676815, 624.033993, 787.163481, 7774.939698], [274.20, 2600.009459, 1251.136893, 1251.296102, -2219.534038], [241.45, 2755.175630, -1102.212834, -1257.950837, -2523.969396], [2309.00, -167.659835, -2660.664980, -2966.799730, 247.850422], [492.20, 871.855056, 699.291817, 639.744522, -846.485643], [396.10, 44.769698, 153.167220, 131.600209, -1393.124055], [288.90, -512.313065, -950.865637, -445.040117, 368.526116], [231.10, -819.415595, 499.754645, 584.522874, 749.045012], [1610.00, -538.071099, -145.188210, -89.756563, 444.704518], [620.00, -189.793622, 558.116553, 524.429630, 235.934465], [157.87, -402.922932, -23.923029, -13.549067, 374.049623], [220.30, 179.516345, -165.405086, -210.157124, -171.330180], [1200.00, -9.814756, 9.344131, -44.919798, -22.899655]],
    EP = [[5851.607687, -0.1189000, -0.00028913, 0.000000101], [-1600.886300, 1.1689818, -0.00000020, -0.000000437]],
    EE = [[708.15, -5486.751211, -684.661560, 667.666730, -5523.863691], [2309.00, -17.127623, 2446.283880, -2354.886252, -549.747450], [1620.00, -617.517403, 399.671049, -428.152441, -310.998056], [492.20, 413.442940, -356.652376, 376.202861, 421.535876], [1183.00, 78.614193, -186.387003, 184.778874, -36.776172], [622.00, -180.732815, -316.800070, 335.321713, -145.278396], [882.00, -87.676083, 198.296701, -185.138669, -34.744450], [547.00, 46.140315, 101.135679, -120.972830, 22.885731]];
  function series(P, Q, t) {
    var x = 0, y = 0, i, a, w = 1;
    for (i = 0; i < Q.length; i++) { a = TAU * t / Q[i][0]; x += Math.cos(a) * Q[i][1] + Math.sin(a) * Q[i][3]; y += Math.cos(a) * Q[i][2] + Math.sin(a) * Q[i][4]; }
    for (i = 0; i < 4; i++) { x += P[0][i] * w; y += P[1][i] * w; w *= t; }
    return [x * AS, y * AS];
  }
  function pole(t) { var q = series(QP, QE, t); return [q[0], q[1], Math.sqrt(1 - q[0] * q[0] - q[1] * q[1])]; } // north celestial pole at t centuries from 2000
  function eclPole(t) { var q = series(EP, EE, t), e = 84381.406 * AS, w = Math.sqrt(1 - q[0] * q[0] - q[1] * q[1]); return [q[0], -q[1] * Math.cos(e) - w * Math.sin(e), -q[1] * Math.sin(e) + w * Math.cos(e)]; }
  function precMatrix(t) { var p = pole(t), x = unit(cross(p, eclPole(t))); return [x, cross(p, x), p]; } // J2000 -> mean equator and equinox of date
  // ---- time
  function gmst(jdUT, t) { // IAU 2006, radians
    var u = jdUT - 2451545.0, era;
    era = TAU * (0.7790572732640 + 0.00273781191135448 * u + (u - floor(u)));
    return era + (0.014506 + (4612.156534 + (1.3915817 + (-0.00000044 + (-0.000029956 - 0.0000000368 * t) * t) * t) * t) * t) * AS;
  }
  // ---- one moment at one place. jdl = local mean day number, lat and lon in degrees (east +)
  function moment(jdl, lat, lon) {
    var jdUT = jdl - lon / 360, T = new A.AstroTime(jdUT - 2451545.0), t = T.tt / 36525, P = precMatrix(t), lst = gmst(jdUT, t) + lon * D, la = lat * D,
      cl = Math.cos(lst), sl = Math.sin(lst), cp = Math.cos(la), sp = Math.sin(la),
      // rows: north, east, up, in equator-of-date axes
      N = [-sp * cl, -sp * sl, cp], E = [-sl, cl, 0], U = [cp * cl, cp * sl, sp],
      H = [N, E, U].map(function (r) { return [r[0] * P[0][0] + r[1] * P[1][0] + r[2] * P[2][0], r[0] * P[0][1] + r[1] * P[1][1] + r[2] * P[2][1], r[0] * P[0][2] + r[1] * P[1][2] + r[2] * P[2][2]]; });
    return { jdl: jdl, jdUT: jdUT, T: T, t: t, P: P, H: H, U: U, lat: lat, lon: lon, lst: lst };
  }
  function neu(M, v) { return mul(M.H, v); }                    // J2000 unit vector -> [north, east, up]
  function altaz(n) { return { alt: Math.asin(Math.max(-1, Math.min(1, n[2]))) / D, az: ((Math.atan2(n[1], n[0]) / D) + 360) % 360 }; }
  var BODY = ['Sun', 'Moon', 'Mercury', 'Venus', 'Mars', 'Jupiter', 'Saturn'];
  function bodies(M) {
    return BODY.map(function (b) {
      var g = A.GeoVector(b, M.T, true), r = Math.hypot(g.x, g.y, g.z), v = [g.x / r, g.y / r, g.z / r], n;
      if (b === 'Moon') { // the Moon is near enough that your place on Earth matters
        var k = 6371.0 / 149597870.7 / r, u = [0, 1, 2].map(function (j) { return M.H[2][j]; });
        v = unit([v[0] - k * u[0], v[1] - k * u[1], v[2] - k * u[2]]);
      }
      n = neu(M, v);
      return { name: b, v: v, n: n, r: r, mag: b === 'Sun' ? -26.7 : A.Illumination(b, M.T).mag };
    });
  }
  // ---- stars
  function Stars(d) {
    var n = d.length / 6, o = [], i, ra, de, p, e, q, k = AS / 1000;
    for (i = 0; i < n; i++) {
      ra = d[6 * i] / 1000 * D; de = d[6 * i + 1] / 1000 * D; p = vec(ra, de);
      e = [-Math.sin(ra), Math.cos(ra), 0]; q = [-Math.sin(de) * Math.cos(ra), -Math.sin(de) * Math.sin(ra), Math.cos(de)];
      o.push({ p: p, d: [0, 1, 2].map(function (j) { return (e[j] * d[6 * i + 4] + q[j] * d[6 * i + 5]) * k; }), m: d[6 * i + 2] / 100, ci: d[6 * i + 3] / 100 });
    }
    return o;
  }
  function starAt(s, t) { var y = t * 100; return unit([s.p[0] + s.d[0] * y, s.p[1] + s.d[1] * y, s.p[2] + s.d[2] * y]); }
  function sepDeg(a, b) { return Math.atan2(Math.hypot.apply(null, cross(a, b)), dot(a, b)) / D; }
  root.SkyCore = { jdOf: jdOf, dateOf: dateOf, moment: moment, neu: neu, altaz: altaz, bodies: bodies, Stars: Stars, starAt: starAt, pole: pole, eclPole: eclPole, precMatrix: precMatrix, gmst: gmst, sepDeg: sepDeg, vec: vec, dot: dot, D: D, GREG: GREG };
  if (typeof module !== 'undefined' && module.exports) module.exports = root.SkyCore;
})(typeof window !== 'undefined' ? window : globalThis);
