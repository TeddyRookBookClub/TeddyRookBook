/* /inventors/tesla-experiments/: three small interactive labs (rotating field, resonance, remote control).
   Each draws into the box it is given and returns a stop() function. Colors come from the variables set on .tc in tesla.css. */
(function () {
  const css = (n) => getComputedStyle(document.querySelector('.tc') || document.documentElement).getPropertyValue(n).trim();
  const still = () => window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  function fit(cv, w, h) { const d = Math.min(window.devicePixelRatio || 1, 2); cv.width = w * d; cv.height = h * d; const g = cv.getContext('2d'); g.setTransform(d, 0, 0, d, 0, 0); return g; }

  /* ---------- 1. Rotating field ---------- */
  function field(root, opt) {
    opt = opt || {};
    root.innerHTML = `<canvas aria-label="Animation of two coil pairs making a rotating magnetic field" role="img"></canvas>
      <div class="ctl"><label for="f-ph">Phase difference between the two currents: <b id="f-phv"></b><input id="f-ph" type="range" min="0" max="180" step="5" value="90"></label>
      <label for="f-sp">Speed of the animation<input id="f-sp" type="range" min="0.1" max="1.5" step="0.1" value="0.5"></label>
      <div class="row"><button class="btn ghost" id="f-pl" type="button"></button></div></div>
      <div class="read-out" id="f-out" aria-live="polite"></div>`;
    const cv = root.querySelector('canvas'), W = 560, H = opt.small ? 330 : 380, g = fit(cv, W, H);
    const ph = root.querySelector('#f-ph'), sp = root.querySelector('#f-sp'), pl = root.querySelector('#f-pl'), out = root.querySelector('#f-out'), phv = root.querySelector('#f-phv');
    let th = 0.6, rot = 0, run = !still(), raf = 0, last = 0;
    const cx = 190, cy = H / 2, R = 120;
    function draw() {
      const ink = css('--ink'), cu = css('--copper'), spk = css('--spark'), mu = css('--muted'), pan = css('--panel'), warm = css('--warm');
      const phi = ph.value * Math.PI / 180, a = Math.cos(th), b = Math.cos(th - phi);
      g.clearRect(0, 0, W, H);
      g.lineWidth = 3; g.strokeStyle = ink; g.beginPath(); g.arc(cx, cy, R + 26, 0, 7); g.stroke(); g.beginPath(); g.arc(cx, cy, R, 0, 7); g.stroke();
      const coil = (x, y, w, h, v, lab) => { g.globalAlpha = 0.25 + 0.75 * Math.abs(v); g.fillStyle = v >= 0 ? cu : spk; g.fillRect(x, y, w, h); g.globalAlpha = 1; g.strokeStyle = ink; g.lineWidth = 2; g.strokeRect(x, y, w, h); g.fillStyle = ink; g.font = '600 12px ' + css('--mono'); g.fillText(lab, x + w / 2 - 4, y + h / 2 + 4); };
      coil(cx - R - 22, cy - 22, 22, 44, a, 'A'); coil(cx + R, cy - 22, 22, 44, -a, 'A'); coil(cx - 22, cy - R - 22, 44, 22, b, 'B'); coil(cx - 22, cy + R, 44, 22, -b, 'B');
      g.setLineDash([4, 6]); g.strokeStyle = mu; g.lineWidth = 1.5; g.beginPath();
      for (let i = 0; i <= 80; i++) { const q = i / 80 * 2 * Math.PI, x = cx + 92 * Math.cos(q), y = cy - 92 * Math.cos(q - phi); i ? g.lineTo(x, y) : g.moveTo(x, y); } g.stroke(); g.setLineDash([]);
      g.save(); g.translate(cx, cy); g.rotate(-rot); g.fillStyle = cu; g.strokeStyle = ink; g.lineWidth = 2; g.beginPath(); g.ellipse(0, 0, 34, 24, 0, 0, 7); g.fill(); g.stroke(); g.beginPath(); g.moveTo(0, 0); g.lineTo(30, 0); g.stroke(); g.restore();
      const bx = cx + 92 * a, by = cy - 92 * b; g.strokeStyle = warm; g.fillStyle = warm; g.lineWidth = 4; g.beginPath(); g.moveTo(cx, cy); g.lineTo(bx, by); g.stroke(); g.beginPath(); g.arc(bx, by, 7, 0, 7); g.fill();
      /* current traces */
      const px = 360, pw = 180, row = (y0, off, col, lab) => { g.strokeStyle = mu; g.lineWidth = 1; g.beginPath(); g.moveTo(px, y0); g.lineTo(px + pw, y0); g.stroke(); g.strokeStyle = col; g.lineWidth = 2.5; g.beginPath(); for (let i = 0; i <= 90; i++) { const q = i / 90 * 4 * Math.PI, y = y0 - 32 * Math.cos(q - off); i ? g.lineTo(px + i * 2, y) : g.moveTo(px + i * 2, y); } g.stroke(); const m = (th % (4 * Math.PI)) / (4 * Math.PI) * pw; g.fillStyle = col; g.beginPath(); g.arc(px + m, y0 - 32 * Math.cos(th - off), 6, 0, 7); g.fill(); g.fillStyle = ink; g.font = '600 12px ' + css('--mono'); g.fillText(lab, px, y0 - 44); };
      row(cy - 70, 0, cu, 'current in coils A'); row(cy + 90, phi, spk, 'current in coils B');
      const d = +ph.value; phv.textContent = d + ' degrees';
      const shape = d === 0 || d === 180 ? 'a straight line: the field only pulses, it does not turn' : d === 90 ? 'a perfect circle: steady strength, steady rotation' : 'an ellipse: it turns, but unevenly';
      out.textContent = 'The tip of the field arrow traces ' + shape + '. Rotor: ' + (d === 0 || d === 180 ? 'does not start.' : 'follows the field, a little slower.');
      pl.textContent = run ? 'Pause' : 'Play';
    }
    function tick(ts) { const dt = Math.min(0.05, (ts - last) / 1000 || 0); last = ts; const w = sp.value * 2 * Math.PI; th += w * dt; rot += 0.85 * w * Math.sin(ph.value * Math.PI / 180) * dt; draw(); if (run) raf = requestAnimationFrame(tick); }
    pl.onclick = () => { run = !run; last = performance.now(); if (run) raf = requestAnimationFrame(tick); draw(); };
    ph.oninput = sp.oninput = draw;
    draw(); if (run) raf = requestAnimationFrame(tick);
    return () => { run = false; cancelAnimationFrame(raf); };
  }

  /* ---------- 2. Resonance ---------- */
  function resonance(root) {
    root.innerHTML = `<canvas aria-label="Response curve of a tuned circuit" role="img"></canvas>
      <div class="ctl"><label for="r-f">Driving frequency: <b id="r-fv"></b><input id="r-f" type="range" min="0.5" max="1.5" step="0.005" value="0.8"></label>
      <label for="r-q">Losses in the coil (left: lossy, right: clean): <b id="r-qv"></b><input id="r-q" type="range" min="3" max="12" step="1" value="6"></label>
      <div class="row"><input id="r-c" type="checkbox"><label for="r-c" style="flex:none">Cool the coil in liquid air (resistance to one eighth)</label></div>
      <div class="row"><button class="btn" id="r-t" type="button">Tune to resonance</button></div></div>
      <div class="read-out" id="r-out" aria-live="polite"></div>`;
    const cv = root.querySelector('canvas'), W = 560, H = 360, g = fit(cv, W, H);
    const f = root.querySelector('#r-f'), q = root.querySelector('#r-q'), cool = root.querySelector('#r-c'), out = root.querySelector('#r-out');
    const amp = (r, Q) => 1 / Math.sqrt((1 - r * r) * (1 - r * r) + (r / Q) * (r / Q));
    function draw() {
      const ink = css('--ink'), cu = css('--copper'), spk = css('--spark'), mu = css('--muted'), line = css('--line'), warm = css('--warm');
      const Q = q.value * (cool.checked ? 8 : 1), r0 = +f.value, A = amp(r0, Q), top = 100;
      g.clearRect(0, 0, W, H);
      const x0 = 150, x1 = 540, y0 = 320, y1 = 24, X = (r) => x0 + (r - 0.5) * (x1 - x0), Y = (a) => y0 - Math.min(a, top) / top * (y0 - y1);
      g.strokeStyle = line; g.lineWidth = 1; g.font = '11px ' + css('--mono'); g.fillStyle = mu;
      [0, 25, 50, 75, 100].forEach(v => { g.beginPath(); g.moveTo(x0, Y(v)); g.lineTo(x1, Y(v)); g.stroke(); g.fillText(v + 'x', x0 - 34, Y(v) + 4); });
      [0.5, 0.75, 1, 1.25, 1.5].forEach(v => { g.fillText(v === 1 ? 'natural' : v.toFixed(2), X(v) - 14, y0 + 16); });
      g.fillText('driving frequency / natural frequency', x0 + 90, y0 + 34);
      g.strokeStyle = spk; g.lineWidth = 3; g.beginPath(); for (let i = 0; i <= 390; i++) { const r = 0.5 + i / 390, y = Y(amp(r, Q)); i ? g.lineTo(X(r), y) : g.moveTo(X(r), y); } g.stroke();
      g.strokeStyle = warm; g.setLineDash([4, 4]); g.beginPath(); g.moveTo(X(r0), y0); g.lineTo(X(r0), Y(A)); g.stroke(); g.setLineDash([]); g.fillStyle = warm; g.beginPath(); g.arc(X(r0), Y(A), 7, 0, 7); g.fill();
      /* little coil with spark */
      g.strokeStyle = ink; g.lineWidth = 2; g.strokeRect(52, 150, 24, 150); g.strokeStyle = cu; for (let i = 0; i < 14; i++) { g.beginPath(); g.moveTo(52, 158 + i * 10); g.quadraticCurveTo(64, 166 + i * 10, 76, 158 + i * 10); g.stroke(); }
      g.strokeStyle = ink; g.beginPath(); g.ellipse(64, 142, 30, 9, 0, 0, 7); g.stroke();
      const L = Math.min(A, top) / top * 120; g.strokeStyle = spk; g.lineWidth = 3; g.beginPath(); g.moveTo(64, 132); let x = 64, y = 132; for (let i = 1; i <= 6; i++) { x = 64 + (i % 2 ? 9 : -9) * (L / 120 + 0.2); y = 132 - L * i / 6; g.lineTo(x, y); } g.stroke();
      g.fillStyle = mu; g.fillText('spark length', 28, 318);
      root.querySelector('#r-fv').textContent = (r0 * 100).toFixed(0) + '% of natural';
      root.querySelector('#r-qv').textContent = 'Q = ' + Q;
      out.textContent = 'Each push is answered by a swing ' + A.toFixed(A < 10 ? 1 : 0) + ' times as large. ' + (Math.abs(r0 - 1) < 0.01 ? 'In tune: the response is limited only by losses.' : 'Out of tune: most pushes arrive at the wrong moment.');
    }
    f.oninput = q.oninput = cool.onchange = draw; root.querySelector('#r-t').onclick = () => { f.value = 1; draw(); };
    draw(); return () => {};
  }

  /* ---------- 3. Remote control ---------- */
  function remote(root) {
    const ST = ['Stop', 'Ahead', 'Ahead, rudder left', 'Ahead', 'Ahead, rudder right'];
    root.innerHTML = `<svg class="pool" viewBox="0 0 560 320" role="img" aria-label="A model boat in a pool, steered by radio pulses">
        <rect x="6" y="6" width="548" height="308" rx="14" fill="var(--water-soft)" stroke="var(--ink)" stroke-width="3"/>
        <g id="b-buoy"><circle r="12" fill="var(--sun)" stroke="var(--ink)" stroke-width="2"/><text y="4" text-anchor="middle" style="font:700 11px var(--mono);fill:var(--ink)">X</text></g>
        <g id="b-boat"><path d="M-30 -12 h44 l16 12 l-16 12 h-44 z" fill="var(--copper)" stroke="var(--ink)" stroke-width="2"/><rect x="-14" y="-6" width="16" height="12" fill="var(--panel)" stroke="var(--ink)" stroke-width="2"/><circle id="b-l1" cx="-22" cy="0" r="4" fill="var(--panel)" stroke="var(--ink)"/><circle id="b-l2" cx="14" cy="0" r="4" fill="var(--panel)" stroke="var(--ink)"/></g>
      </svg>
      <div class="ctl"><div class="row"><button class="btn" id="b-p" type="button">Send one pulse</button><button class="btn ghost" id="b-r" type="button">Rival sends a pulse</button><button class="btn ghost" id="b-n" type="button">New game</button></div>
      <div class="row"><input id="b-s" type="checkbox"><label for="b-s" style="flex:none">Two-key lock on the receiver</label></div>
      <div class="row"><input id="b-a" type="checkbox" checked><label for="b-a" style="flex:none">My signal A</label><input id="b-b" type="checkbox" checked><label for="b-b" style="flex:none">My signal B</label></div></div>
      <div class="read-out" id="b-out" aria-live="polite"></div>`;
    const boat = root.querySelector('#b-boat'), buoy = root.querySelector('#b-buoy'), out = root.querySelector('#b-out'), sec = root.querySelector('#b-s'), ka = root.querySelector('#b-a'), kb = root.querySelector('#b-b');
    let s, raf = 0, last = 0, alive = true;
    function reset() { s = { x: 80, y: 250, h: -0.3, st: 0, n: 0, won: false, msg: '' }; s.bx = 300 + Math.random() * 200; s.by = 50 + Math.random() * 120; buoy.setAttribute('transform', `translate(${s.bx} ${s.by})`); show(); }
    function show() { boat.setAttribute('transform', `translate(${s.x.toFixed(1)} ${s.y.toFixed(1)}) rotate(${(s.h * 180 / Math.PI).toFixed(1)})`);
      const lit = s.st > 0 ? 'var(--sun)' : 'var(--panel)'; root.querySelector('#b-l1').setAttribute('fill', lit); root.querySelector('#b-l2').setAttribute('fill', lit);
      out.textContent = 'Switch position ' + (s.st + 1) + ' of 5: ' + ST[s.st] + '. Pulses sent: ' + s.n + '. ' + (s.won ? 'You reached the buoy.' : s.msg || 'Each pulse steps the switch one place. Reach the buoy marked X.'); }
    function pulse(mine) { const a = mine ? ka.checked : true, b = mine ? kb.checked : false;
      if (sec.checked && !(a && b)) { s.msg = mine ? 'Ignored: the lock needs signals A and B together.' : 'The rival sent only signal A. The lock ignored it.'; show(); return; }
      if (!sec.checked && mine && !a && !b) { s.msg = 'Nothing sent: switch on at least one signal.'; show(); return; }
      s.st = (s.st + 1) % 5; if (mine) s.n++; s.msg = mine ? '' : 'The rival stepped your boat. Turn on the two-key lock to stop that.'; show(); }
    function tick(ts) { if (!alive) return; const dt = Math.min(0.05, (ts - last) / 1000 || 0); last = ts;
      if (s.st > 0 && !s.won) { if (s.st === 2) s.h -= 1.2 * dt; if (s.st === 4) s.h += 1.2 * dt; s.x += 60 * Math.cos(s.h) * dt; s.y += 60 * Math.sin(s.h) * dt;
        if (s.x < 40 || s.x > 520 || s.y < 30 || s.y > 290) { s.x = Math.max(40, Math.min(520, s.x)); s.y = Math.max(30, Math.min(290, s.y)); s.st = 0; s.msg = 'Bumped the wall. The boat has stopped.'; }
        if (Math.hypot(s.x - s.bx, s.y - s.by) < 26) { s.won = true; s.st = 0; } show(); }
      raf = requestAnimationFrame(tick); }
    root.querySelector('#b-p').onclick = () => pulse(true); root.querySelector('#b-r').onclick = () => pulse(false); root.querySelector('#b-n').onclick = reset;
    reset(); raf = requestAnimationFrame(tick);
    return () => { alive = false; cancelAnimationFrame(raf); };
  }
  window.TClab = { field, resonance, remote };
})();
