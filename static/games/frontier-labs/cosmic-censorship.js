(function () {
  'use strict';
  const cv = document.getElementById('cc-cv');
  if (!cv) return;
  const ctx = cv.getContext('2d');
  const hud = document.getElementById('cc-hud');
  const toast = document.getElementById('cc-toast');

  const $ = (id) => document.getElementById(id);
  const elPlay = $('cc-play'), elClear = $('cc-clear');
  const elR = $('cc-r'), elT = $('cc-t'), elEmit = $('cc-emit'), elSample = $('cc-sample');
  const elCones = $('cc-cones'), elCurv = $('cc-curv');

  let mode = 'bh'; // 'bh' | 'collapse' | 'naked'
  let running = true;
  let W = 600, H = 420, dpr = 1;

  const R_MAX = 3.4, T_MAX = 6.2;
  const padL = 54, padR = 26, padT = 30, padB = 42;

  let pulses = [];
  const done = { escape: false, horizon: false, trapped: false, naked: false };

  function markMission(key, msg) {
    if (done[key]) return;
    done[key] = true;
    const li = document.querySelector('#cc-missions li[data-m="' + key + '"]');
    if (li) li.classList.add('done');
    if (toast) {
      toast.textContent = 'Mission complete: ' + msg;
      toast.classList.add('on');
      clearTimeout(markMission._t);
      markMission._t = setTimeout(() => toast.classList.remove('on'), 2800);
    }
  }

  // Collapsing shell radius R_shell(t) for Mode 2
  function shellRadius(t) {
    const tCollapse = 3.4;
    if (t >= tCollapse) return 0;
    return 2.6 * Math.pow(1 - t / tCollapse, 0.78);
  }

  // Outgoing & incoming null geodesic slopes dr/dt*
  function nullSlopes(r, t) {
    const rc = Math.max(0.04, r);
    if (mode === 'bh') {
      return { out: (1 - 1 / rc) / (1 + 1 / rc), inc: -1.0 };
    }
    if (mode === 'collapse') {
      const rs = shellRadius(t);
      if (rc < rs) return { out: 1.0, inc: -1.0 }; // Flat Minkowski inside hollow shell
      return { out: (1 - 1 / rc) / (1 + 1 / rc), inc: -1.0 };
    }
    // Mode 3: Naked high-curvature focus at (r=0, t=2.8), then black hole horizon forms above t=2.8
    const tFocus = 2.8;
    if (t < tFocus) {
      // Focused vacuum wave narrows cone toward focus without trapping outgoing rays
      const dist = Math.hypot(rc, (t - tFocus) * 0.9);
      const dip = 0.72 * Math.exp(-dist * dist * 1.4);
      return { out: Math.max(0.24, 1.0 - dip), inc: -1.0 };
    }
    // After tFocus, an apparent horizon grows smoothly from r=0 toward r=1.0
    const rH = Math.min(1.0, (t - tFocus) * 0.55);
    if (rH < 0.02) return { out: 0.5, inc: -1.0 };
    return { out: (1 - rH / rc) / (1 + rH / rc), inc: -1.0 };
  }

  function curvatureAt(r, t) {
    const rc = Math.max(0.08, r);
    if (mode === 'bh') return 1.0 / Math.pow(rc, 3);
    if (mode === 'collapse') {
      return rc < shellRadius(t) ? 0.0 : 1.0 / Math.pow(rc, 3);
    }
    // Mode 3: huge curvature spike centered at (r=0, t=2.8)
    const d2 = rc * rc + (t - 2.8) * (t - 2.8) * 0.6;
    const spike = 12.0 / Math.pow(Math.max(0.06, d2), 1.5);
    const tail = t > 2.8 ? 0.8 / Math.pow(rc, 3) : 0;
    return spike + tail;
  }

  function toScreen(r, t) {
    const pw = W - padL - padR, ph = H - padT - padB;
    return {
      x: padL + (r / R_MAX) * pw,
      y: padT + ph - (t / T_MAX) * ph
    };
  }
  function fromScreen(x, y) {
    const pw = W - padL - padR, ph = H - padT - padB;
    return {
      r: Math.max(0.06, Math.min(R_MAX - 0.05, ((x - padL) / pw) * R_MAX)),
      t: Math.max(0.1, Math.min(T_MAX - 0.3, ((padT + ph - y) / ph) * T_MAX))
    };
  }

  function traceRay(r0, t0, which) {
    const pts = [{ r: r0, t: t0 }];
    let r = r0, t = t0;
    const dt = 0.03;
    let fate = 'in-flight';
    for (let i = 0; i < 240; i++) {
      const s1 = nullSlopes(r, t)[which];
      const rMid = Math.max(0.01, r + 0.5 * dt * s1);
      const s2 = nullSlopes(rMid, t + 0.5 * dt)[which];
      r += dt * s2;
      t += dt;
      if (r <= 0.03) {
        pts.push({ r: 0.0, t });
        fate = 'trapped';
        break;
      }
      pts.push({ r, t });
      if (r >= R_MAX) { fate = 'escapes'; break; }
      if (t >= T_MAX) {
        fate = (Math.abs(r - 1.0) < 0.08 && mode === 'bh') ? 'hovering' : (r > 1.3 ? 'escapes' : 'trapped');
        break;
      }
    }
    return { pts, fate };
  }

  function emitPulse(r0, t0) {
    const out = traceRay(r0, t0, 'out');
    const inc = traceRay(r0, t0, 'inc');
    const K = curvatureAt(r0, t0);
    const slope = nullSlopes(r0, t0).out;
    pulses.push({ r0, t0, out, inc, K, slope, age: 0 });
    if (pulses.length > 14) pulses.shift();

    // Update panel readouts
    $('cc-o-r').textContent = r0.toFixed(2) + ' rₛ';
    $('cc-o-k').textContent = K > 999 ? K.toExponential(1) : K.toFixed(2);
    $('cc-o-slope').textContent = (slope >= 0 ? '+' : '') + slope.toFixed(2);
    $('cc-o-fate').textContent =
      out.fate === 'escapes' ? 'Escapes to sky' :
      out.fate === 'hovering' ? 'Hovers on horizon' : 'Trapped at r = 0';
    $('cc-o-cens').textContent =
      mode === 'naked' && K >= 20 && out.fate === 'escapes' ? 'Unclothed (visible!)' :
      mode === 'naked' ? 'Focus exposed' : 'Clothed by horizon';

    // Mission checks
    if (mode === 'bh' && r0 > 1.05 && out.fate === 'escapes') markMission('escape', 'Escape to the sky');
    if (mode === 'bh' && Math.abs(r0 - 1.0) <= 0.04) markMission('horizon', 'Frozen on the horizon');
    if (mode === 'bh' && r0 < 0.95 && out.fate === 'trapped') markMission('trapped', 'No way out');
    if (mode === 'naked' && K >= 20 && out.fate === 'escapes') markMission('naked', 'Unclothed core');
  }

  function resize() {
    const rect = cv.parentElement.getBoundingClientRect();
    dpr = Math.min(window.devicePixelRatio || 1, 2);
    W = Math.max(300, Math.round(rect.width));
    H = Math.max(300, Math.round(rect.height));
    cv.width = W * dpr;
    cv.height = H * dpr;
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  }

  function updateOutputs() {
    $('cc-r-o').textContent = (+elR.value).toFixed(2) + ' rₛ';
    $('cc-t-o').textContent = (+elT.value).toFixed(1);
  }

  function draw() {
    ctx.fillStyle = '#06111a';
    ctx.fillRect(0, 0, W, H);
    const pw = W - padL - padR, ph = H - padT - padB;

    // Optional curvature heatmap glow
    if (elCurv.checked) {
      if (mode === 'bh' || mode === 'collapse') {
        const x0 = toScreen(0, 0).x, xH = toScreen(1.0, 0).x;
        const gr = ctx.createLinearGradient(x0, 0, xH * 1.4, 0);
        gr.addColorStop(0, 'rgba(255,100,100,0.34)');
        gr.addColorStop(0.55, 'rgba(255,135,135,0.10)');
        gr.addColorStop(1, 'rgba(6,17,26,0)');
        ctx.fillStyle = gr;
        ctx.fillRect(padL, padT, pw * 0.45, ph);
      } else {
        const pF = toScreen(0.05, 2.8);
        const gr = ctx.createRadialGradient(pF.x, pF.y, 4, pF.x, pF.y, pw * 0.38);
        gr.addColorStop(0, 'rgba(255,110,110,0.65)');
        gr.addColorStop(0.35, 'rgba(255,180,100,0.22)');
        gr.addColorStop(1, 'rgba(6,17,26,0)');
        ctx.fillStyle = gr;
        ctx.fillRect(padL, padT, pw, ph);
      }
    }

    // Singularity jagged line at r = 0
    ctx.strokeStyle = '#ff8787';
    ctx.lineWidth = 2.5;
    ctx.beginPath();
    const yTop = padT, yBot = padT + ph;
    const tSingStart = mode === 'bh' ? 0 : (mode === 'collapse' ? 3.4 : 2.8);
    const ySingStart = toScreen(0, tSingStart).y;
    for (let y = ySingStart; y >= yTop; y -= 6) {
      const x = padL + ((Math.floor(y / 6) % 2) ? 3 : -3);
      if (y === ySingStart) ctx.moveTo(x, y); else ctx.lineTo(x, y);
    }
    ctx.stroke();

    // Event horizon & collapsing shell curves
    if (mode === 'bh') {
      const pH1 = toScreen(1.0, 0), pH2 = toScreen(1.0, T_MAX);
      ctx.save();
      ctx.strokeStyle = '#63e6be';
      ctx.lineWidth = 2;
      ctx.setLineDash([6, 4]);
      ctx.beginPath(); ctx.moveTo(pH1.x, pH1.y); ctx.lineTo(pH2.x, pH2.y); ctx.stroke();
      ctx.restore();
      ctx.fillStyle = '#63e6be';
      ctx.font = '700 11px system-ui,sans-serif';
      ctx.textAlign = 'left';
      ctx.fillText('Event horizon r = rₛ', pH2.x + 6, padT + 14);
    } else if (mode === 'collapse') {
      // Draw shell trajectory
      ctx.strokeStyle = '#74c0fc';
      ctx.lineWidth = 2.4;
      ctx.beginPath();
      for (let t = 0; t <= 3.4; t += 0.05) {
        const p = toScreen(shellRadius(t), t);
        if (t === 0) ctx.moveTo(p.x, p.y); else ctx.lineTo(p.x, p.y);
      }
      ctx.stroke();
      // Event horizon emerging from r=0 before shell reaches r_s
      ctx.save();
      ctx.strokeStyle = '#63e6be';
      ctx.lineWidth = 2;
      ctx.setLineDash([6, 4]);
      ctx.beginPath();
      const tCross = 3.4 * (1 - Math.pow(1.0 / 2.6, 1 / 0.78));
      const p0 = toScreen(0, Math.max(0, tCross - 1.0));
      const p1 = toScreen(1.0, tCross);
      const p2 = toScreen(1.0, T_MAX);
      ctx.moveTo(p0.x, p0.y); ctx.lineTo(p1.x, p1.y); ctx.lineTo(p2.x, p2.y);
      ctx.stroke();
      ctx.restore();
      ctx.fillStyle = '#74c0fc';
      ctx.font = '700 11px system-ui,sans-serif';
      ctx.fillText('Collapsing shell', toScreen(2.2, 0.5).x, toScreen(2.2, 0.5).y - 6);
      ctx.fillStyle = '#63e6be';
      ctx.fillText('Event horizon', p2.x + 6, padT + 14);
    } else {
      // Mode 3: Naked focus marker + delayed horizon
      const pF = toScreen(0.02, 2.8);
      ctx.fillStyle = '#ff8787';
      ctx.beginPath(); ctx.arc(pF.x, pF.y, 6, 0, Math.PI * 2); ctx.fill();
      ctx.font = '700 11px system-ui,sans-serif';
      ctx.textAlign = 'left';
      ctx.fillText('Naked focus (K → ∞)', pF.x + 12, pF.y + 4);

      // Escaping high-curvature wedge (dashed gold)
      const escapeRay = traceRay(0.14, 2.65, 'out');
      ctx.save();
      ctx.strokeStyle = 'rgba(255,212,121,0.55)';
      ctx.lineWidth = 1.6;
      ctx.setLineDash([4, 4]);
      ctx.beginPath();
      escapeRay.pts.forEach((pt, idx) => {
        const sc = toScreen(pt.r, pt.t);
        if (idx === 0) ctx.moveTo(sc.x, sc.y); else ctx.lineTo(sc.x, sc.y);
      });
      ctx.stroke();
      ctx.restore();
    }

    // Light cone field
    if (elCones.checked) {
      for (let r = 0.35; r <= 3.1; r += 0.55) {
        for (let t = 0.6; t <= 5.5; t += 1.0) {
          const sl = nullSlopes(r, t);
          const p = toScreen(r, t);
          const hPx = 18;
          const scRatio = (pw / R_MAX) / (ph / T_MAX);
          const dxOut = sl.out * hPx * scRatio;
          const dxInc = sl.inc * hPx * scRatio;

          ctx.fillStyle = (sl.out <= 0.02) ? 'rgba(255,135,135,0.16)' : 'rgba(255,212,121,0.13)';
          ctx.beginPath();
          ctx.moveTo(p.x, p.y);
          ctx.lineTo(p.x + dxInc, p.y - hPx);
          ctx.lineTo(p.x + dxOut, p.y - hPx);
          ctx.closePath();
          ctx.fill();

          ctx.strokeStyle = (sl.out <= 0.02) ? 'rgba(255,135,135,0.55)' : 'rgba(255,212,121,0.50)';
          ctx.lineWidth = 1;
          ctx.beginPath();
          ctx.moveTo(p.x + dxInc, p.y - hPx);
          ctx.lineTo(p.x, p.y);
          ctx.lineTo(p.x + dxOut, p.y - hPx);
          ctx.stroke();
        }
      }
    }

    // Emitted light pulses
    for (const pl of pulses) {
      const p0 = toScreen(pl.r0, pl.t0);
      const drawRay = (ray, col) => {
        const maxIdx = Math.min(ray.pts.length - 1, Math.floor(pl.age * 45));
        if (maxIdx < 1) return;
        ctx.strokeStyle = col;
        ctx.lineWidth = 2.4;
        ctx.beginPath();
        for (let i = 0; i <= maxIdx; i++) {
          const sc = toScreen(ray.pts[i].r, ray.pts[i].t);
          if (i === 0) ctx.moveTo(sc.x, sc.y); else ctx.lineTo(sc.x, sc.y);
        }
        ctx.stroke();
        const tip = toScreen(ray.pts[maxIdx].r, ray.pts[maxIdx].t);
        ctx.fillStyle = col;
        ctx.beginPath(); ctx.arc(tip.x, tip.y, 4, 0, Math.PI * 2); ctx.fill();
      };
      drawRay(pl.inc, '#74c0fc');
      drawRay(pl.out, pl.out.fate === 'trapped' ? '#ff8787' : '#ffd479');

      ctx.fillStyle = '#fff';
      ctx.beginPath(); ctx.arc(p0.x, p0.y, 4.5, 0, Math.PI * 2); ctx.fill();
    }

    // Axes & labels
    ctx.strokeStyle = 'rgba(120,170,200,0.4)';
    ctx.lineWidth = 1.2;
    ctx.beginPath();
    ctx.moveTo(padL, padT); ctx.lineTo(padL, padT + ph); ctx.lineTo(padL + pw, padT + ph);
    ctx.stroke();

    ctx.fillStyle = '#8fb3c6';
    ctx.font = '12px system-ui,sans-serif';
    ctx.textAlign = 'center';
    ctx.fillText('Radius r / rₛ   (click anywhere to flash light)', padL + pw * 0.5, H - 12);
    ctx.save();
    ctx.translate(16, padT + ph * 0.5);
    ctx.rotate(-Math.PI / 2);
    ctx.fillText('Spacetime t*', 0, 0);
    ctx.restore();

    // Tick marks for r = 1, 2, 3
    for (let r = 1; r <= 3; r++) {
      const p = toScreen(r, 0);
      ctx.fillText(r + ' rₛ', p.x, padT + ph + 15);
    }

    hud.innerHTML = 'Mode: <b>' + (mode === 'bh' ? 'Clothed BH' : mode === 'collapse' ? 'Collapsing shell' : 'Naked escape') +
      '</b> · Gold = outgoing · Blue = incoming';
  }

  let lastTs = 0;
  function frame(ts) {
    requestAnimationFrame(frame);
    const dt = Math.min(0.05, (ts - (lastTs || ts)) / 1000);
    lastTs = ts;
    if (running) {
      for (const pl of pulses) pl.age = Math.min(6, pl.age + dt);
    }
    draw();
  }

  // Click/tap canvas to emit light pulse
  cv.addEventListener('pointerdown', (e) => {
    const rect = cv.getBoundingClientRect();
    const pt = fromScreen(e.clientX - rect.left, e.clientY - rect.top);
    elR.value = pt.r.toFixed(2);
    elT.value = pt.t.toFixed(1);
    updateOutputs();
    emitPulse(pt.r, pt.t);
  });

  document.querySelectorAll('#cc-mode button').forEach((btn) => {
    btn.addEventListener('click', () => {
      mode = btn.dataset.mode;
      document.querySelectorAll('#cc-mode button').forEach((b) => b.setAttribute('aria-pressed', String(b === btn)));
      pulses = [];
      if (mode === 'bh') { emitPulse(1.7, 1.0); emitPulse(0.65, 1.0); }
      else if (mode === 'collapse') { emitPulse(0.8, 0.8); emitPulse(1.9, 1.4); }
      else { emitPulse(0.28, 2.5); emitPulse(1.4, 1.2); }
    });
  });

  elEmit.addEventListener('click', () => emitPulse(+elR.value, +elT.value));
  elSample.addEventListener('click', () => {
    pulses = [];
    if (mode === 'naked') {
      emitPulse(0.22, 2.55);
      emitPulse(0.85, 2.2);
      emitPulse(1.85, 1.2);
    } else {
      emitPulse(0.60, 1.0);
      emitPulse(1.00, 1.0);
      emitPulse(1.75, 1.0);
    }
  });
  [elR, elT].forEach((el) => el.addEventListener('input', updateOutputs));

  elPlay.addEventListener('click', () => {
    running = !running;
    elPlay.textContent = running ? '❚❚' : '▶';
  });
  elClear.addEventListener('click', () => { pulses = []; });
  cv.addEventListener('keydown', (e) => {
    if (e.code === 'Space') { e.preventDefault(); elPlay.click(); }
  });

  new ResizeObserver(resize).observe(cv.parentElement);
  resize();
  updateOutputs();
  emitPulse(1.65, 1.0);
  emitPulse(0.65, 1.0);
  requestAnimationFrame(frame);
})();
