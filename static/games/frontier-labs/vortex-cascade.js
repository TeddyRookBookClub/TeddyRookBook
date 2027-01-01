(function () {
  'use strict';
  const cv = document.getElementById('vc-cv');
  if (!cv) return;
  const ctx = cv.getContext('2d');
  const hud = document.getElementById('vc-hud');
  const toast = document.getElementById('vc-toast');

  const $ = (id) => document.getElementById(id);
  const elPlay = $('vc-play'), elReset = $('vc-reset');
  const elStretch = $('vc-stretch'), elNu1 = $('vc-nu1'), elAddV = $('vc-add-v');
  const elAlpha = $('vc-alpha'), elNu2 = $('vc-nu2'), elW0 = $('vc-w0');
  const cCompare = $('vc-c-compare'), cCascade = $('vc-c-cascade');

  let scene = 'compare';
  let running = true;
  let W = 600, H = 420, dpr = 1;

  const done = { skater: false, merge: false, tame: false, blowup: false };
  function markMission(key, msg) {
    if (done[key]) return;
    done[key] = true;
    const li = document.querySelector('#vc-missions li[data-m="' + key + '"]');
    if (li) li.classList.add('done');
    if (toast) {
      toast.textContent = 'Mission complete: ' + msg;
      toast.classList.add('on');
      clearTimeout(markMission._t);
      markMission._t = setTimeout(() => toast.classList.remove('on'), 2800);
    }
  }

  // Scene 1: 2D Lamb-Oseen vortices (left) + 3D vortex tube (right)
  let vortices = [];
  let tracers2D = [];
  let tracers3D = [];
  let tubePhase = 0;

  function initCompare() {
    vortices = [
      { x: -0.24, y: -0.08, g: 1.0, r: 0.11 },
      { x: 0.24, y: 0.08, g: 1.0, r: 0.11 },
      { x: 0.0, y: -0.38, g: 0.85, r: 0.10 }
    ];
    tracers2D = [];
    for (let i = 0; i < 140; i++) {
      const a = Math.random() * Math.PI * 2;
      const rad = 0.06 + Math.random() * 0.78;
      tracers2D.push({ x: rad * Math.cos(a), y: rad * Math.sin(a) });
    }
    tracers3D = [];
    for (let i = 0; i < 90; i++) {
      tracers3D.push({
        z: (Math.random() - 0.5) * 2,
        ang: Math.random() * Math.PI * 2,
        rf: 0.55 + Math.random() * 0.45
      });
    }
  }

  // Scene 2: Cascade tug-of-war ODE: dω/dt = α ω² - ν k² ω
  let casHist = [], casT = 0, casW = 1.0, casBledup = false, casTamed = false;
  function initCascade() {
    casW = +elW0.value;
    casT = 0;
    casBledup = false;
    casTamed = false;
    casHist = [{ t: 0, w: casW }];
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
    $('vc-stretch-o').textContent = (+elStretch.value).toFixed(2) + '×';
    $('vc-nu1-o').textContent = (+elNu1.value).toFixed(3);
    $('vc-alpha-o').textContent = (+elAlpha.value).toFixed(2);
    $('vc-nu2-o').textContent = (+elNu2.value).toFixed(2);
    $('vc-w0-o').textContent = (+elW0.value).toFixed(2);
  }

  function vel2D(px, py) {
    let vx = 0, vy = 0;
    for (const v of vortices) {
      const dx = px - v.x, dy = py - v.y;
      const r2 = dx * dx + dy * dy + 1e-6;
      const core = 1 - Math.exp(-r2 / (v.r * v.r));
      const fac = (v.g * core) / (2 * Math.PI * r2);
      vx += -dy * fac;
      vy += dx * fac;
    }
    return [vx, vy];
  }

  function stepCompare(dt) {
    const nu = +elNu1.value;
    // Move vortices under mutual Biot-Savart + slight viscous core growth + inward attraction for close same-sign pairs
    const nextPos = vortices.map((v, i) => {
      let vx = 0, vy = 0;
      for (let j = 0; j < vortices.length; j++) {
        if (i === j) continue;
        const o = vortices[j];
        const dx = v.x - o.x, dy = v.y - o.y;
        const r2 = dx * dx + dy * dy + 1e-5;
        const dist = Math.sqrt(r2);
        const core = 1 - Math.exp(-r2 / (o.r * o.r));
        const fac = (o.g * core) / (2 * Math.PI * r2);
        vx += -dy * fac;
        vy += dx * fac;
        // Viscous shear merger pull when cores start overlapping
        if (dist < (v.r + o.r) * 2.4 && v.g * o.g > 0) {
          vx -= (dx / dist) * (0.09 + 0.4 * nu);
          vy -= (dy / dist) * (0.09 + 0.4 * nu);
        }
      }
      // Gentle boundary containment
      const rad = Math.hypot(v.x, v.y);
      if (rad > 0.72) { vx -= v.x * 0.2; vy -= v.y * 0.2; }
      return { x: v.x + vx * dt, y: v.y + vy * dt };
    });

    for (let i = 0; i < vortices.length; i++) {
      vortices[i].x = nextPos[i].x;
      vortices[i].y = nextPos[i].y;
      vortices[i].r = Math.min(0.32, Math.sqrt(vortices[i].r * vortices[i].r + 0.015 * (0.02 + nu) * dt));
    }

    // Merge close same-sign vortices (conserving circulation)
    for (let i = 0; i < vortices.length; i++) {
      for (let j = i + 1; j < vortices.length; j++) {
        const a = vortices[i], b = vortices[j];
        const dist = Math.hypot(a.x - b.x, a.y - b.y);
        if (dist < (a.r + b.r) * 0.78 && a.g * b.g > 0) {
          const gTot = a.g + b.g;
          a.x = (a.x * a.g + b.x * b.g) / gTot;
          a.y = (a.y * a.g + b.y * b.g) / gTot;
          a.r = Math.min(0.35, Math.sqrt(a.r * a.r + b.r * b.r));
          a.g = gTot;
          vortices.splice(j, 1);
          markMission('merge', '2-D calm');
          break;
        }
      }
    }

    // Advect 2D tracers
    for (const p of tracers2D) {
      const [vx, vy] = vel2D(p.x, p.y);
      p.x += vx * dt;
      p.y += vy * dt;
      if (Math.hypot(p.x, p.y) > 0.92) {
        const a = Math.random() * Math.PI * 2;
        p.x = 0.25 * Math.cos(a); p.y = 0.25 * Math.sin(a);
      }
    }

    // 3D vortex tube spin rate
    const L = +elStretch.value;
    const omg = L * Math.exp(-1.8 * nu);
    tubePhase += dt * omg * 2.4;
    for (const p of tracers3D) {
      p.ang += dt * omg * (2.6 / Math.max(0.4, p.rf));
      p.z += dt * 0.16 * (L - 0.8) * (p.z >= 0 ? 1 : -1);
      if (Math.abs(p.z) > 1.0) p.z = (Math.random() - 0.5) * 0.4;
    }
    if (omg >= 4.0) markMission('skater', 'Figure-skater spin');
  }

  function drawCompare() {
    ctx.fillStyle = '#06111a';
    ctx.fillRect(0, 0, W, H);

    const mid = Math.floor(W * 0.5);
    // Divider
    ctx.strokeStyle = 'rgba(120,170,200,0.25)';
    ctx.lineWidth = 1;
    ctx.beginPath(); ctx.moveTo(mid, 14); ctx.lineTo(mid, H - 14); ctx.stroke();

    // LEFT: 2D Flow
    const cxL = mid * 0.5, cyL = H * 0.52, scL = Math.min(mid, H) * 0.42;
    ctx.fillStyle = '#8fb3c6';
    ctx.font = '700 12px system-ui,sans-serif';
    ctx.textAlign = 'center';
    ctx.fillText('2-D FLUID: eddies merge & calm', cxL, 28);

    // Draw 2D vortex cores
    for (const v of vortices) {
      const px = cxL + v.x * scL, py = cyL - v.y * scL;
      const pr = v.r * scL * 2.1;
      const gr = ctx.createRadialGradient(px, py, 2, px, py, pr);
      gr.addColorStop(0, 'rgba(99,230,190,0.55)');
      gr.addColorStop(0.6, 'rgba(116,192,252,0.18)');
      gr.addColorStop(1, 'rgba(6,17,26,0)');
      ctx.fillStyle = gr;
      ctx.beginPath(); ctx.arc(px, py, pr, 0, Math.PI * 2); ctx.fill();

      ctx.fillStyle = '#63e6be';
      ctx.beginPath(); ctx.arc(px, py, 4, 0, Math.PI * 2); ctx.fill();
    }

    // Draw 2D tracers with velocity ticks
    ctx.strokeStyle = 'rgba(219,231,239,0.55)';
    ctx.lineWidth = 1.4;
    for (const p of tracers2D) {
      const [vx, vy] = vel2D(p.x, p.y);
      const px = cxL + p.x * scL, py = cyL - p.y * scL;
      const spd = Math.hypot(vx, vy);
      const len = Math.min(11, spd * 9);
      const ang = Math.atan2(-vy, vx);
      ctx.beginPath();
      ctx.moveTo(px, py);
      ctx.lineTo(px + Math.cos(ang) * len, py + Math.sin(ang) * len);
      ctx.stroke();
    }

    // RIGHT: 3D Vortex Tube
    const cxR = mid + (W - mid) * 0.5, cyR = H * 0.54;
    const L = +elStretch.value;
    const nu = +elNu1.value;
    const rRatio = 1 / Math.sqrt(L);
    const omg = L * Math.exp(-1.8 * nu);

    ctx.fillStyle = '#ffd479';
    ctx.fillText('3-D VORTEX TUBE: stretch → spin up', cxR, 28);

    const tubeHalfH = Math.min(H * 0.36, 42 + L * 28);
    const tubeRx = Math.max(9, 54 * rRatio);
    const tubeRy = tubeRx * 0.34;

    // Glowing core gradient
    const tGr = ctx.createLinearGradient(cxR - tubeRx, cyR, cxR + tubeRx, cyR);
    const hot = Math.min(1, (omg - 1) / 3.5);
    const colCore = `rgba(${Math.round(116 + 139 * hot)},${Math.round(192 - 40 * hot)},${Math.round(252 - 130 * hot)},0.32)`;
    tGr.addColorStop(0, 'rgba(6,17,26,0)');
    tGr.addColorStop(0.5, colCore);
    tGr.addColorStop(1, 'rgba(6,17,26,0)');
    ctx.fillStyle = tGr;
    ctx.fillRect(cxR - tubeRx * 1.4, cyR - tubeHalfH, tubeRx * 2.8, tubeHalfH * 2);

    // Draw rings along tube
    ctx.strokeStyle = hot > 0.5 ? 'rgba(255,160,120,0.45)' : 'rgba(116,192,252,0.42)';
    ctx.lineWidth = 1.2;
    const rings = 7;
    for (let i = 0; i <= rings; i++) {
      const y = cyR - tubeHalfH + (i / rings) * (2 * tubeHalfH);
      ctx.beginPath();
      ctx.ellipse(cxR, y, tubeRx, tubeRy, 0, 0, Math.PI * 2);
      ctx.stroke();
    }
    // Side edges
    ctx.beginPath();
    ctx.moveTo(cxR - tubeRx, cyR - tubeHalfH); ctx.lineTo(cxR - tubeRx, cyR + tubeHalfH);
    ctx.moveTo(cxR + tubeRx, cyR - tubeHalfH); ctx.lineTo(cxR + tubeRx, cyR + tubeHalfH);
    ctx.stroke();

    // Swirling 3D tracers
    for (const p of tracers3D) {
      const y = cyR + p.z * tubeHalfH;
      const rx = tubeRx * p.rf;
      const ry = tubeRy * p.rf;
      const px = cxR + Math.cos(p.ang) * rx;
      const py = y + Math.sin(p.ang) * ry;
      const front = Math.sin(p.ang) >= 0;
      ctx.fillStyle = front ? '#ffd479' : 'rgba(255,212,121,0.35)';
      ctx.beginPath(); ctx.arc(px, py, front ? 2.6 : 1.8, 0, Math.PI * 2); ctx.fill();
    }

    // Axial stretch arrows
    ctx.strokeStyle = '#63e6be';
    ctx.fillStyle = '#63e6be';
    ctx.lineWidth = 2;
    const drawArrow = (x, y1, y2) => {
      ctx.beginPath(); ctx.moveTo(x, y1); ctx.lineTo(x, y2); ctx.stroke();
      const dir = y2 > y1 ? 1 : -1;
      ctx.beginPath();
      ctx.moveTo(x, y2); ctx.lineTo(x - 5, y2 - 7 * dir); ctx.lineTo(x + 5, y2 - 7 * dir);
      ctx.closePath(); ctx.fill();
    };
    drawArrow(cxR, cyR - tubeHalfH - 6, cyR - tubeHalfH - 24);
    drawArrow(cxR, cyR + tubeHalfH + 6, cyR + tubeHalfH + 24);

    // Readouts
    let maxW2 = 0;
    for (const v of vortices) maxW2 = Math.max(maxW2, Math.abs(v.g) / (Math.PI * v.r * v.r));
    $('vc-r-rad').textContent = rRatio.toFixed(2) + ' r₀';
    $('vc-r-omg').textContent = omg.toFixed(2) + '× ω₀';
    $('vc-r-gam').textContent = (omg * rRatio * rRatio).toFixed(2) + (nu > 0.005 ? ' (diffusing)' : ' (const)');
    $('vc-r-n2d').textContent = String(vortices.length);
    $('vc-r-w2d').textContent = maxW2.toFixed(1);

    hud.innerHTML = '2-D eddies: <b>' + vortices.length + '</b> · 3-D spin: <b>' + omg.toFixed(2) + '×</b> · radius: <b>' + rRatio.toFixed(2) + '</b>';
  }

  function stepCascade(dt) {
    if (casBledup) return;
    const alpha = +elAlpha.value;
    const nu = +elNu2.value;
    // Substep RK2 for dω/dt = α ω² - ν k² ω where k = 1 + 0.35*sqrt(ω)
    const sub = 12, h = (dt * 0.65) / sub;
    for (let i = 0; i < sub; i++) {
      const f = (w) => alpha * w * w - nu * (1 + 0.45 * w) * w;
      const k1 = f(casW);
      const wMid = Math.max(0.001, casW + 0.5 * h * k1);
      const k2 = f(wMid);
      casW = Math.max(0.001, casW + h * k2);
      casT += h;
      if (casW > 45) {
        casW = 45;
        casBledup = true;
        markMission('blowup', 'Runaway cascade');
        break;
      }
    }
    casHist.push({ t: casT, w: casW });
    if (casHist.length > 420) casHist.shift();
    if (casT > 2.2 && casW < (+elW0.value) * 0.45) {
      casTamed = true;
      markMission('tame', 'Viscosity wins');
    }
  }

  function drawCascade() {
    ctx.fillStyle = '#06111a';
    ctx.fillRect(0, 0, W, H);

    // Top half: nested cascading eddies; Bottom half: |ω(t)| graph
    const splitY = Math.floor(H * 0.48);
    const cx = W * 0.5, cy = splitY * 0.54;
    const levels = Math.min(7, Math.max(2, Math.floor(2 + Math.log2(1 + casW))));
    const baseR = Math.min(W * 0.22, splitY * 0.40);

    for (let i = 0; i < levels; i++) {
      const rad = baseR * Math.pow(0.62, i);
      const ang = casT * (1.2 + i * 1.4) * (i % 2 === 0 ? 1 : -1);
      const ox = i === 0 ? 0 : Math.cos(ang * 0.5) * (baseR * Math.pow(0.62, i - 1) - rad) * 0.45;
      const oy = i === 0 ? 0 : Math.sin(ang * 0.5) * (baseR * Math.pow(0.62, i - 1) - rad) * 0.45;
      const hot = i / Math.max(1, levels - 1);
      ctx.strokeStyle = casBledup && i === levels - 1
        ? '#ff8787'
        : `rgba(${Math.round(99 + 156 * hot)},${Math.round(230 - 95 * hot)},${Math.round(190 - 100 * hot)},0.75)`;
      ctx.lineWidth = Math.max(1.2, 2.8 - i * 0.3);
      ctx.beginPath();
      ctx.arc(cx + ox, cy + oy, rad, ang, ang + Math.PI * 1.65);
      ctx.stroke();
    }

    // Graph in bottom half
    const padL = 52, padR = 24, padT = splitY + 18, padB = 34;
    const pw = W - padL - padR, ph = H - padT - padB;
    ctx.strokeStyle = 'rgba(120,170,200,0.35)';
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.moveTo(padL, padT); ctx.lineTo(padL, padT + ph); ctx.lineTo(padL + pw, padT + ph);
    ctx.stroke();

    const tMin = casHist.length ? casHist[0].t : 0;
    const tMax = Math.max(tMin + 3.0, casT);
    const wMax = Math.max(6, casW * 1.1);

    ctx.beginPath();
    for (let i = 0; i < casHist.length; i++) {
      const x = padL + ((casHist[i].t - tMin) / (tMax - tMin)) * pw;
      const y = padT + ph - (Math.min(wMax, casHist[i].w) / wMax) * ph;
      if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
    }
    ctx.strokeStyle = casBledup ? '#ff8787' : '#63e6be';
    ctx.lineWidth = 2.4;
    ctx.stroke();

    ctx.fillStyle = '#8fb3c6';
    ctx.font = '11px system-ui,sans-serif';
    ctx.textAlign = 'center';
    ctx.fillText('Time t', padL + pw * 0.5, H - 10);
    ctx.save();
    ctx.translate(16, padT + ph * 0.5);
    ctx.rotate(-Math.PI / 2);
    ctx.fillText('Peak vorticity |ω(t)|', 0, 0);
    ctx.restore();

    const alpha = +elAlpha.value, nu = +elNu2.value;
    const reEff = (alpha * casW) / Math.max(0.01, nu);
    const scaleStr = 'L₀ / ' + Math.max(1, Math.round(Math.sqrt(casW) * 2));
    $('vc-c-w').textContent = casBledup ? '→ ∞ (spike)' : casW.toFixed(2);
    $('vc-c-scale').textContent = scaleStr;
    $('vc-c-re').textContent = reEff.toFixed(1);
    $('vc-c-reg').textContent = casBledup ? 'Finite-time blowup' : (reEff > 1.2 ? 'Stretching leads' : 'Viscosity leads');

    hud.innerHTML = '|ω(t)| = <b>' + (casBledup ? 'BLOWUP' : casW.toFixed(2)) + '</b> · Re_eff = <b>' + reEff.toFixed(1) + '</b>';
  }

  let lastTs = 0;
  function frame(ts) {
    requestAnimationFrame(frame);
    const dt = Math.min(0.04, (ts - (lastTs || ts)) / 1000);
    lastTs = ts;
    if (scene === 'compare') {
      if (running) stepCompare(dt);
      drawCompare();
    } else {
      if (running) stepCascade(dt);
      drawCascade();
    }
  }

  document.querySelectorAll('#vc-scene button').forEach((btn) => {
    btn.addEventListener('click', () => {
      scene = btn.dataset.scene;
      document.querySelectorAll('#vc-scene button').forEach((b) => b.setAttribute('aria-pressed', String(b === btn)));
      cCompare.hidden = scene !== 'compare';
      cCascade.hidden = scene !== 'cascade';
      if (scene === 'cascade') initCascade();
    });
  });

  elAddV.addEventListener('click', () => {
    if (vortices.length >= 8) vortices.shift();
    const ang = Math.random() * Math.PI * 2;
    vortices.push({ x: 0.35 * Math.cos(ang), y: 0.35 * Math.sin(ang), g: 0.9, r: 0.10 });
  });

  [elStretch, elNu1].forEach((el) => el.addEventListener('input', updateOutputs));
  [elAlpha, elNu2, elW0].forEach((el) => el.addEventListener('input', () => {
    updateOutputs();
    initCascade();
  }));

  elPlay.addEventListener('click', () => {
    running = !running;
    elPlay.textContent = running ? '❚❚' : '▶';
  });
  elReset.addEventListener('click', () => {
    if (scene === 'compare') initCompare(); else initCascade();
    running = true;
    elPlay.textContent = '❚❚';
  });
  cv.addEventListener('keydown', (e) => {
    if (e.code === 'Space') { e.preventDefault(); elPlay.click(); }
  });

  new ResizeObserver(resize).observe(cv.parentElement);
  resize();
  updateOutputs();
  initCompare();
  initCascade();
  requestAnimationFrame(frame);
})();
