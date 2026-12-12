/* Shapes of Space: shared mathematics for the 3-sphere labs (Inside a Finite Universe, Light Knots).
   Points of the 3-sphere are unit quaternions [w, x, y, z]. No drawing here, so it can be tested with node. */
(function (root) {
  'use strict';
  var PHI = (1 + Math.sqrt(5)) / 2;
  function qmul(a, b) {
    return [a[0] * b[0] - a[1] * b[1] - a[2] * b[2] - a[3] * b[3], a[0] * b[1] + a[1] * b[0] + a[2] * b[3] - a[3] * b[2],
            a[0] * b[2] - a[1] * b[3] + a[2] * b[0] + a[3] * b[1], a[0] * b[3] + a[1] * b[2] - a[2] * b[1] + a[3] * b[0]];
  }
  function dot(a, b) { return a[0] * b[0] + a[1] * b[1] + a[2] * b[2] + a[3] * b[3]; }
  function norm(a) { var n = Math.sqrt(dot(a, a)); return [a[0] / n, a[1] / n, a[2] / n, a[3] / n]; }
  function key(a) { return a.map(function (v) { return Math.round(v * 1e5); }).join(','); }

  /* The binary icosahedral group: 120 unit quaternions. 8 like ±1, 16 like (±1 ±i ±j ±k)/2, and 96 from the
     even permutations of (0, ±1, ±φ, ±1/φ)/2. */
  function group120() {
    var out = [], seen = {}, i, j, k, s;
    function add(q) { var kk = key(q); if (!seen[kk]) { seen[kk] = 1; out.push(q); } }
    for (i = 0; i < 4; i++) for (s = -1; s <= 1; s += 2) { var e = [0, 0, 0, 0]; e[i] = s; add(e); }
    for (i = 0; i < 16; i++) add([(i & 1 ? 1 : -1) / 2, (i & 2 ? 1 : -1) / 2, (i & 4 ? 1 : -1) / 2, (i & 8 ? 1 : -1) / 2]);
    var even = [[0, 1, 2, 3], [0, 2, 3, 1], [0, 3, 1, 2], [1, 0, 3, 2], [1, 2, 0, 3], [1, 3, 2, 0], [2, 0, 1, 3], [2, 1, 3, 0], [2, 3, 0, 1], [3, 0, 2, 1], [3, 1, 0, 2], [3, 2, 1, 0]];
    var base = [0, 1, PHI, 1 / PHI];
    for (i = 0; i < 12; i++) for (j = 0; j < 8; j++) {
      var v = [0, 0, 0, 0], sg = [1, j & 1 ? 1 : -1, j & 2 ? 1 : -1, j & 4 ? 1 : -1];
      for (k = 0; k < 4; k++) v[even[i][k]] = sg[k] * base[k] / 2;
      add(v);
    }
    return out;
  }

  /* The 120 rooms: each group element is the center of one dodecahedron. A corner of the room around 1 is the point
     midway between 1 and three neighboring centers that are also neighbors of each other. Returns the 20 corners
     and 30 edges of the home room; the other rooms are g times these. */
  function homeCell(G) {
    var one = [1, 0, 0, 0], c36 = Math.cos(Math.PI / 5), nb = G.filter(function (g) { return Math.abs(dot(g, one) - c36) < 1e-6; });
    var verts = [], owners = [], a, b, c;
    for (a = 0; a < nb.length; a++) for (b = a + 1; b < nb.length; b++) for (c = b + 1; c < nb.length; c++) {
      if (Math.abs(dot(nb[a], nb[b]) - c36) < 1e-6 && Math.abs(dot(nb[a], nb[c]) - c36) < 1e-6 && Math.abs(dot(nb[b], nb[c]) - c36) < 1e-6) {
        verts.push(norm([1 + nb[a][0] + nb[b][0] + nb[c][0], nb[a][1] + nb[b][1] + nb[c][1], nb[a][2] + nb[b][2] + nb[c][2], nb[a][3] + nb[b][3] + nb[c][3]]));
        owners.push([a, b, c]);
      }
    }
    var edges = [];
    for (a = 0; a < verts.length; a++) for (b = a + 1; b < verts.length; b++) {
      var shared = owners[a].filter(function (o) { return owners[b].indexOf(o) >= 0; }).length;
      if (shared === 2) edges.push([a, b]);
    }
    return { neighbors: nb, verts: verts, edges: edges };
  }

  /* All corners and edges of the 120 rooms, each listed once: 600 corners, 1200 edges. */
  function honeycomb(G, cell) {
    var vkey = {}, verts = [], ekey = {}, edges = [];
    G.forEach(function (g) {
      var idx = cell.verts.map(function (v) { var p = qmul(g, v), k = key(p); if (vkey[k] === undefined) { vkey[k] = verts.length; verts.push(p); } return vkey[k]; });
      cell.edges.forEach(function (e) { var a = idx[e[0]], b = idx[e[1]], k = a < b ? a + '_' + b : b + '_' + a; if (!ekey[k]) { ekey[k] = 1; edges.push([a, b]); } });
    });
    return { verts: verts, edges: edges };
  }

  /* 4 x 4 rotations (row-major arrays of 16). rot(i, j, a) turns axis i toward axis j by angle a. */
  function ident() { return [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]; }
  function rot(i, j, a) { var m = ident(), c = Math.cos(a), s = Math.sin(a); m[i * 4 + i] = c; m[j * 4 + j] = c; m[i * 4 + j] = -s; m[j * 4 + i] = s; return m; }
  function mmul(a, b) { var o = new Array(16), i, j, k, s; for (i = 0; i < 4; i++) for (j = 0; j < 4; j++) { s = 0; for (k = 0; k < 4; k++) s += a[i * 4 + k] * b[k * 4 + j]; o[i * 4 + j] = s; } return o; }
  function mapply(m, p) { return [m[0] * p[0] + m[1] * p[1] + m[2] * p[2] + m[3] * p[3], m[4] * p[0] + m[5] * p[1] + m[6] * p[2] + m[7] * p[3], m[8] * p[0] + m[9] * p[1] + m[10] * p[2] + m[11] * p[3], m[12] * p[0] + m[13] * p[1] + m[14] * p[2] + m[15] * p[3]]; }
  function mtrans(m) { var o = new Array(16), i, j; for (i = 0; i < 4; i++) for (j = 0; j < 4; j++) o[i * 4 + j] = m[j * 4 + i]; return o; }
  function mfix(m) {   // re-orthonormalize the rows so rounding errors never build up
    var r = [m.slice(0, 4), m.slice(4, 8), m.slice(8, 12), m.slice(12, 16)], i, j, k, d;
    for (i = 0; i < 4; i++) { for (j = 0; j < i; j++) { d = dot(r[i], r[j]); for (k = 0; k < 4; k++) r[i][k] -= d * r[j][k]; } r[i] = norm(r[i]); }
    return r[0].concat(r[1], r[2], r[3]);
  }
  /* A point of the great-circle arc from a to b, at fraction t. */
  function slerp(a, b, t) { var d = Math.max(-1, Math.min(1, dot(a, b))), th = Math.acos(d), s = Math.sin(th); if (s < 1e-9) return a; var u = Math.sin((1 - t) * th) / s, v = Math.sin(t * th) / s; return [u * a[0] + v * b[0], u * a[1] + v * b[1], u * a[2] + v * b[2], u * a[3] + v * b[3]]; }
  /* The Hopf circle over the point (theta, phi) of the ordinary sphere, at angle t along the circle. */
  function hopf(theta, phi, t) { var c = Math.cos(theta / 2), s = Math.sin(theta / 2); return [c * Math.cos(t), c * Math.sin(t), s * Math.cos(t + phi), s * Math.sin(t + phi)]; }
  /* Stereographic projection from the 3-sphere to ordinary space, from the pole w = -1... here from z = 1 of [w,x,y,z]. */
  function stereo(p) { var d = 1 - p[3]; if (d < 1e-6) d = 1e-6; return [p[0] / d, p[1] / d, p[2] / d]; }

  var S3 = { PHI: PHI, qmul: qmul, dot: dot, norm: norm, key: key, group120: group120, homeCell: homeCell, honeycomb: honeycomb, ident: ident, rot: rot, mmul: mmul, mapply: mapply, mtrans: mtrans, mfix: mfix, slerp: slerp, hopf: hopf, stereo: stereo };
  if (typeof module !== 'undefined' && module.exports) module.exports = S3; else root.S3 = S3;
})(typeof window !== 'undefined' ? window : this);
