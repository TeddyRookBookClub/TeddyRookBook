/* Inside a Finite Universe (/science-lab/finite-universe/): the view from inside the Poincaré dodecahedral space.
   The space is the 3-sphere with its 120 dodecahedral rooms glued into one. An observer sees an object once for
   each of the 120 rooms, along the straight (geodesic) paths of the 3-sphere. Mathematics in s3.js. */
(function () {
  'use strict';
  var L = window.TRBLab, S = window.S3, root = document.getElementById('finite-lab'); if (!root || !L || !S) return;
  var $ = function (id) { return document.getElementById(id); };
  var view = $('fu-view'), cv = L.canvas($('fu-cv')), c = cv.c;
  var G = S.group120(), cell = S.homeCell(G), comb = S.honeycomb(G, cell), K = 5;
  // every edge of the honeycomb as K + 1 points along its arc
  var edgePts = comb.edges.map(function (e) { var a = [], i; for (i = 0; i <= K; i++) a.push(S.slerp(comb.verts[e[0]], comb.verts[e[1]], i / K)); return a; });
  var ROOM = Math.PI / 10;   // from a room's center to the middle of a wall: 18 degrees
  // what is in the room: a sun at the center, a blue planet and a small red moon, placed off-center so the twist shows
  function at(x, y, z) { var r = Math.hypot(x, y, z), k = Math.sin(r) / r; return [Math.cos(r), x * k, y * k, z * k]; }
  var THINGS = [{ name: 'Sun', p: [1, 0, 0, 0], r: 0.045, col: '#ffd479', glow: '#ffb347' }, { name: 'Planet', p: at(0.16, 0.05, 0.02), r: 0.022, col: '#74c0fc', glow: '#4dabf7' }, { name: 'Moon', p: at(0.19, 0.10, 0.03), r: 0.011, col: '#ff8787', glow: '#fa5252' }];
  var st = { M: S.rot(0, 3, -0.2), mode: 'inside', glued: true, walls: true, you: true, horizon: Math.PI, fly: !L.reduced, crossed: 0, last: -1, yaw: 0.5, pitch: 0.3, t: 0, keys: {} };
  var fwd = 0, drag = null;

  function setSeg(id, attr, val) { Array.prototype.forEach.call($(id).querySelectorAll('button'), function (b) { b.setAttribute('aria-pressed', b.getAttribute(attr) === String(val)); }); }
  function nearestRoom() { var Mi = S.mtrans(st.M), o = [Mi[0], Mi[4], Mi[8], Mi[12]], best = -2, bi = 0, i, d; for (i = 0; i < G.length; i++) { d = S.dot(o, G[i]); if (d > best) { best = d; bi = i; } } return { i: bi, o: o }; }

  // ----- the view from inside: a point at p (in the observer's frame) is seen in the direction of its x, y, z part,
  // at a distance equal to its angle from the observer
  function drawInside() {
    var w = cv.w, h = cv.h, cx = w / 2, cy = h / 2, f = Math.min(w, h) * 0.62, M = st.M, i, j, p, bands = [], nb = 7;
    var sky = c.createRadialGradient(cx, cy, 10, cx, cy, Math.max(w, h) * 0.7); sky.addColorStop(0, '#0b1b2b'); sky.addColorStop(1, '#03080d'); c.fillStyle = sky; c.fillRect(0, 0, w, h);
    for (i = 0; i < nb; i++) bands.push([]);
    if (st.walls && st.glued) {
      for (i = 0; i < edgePts.length; i++) {
        var pts = edgePts[i], prev = null;
        for (j = 0; j <= K; j++) {
          p = S.mapply(M, pts[j]); var rv = Math.hypot(p[1], p[2], p[3]), d = Math.atan2(rv, p[0]), cur = null;
          if (d <= st.horizon && d < 3.05 && p[3] > rv * 0.12) cur = [cx + f * p[1] / p[3], cy - f * p[2] / p[3], d];
          if (prev && cur && Math.abs(prev[0] - cur[0]) < w && Math.abs(prev[1] - cur[1]) < h) bands[Math.min(nb - 1, Math.floor((prev[2] + cur[2]) / 2 / Math.PI * nb))].push(prev[0], prev[1], cur[0], cur[1]);
          prev = cur;
        }
      }
      for (i = nb - 1; i >= 0; i--) {
        var a = bands[i]; if (!a.length) continue; var near = 1 - i / nb;
        c.strokeStyle = 'rgba(' + Math.round(120 + 110 * near) + ',' + Math.round(170 + 60 * near) + ',' + Math.round(200 + 40 * near) + ',' + (0.12 + 0.6 * near * near).toFixed(2) + ')';
        c.lineWidth = 0.6 + 1.8 * near * near; c.beginPath(); for (j = 0; j < a.length; j += 4) { c.moveTo(a[j], a[j + 1]); c.lineTo(a[j + 2], a[j + 3]); } c.stroke();
      }
    }
    // every copy of every object, far ones first
    var list = [], Mi = S.mtrans(M), obs = [Mi[0], Mi[4], Mi[8], Mi[12]], group = st.glued ? G : [G[0]], seen = 0;
    function push(p, th, kind) {
      var q = S.mapply(M, p), rv = Math.hypot(q[1], q[2], q[3]), d = Math.atan2(rv, q[0]); if (d > st.horizon || d < 1e-3) return;
      if (kind === 0) seen++;
      if (q[3] <= rv * 0.12) return;
      var ang = Math.asin(Math.min(1, Math.sin(th.r) / Math.max(0.02, Math.sin(d)))), rad = Math.min(f * Math.tan(Math.min(ang, 0.5)), Math.min(w, h) * 0.22);
      list.push({ x: cx + f * q[1] / q[3], y: cy - f * q[2] / q[3], d: d, r: Math.max(1.2, rad), th: th });
    }
    group.forEach(function (g) { THINGS.forEach(function (th, k) { push(S.qmul(g, th.p), th, k); }); });
    if (st.you && st.glued) G.forEach(function (g) { push(S.qmul(g, obs), { r: 0.012, col: '#ffffff', glow: '#63e6be', you: 1 }, 9); });
    list.sort(function (a, b) { return b.d - a.d; });
    list.forEach(function (o) {
      if (o.x < -o.r || o.y < -o.r || o.x > w + o.r || o.y > h + o.r) return;
      var fade = Math.max(0.25, 1 - o.d / Math.PI * 0.75), g = c.createRadialGradient(o.x - o.r * 0.3, o.y - o.r * 0.3, o.r * 0.1, o.x, o.y, o.r);
      c.globalAlpha = fade; g.addColorStop(0, '#ffffff'); g.addColorStop(0.35, o.th.col); g.addColorStop(1, o.th.glow);
      if (o.th.name === 'Sun') { c.fillStyle = 'rgba(255,200,110,.14)'; c.beginPath(); c.arc(o.x, o.y, o.r * 2.1, 0, 6.2832); c.fill(); }
      c.fillStyle = g; c.beginPath(); c.arc(o.x, o.y, o.r, 0, 6.2832); c.fill();
      if (o.th.you) { c.strokeStyle = '#63e6be'; c.lineWidth = 1.5; c.beginPath(); c.arc(o.x, o.y, o.r + 2.5, 0, 6.2832); c.stroke(); if (o.r > 4) { c.fillStyle = '#dbe7ef'; c.font = '600 11px system-ui, sans-serif'; c.textAlign = 'center'; c.fillText('you', o.x, o.y - o.r - 7); } }
      c.globalAlpha = 1;
    });
    c.strokeStyle = 'rgba(255,255,255,.5)'; c.lineWidth = 1; c.beginPath(); c.moveTo(cx - 7, cy); c.lineTo(cx + 7, cy); c.moveTo(cx, cy - 7); c.lineTo(cx, cy + 7); c.stroke();
    return seen;
  }

  // ----- the map: all 120 rooms at once, flattened from the 3-sphere into ordinary space (stereographic projection)
  function drawMap() {
    var w = cv.w, h = cv.h, cx = w / 2, cy = h / 2, sc = Math.min(w, h) * 0.42, i, j;
    c.fillStyle = '#03080d'; c.fillRect(0, 0, w, h);
    var cyw = Math.cos(st.yaw), syw = Math.sin(st.yaw), cp = Math.cos(st.pitch), sp = Math.sin(st.pitch);
    // put the observer at the middle of the map: nearby rooms are drawn small and true, far ones large and stretched
    function proj(p) { var m = S.mapply(st.M, p), q = S.stereo([m[1], m[2], m[3], -m[0]]), x = q[0] * cyw + q[2] * syw, z = -q[0] * syw + q[2] * cyw, y = q[1] * cp - z * sp, z2 = q[1] * sp + z * cp, k = 5 / (5 + z2); return z2 < -4.5 || Math.hypot(q[0], q[1], q[2]) > 3.2 ? null : [cx + sc * x * k, cy - sc * y * k, z2]; }
    var room = nearestRoom(), far = [], near = [];
    for (i = 0; i < edgePts.length; i++) {
      var pts = edgePts[i], prev = null;
      for (j = 0; j <= K; j++) { var cur = proj(pts[j]); if (prev && cur) (prev[2] + cur[2] > 0 ? far : near).push(prev[0], prev[1], cur[0], cur[1]); prev = cur; }
    }
    [[far, 'rgba(116,192,252,.22)', 0.7], [near, 'rgba(190,225,250,.6)', 1.1]].forEach(function (b) { c.strokeStyle = b[1]; c.lineWidth = b[2]; c.beginPath(); for (j = 0; j < b[0].length; j += 4) { c.moveTo(b[0][j], b[0][j + 1]); c.lineTo(b[0][j + 2], b[0][j + 3]); } c.stroke(); });
    // the room you are in, in gold; the copies of the sun as dots
    c.strokeStyle = '#ffd479'; c.lineWidth = 2.4; c.beginPath();
    cell.edges.forEach(function (e) { var prev = null, k2; for (k2 = 0; k2 <= K; k2++) { var cur = proj(S.qmul(G[room.i], S.slerp(cell.verts[e[0]], cell.verts[e[1]], k2 / K))); if (prev && cur) { c.moveTo(prev[0], prev[1]); c.lineTo(cur[0], cur[1]); } prev = cur; } });
    c.stroke();
    G.forEach(function (g) { var q = proj(g); if (!q) return; c.fillStyle = 'rgba(255,212,121,.85)'; c.beginPath(); c.arc(q[0], q[1], 2.2, 0, 6.2832); c.fill(); });
    var me = proj(room.o); if (me) { c.fillStyle = '#63e6be'; c.beginPath(); c.arc(me[0], me[1], 5, 0, 6.2832); c.fill(); c.fillStyle = '#dbe7ef'; c.font = '600 12px system-ui, sans-serif'; c.textAlign = 'center'; c.fillText('you', me[0], me[1] - 10); }
    return 120;
  }

  function hud(seen) {
    var deg = st.horizon * 180 / Math.PI;
    $('fu-hud').innerHTML = st.mode === 'map' ? 'The rooms around you, flattened into a picture · gold room: where you are · dots: copies of the sun'
      : (st.glued ? 'Suns in sight: <b>' + seen + '</b> of 120' : 'Plain 3-sphere: <b>1</b> sun, 1 planet, 1 moon') + ' · light has gone <b>' + (st.horizon / ROOM / 2).toFixed(1) + '</b> room widths';
    $('fu-seen').textContent = st.glued ? seen + ' of 120' : '1';
    $('fu-cross').textContent = String(st.crossed);
    $('fu-hz-o').textContent = (st.horizon / ROOM / 2).toFixed(1) + ' room widths (' + Math.round(deg) + '°)';
  }
  function step(dt) {
    st.t += dt; if (st.mode === 'map' && !drag && !L.reduced) st.yaw += dt * 0.12;
    var move = (st.fly ? 0.1 : 0) + fwd * 0.5 + ((st.keys.w || st.keys.arrowup ? 1 : 0) - (st.keys.s || st.keys.arrowdown ? 1 : 0)) * 0.5;
    var turn = ((st.keys.d || st.keys.arrowright ? 1 : 0) - (st.keys.a || st.keys.arrowleft ? 1 : 0)) * 0.9;
    if (st.mode === 'inside') {
      if (move) st.M = S.mmul(S.rot(0, 3, -move * dt), st.M);       // forward: slide along the line of sight
      if (turn) st.M = S.mmul(S.rot(1, 3, -turn * dt), st.M);
      st.M = S.mfix(st.M);
      var r = nearestRoom(); if (st.last >= 0 && r.i !== st.last && st.glued) { st.crossed++; L.toast(view, 'You went out through a wall and came in through the opposite one, turned by 36°.'); }
      st.last = r.i;
    }
    hud(st.mode === 'map' ? drawMap() : drawInside());
  }

  // ----- controls
  var el = $('fu-cv');
  el.addEventListener('pointerdown', function (e) { drag = { x: e.clientX, y: e.clientY }; try { el.setPointerCapture(e.pointerId); } catch (err) { } });
  el.addEventListener('pointermove', function (e) {
    if (!drag) return; var dx = e.clientX - drag.x, dy = e.clientY - drag.y; drag = { x: e.clientX, y: e.clientY };
    if (st.mode === 'map') { st.yaw += dx * 0.008; st.pitch = Math.max(-1.4, Math.min(1.4, st.pitch + dy * 0.008)); }
    else st.M = S.mmul(S.mmul(S.rot(1, 3, dx * 0.004), S.rot(2, 3, -dy * 0.004)), st.M);   // turn your head
  });
  ['pointerup', 'pointercancel'].forEach(function (n) { el.addEventListener(n, function () { drag = null; }); });
  el.addEventListener('keydown', function (e) { var k = e.key.toLowerCase(); if (['w', 'a', 's', 'd', 'arrowup', 'arrowdown', 'arrowleft', 'arrowright'].indexOf(k) >= 0) { st.keys[k] = 1; e.preventDefault(); } if (k === ' ') { toggleFly(); e.preventDefault(); } });
  el.addEventListener('keyup', function (e) { st.keys[e.key.toLowerCase()] = 0; });
  el.addEventListener('blur', function () { st.keys = {}; });
  function hold(id, v) { var b = $(id); b.addEventListener('pointerdown', function (e) { fwd = v; e.preventDefault(); }); ['pointerup', 'pointerleave', 'pointercancel'].forEach(function (n) { b.addEventListener(n, function () { fwd = 0; }); }); b.addEventListener('keydown', function (e) { if (e.key === 'Enter' || e.key === ' ') fwd = v; }); b.addEventListener('keyup', function () { fwd = 0; }); }
  hold('fu-fwd', 1); hold('fu-back', -1);
  function toggleFly() { st.fly = !st.fly; $('fu-fly').textContent = st.fly ? '❚❚' : '▶'; $('fu-fly').setAttribute('aria-label', st.fly ? 'Stop drifting forward' : 'Drift forward'); }
  $('fu-fly').addEventListener('click', toggleFly); $('fu-fly').textContent = st.fly ? '❚❚' : '▶';
  $('fu-home').addEventListener('click', function () { st.M = S.rot(0, 3, -0.2); st.crossed = 0; st.last = -1; });
  $('fu-mode').addEventListener('click', function (e) { var b = e.target.closest('button'); if (!b) return; st.mode = b.dataset.mode; setSeg('fu-mode', 'data-mode', st.mode); $('fu-note').textContent = NOTES[st.mode]; });
  $('fu-space').addEventListener('click', function (e) { var b = e.target.closest('button'); if (!b) return; st.glued = b.dataset.glued === '1'; setSeg('fu-space', 'data-glued', b.dataset.glued); });
  $('fu-walls').addEventListener('change', function () { st.walls = this.checked; });
  $('fu-you').addEventListener('change', function () { st.you = this.checked; });
  $('fu-hz').addEventListener('input', function () { st.horizon = +this.value / 100 * Math.PI; });
  $('fu-presets').addEventListener('click', function (e) { var b = e.target.closest('button'); if (!b) return; $('fu-hz').value = b.dataset.hz; st.horizon = +b.dataset.hz / 100 * Math.PI; });
  var NOTES = { inside: 'Drag to look around. Hold the arrows, or use W A S D, to fly. Every bright ball is the same sun, seen through a different wall.', map: 'The rooms drawn from outside, the way a globe is flattened onto a map, with you in the middle. Rooms look bigger the farther they are only because of the flattening: all 120 are identical. The farthest ones run off the picture. Drag to turn it.' };
  $('fu-note').textContent = NOTES.inside;
  window.FiniteUniverse = { state: st, counts: { group: G.length, verts: comb.verts.length, edges: comb.edges.length } };
  L.loop(step, view);
})();
