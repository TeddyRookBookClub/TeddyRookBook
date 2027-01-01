(function () {
  'use strict';
  const cv = document.getElementById('ne-cv');
  if (!cv) return;
  const ctx = cv.getContext('2d');
  const hud = document.getElementById('ne-hud');
  const toast = document.getElementById('ne-toast');

  const $ = (id) => document.getElementById(id);
  const elPlay = $('ne-play'), elReset = $('ne-reset');
  const elPhi = $('ne-phi'), elM = $('ne-m'), elA = $('ne-a'), elSpd = $('ne-spd');
  const elR = $('ne-r'), elG = $('ne-g');
  const cEngine = $('ne-c-engine'), cClock = $('ne-c-clock');

  let scene = 'engine';
  let running = true;
  let W = 600, H = 420, dpr = 1;

  // Mission state
  const done = { passes: false, tighten: false, brake: false, wall: false };
  function markMission(key, msg) {
    if (done[key]) return;
    done[key] = true;
    const li = document.querySelector('#ne-missions li[data-m="' + key + '"]');
    if (li) li.classList.add('done');
    if (toast) {
      toast.textContent = 'Mission complete: ' + msg;
      toast.classList.add('on');
      clearTimeout(markMission._t);
      markMission._t = setTimeout(() => toast.classList.remove('on'), 2800);
    }
  }

  // Exact symmetric 5-body Xia configuration:
  // Binary 1: (x1, y1, Z1) and (-x1, -y1, Z1), mass M=1 each
  // Binary 2: (x2, y2, Z2) and (-x2, -y2, Z2), mass M=1 each
  // Shuttle:  (0, 0, zs), mass m
  const G = 1.0, M = 1.0, EPS2 = 0.0025;
  let st = null;
  let E0 = 0, a0Init = 0.62, v0Init = 0;
  let passCount = 0, lastSide = 0, lastPassV = 0;
  let trailS = [], trail1 = [], trail2 = [];

  // Scene 2 clock state
  let clkTime = 0, clkBounces = 0;

  function initEngine() {
    const phi = (+elPhi.value) * Math.PI / 180;
    const m = +elM.value;
    const a = +elA.value;
    a0Init = a;
    // Eccentric binary (e = 0.68) so orbital breathing gives strong slingshots!
    // Semi-major axis = a, distance between the two stars in a binary = 2*r
    // Relative orbit has reduced mass M/2, total mass 2M => v_circ_rel = sqrt(2GM / (2a)) = sqrt(GM/a)
    // Each star is at radius r = a*(1 + e*cos(E))/2? Let's place stars at ±(r cos phi, r sin phi):
    // Start near apocenter or at phase phi along an ellipse of eccentricity e=0.65:
    const ecc = 0.65;
    const r0 = a * (1 - ecc * ecc) / (1 + ecc * Math.cos(phi));
    // Vis-viva for relative separation 2*r0 with semi-major axis 2*a, mu = 2*G*M:
    // v_rel^2 = 2*G*M * (2/(2*r0) - 1/(2*a)) = G*M*(2/r0 - 1/a)
    // Each star has speed v = v_rel / 2
    // Angular momentum per star: h_rel = sqrt(2*G*M * 2*a*(1-e^2)) / 2
    const p = a * (1 - ecc * ecc);
    const vTheta = Math.sqrt(G * M * p / 2) / r0;
    const vRad = Math.sqrt(G * M / (2 * p)) * ecc * Math.sin(phi);

    const c = Math.cos(phi), s = Math.sin(phi);
    const x1 = r0 * c, y1 = r0 * s;
    const vx1 = vRad * c - vTheta * s;
    const vy1 = vRad * s + vTheta * c;

    // Counter-rotating second binary so total angular momentum = 0
    const x2 = x1, y2 = -y1;
    const vx2 = vx1, vy2 = -vy1;

    const Z0 = 2.6;
    const vzShuttle = 1.65;
    v0Init = vzShuttle;

    st = {
      m,
      x1, y1, Z1: Z0, vx1, vy1, vZ1: 0.05,
      x2, y2, Z2: -Z0, vx2, vy2, vZ2: -0.05,
      zs: 0.0, vzs: vzShuttle,
      t: 0
    };
    const eng = computeEnergy(st);
    E0 = eng.E;
    passCount = 0;
    lastSide = 0;
    lastPassV = vzShuttle;
    trailS = [];
    trail1 = [];
    trail2 = [];
  }

  function accel(s) {
    const m = s.m;
    // Helper: gravitational pull from body at (bx,by,bz) of mass mb onto (ax,ay,az)
    // Returns [ax, ay, az]
    const dx11 = -2 * s.x1, dy11 = -2 * s.y1;
    const d11_2 = dx11 * dx11 + dy11 * dy11 + EPS2;
    const f11 = G * M / (d11_2 * Math.sqrt(d11_2));

    const dx22 = -2 * s.x2, dy22 = -2 * s.y2;
    const d22_2 = dx22 * dx22 + dy22 * dy22 + EPS2;
    const f22 = G * M / (d22_2 * Math.sqrt(d22_2));

    // Cross-binary interactions: 1a with 2a and 2b
    const dZ = s.Z2 - s.Z1;
    const dx12a = s.x2 - s.x1, dy12a = s.y2 - s.y1;
    const r12a_2 = dx12a * dx12a + dy12a * dy12a + dZ * dZ + EPS2;
    const f12a = G * M / (r12a_2 * Math.sqrt(r12a_2));

    const dx12b = -s.x2 - s.x1, dy12b = -s.y2 - s.y1;
    const r12b_2 = dx12b * dx12b + dy12b * dy12b + dZ * dZ + EPS2;
    const f12b = G * M / (r12b_2 * Math.sqrt(r12b_2));

    // Shuttle interaction with Binary 1 (both 1a and 1b have same distance to shuttle!)
    const dz1s = s.zs - s.Z1;
    const r1s_2 = s.x1 * s.x1 + s.y1 * s.y1 + dz1s * dz1s + EPS2;
    const f1s = G / (r1s_2 * Math.sqrt(r1s_2));

    // Shuttle interaction with Binary 2
    const dz2s = s.zs - s.Z2;
    const r2s_2 = s.x2 * s.x2 + s.y2 * s.y2 + dz2s * dz2s + EPS2;
    const f2s = G / (r2s_2 * Math.sqrt(r2s_2));

    // Accelerations on 1a:
    const ax1 = f11 * dx11 + f12a * dx12a + f12b * dx12b - f1s * m * s.x1;
    const ay1 = f11 * dy11 + f12a * dy12a + f12b * dy12b - f1s * m * s.y1;
    const aZ1 = (f12a + f12b) * dZ + f1s * m * dz1s;

    // Accelerations on 2a:
    const ax2 = f22 * dx22 - f12a * dx12a - f12b * (-s.x1 - s.x2) - f2s * m * s.x2;
    // Note: 2a - 1b = (x2 + x1, y2 + y1, Z2 - Z1), pull from 1b onto 2a is (-x1 - x2, -y1 - y2, -dZ)
    // Wait: dx12b = -x2 - x1 = -(x1 + x2), so pull from 1b onto 2a has dx = -x1 - x2 = +dx12b!
    const ax2_exact = f22 * dx22 - f12a * dx12a + f12b * dx12b - f2s * m * s.x2;
    const ay2_exact = f22 * dy22 - f12a * dy12a + f12b * dy12b - f2s * m * s.y2;
    const aZ2 = -(f12a + f12b) * dZ + f2s * m * dz2s;

    // Shuttle acceleration along z (2 stars in binary 1, 2 stars in binary 2):
    const azs = -2 * M * f1s * dz1s - 2 * M * f2s * dz2s;

    return { ax1, ay1, aZ1, ax2: ax2_exact, ay2: ay2_exact, aZ2, azs };
  }

  function stepVerlet(s, dt) {
    const a = accel(s);
    s.vx1 += 0.5 * dt * a.ax1; s.vy1 += 0.5 * dt * a.ay1; s.vZ1 += 0.5 * dt * a.aZ1;
    s.vx2 += 0.5 * dt * a.ax2; s.vy2 += 0.5 * dt * a.ay2; s.vZ2 += 0.5 * dt * a.aZ2;
    s.vzs += 0.5 * dt * a.azs;

    s.x1 += dt * s.vx1; s.y1 += dt * s.vy1; s.Z1 += dt * s.vZ1;
    s.x2 += dt * s.vx2; s.y2 += dt * s.vy2; s.Z2 += dt * s.vZ2;
    s.zs += dt * s.vzs;

    const a2 = accel(s);
    s.vx1 += 0.5 * dt * a2.ax1; s.vy1 += 0.5 * dt * a2.ay1; s.vZ1 += 0.5 * dt * a2.aZ1;
    s.vx2 += 0.5 * dt * a2.ax2; s.vy2 += 0.5 * dt * a2.ay2; s.vZ2 += 0.5 * dt * a2.aZ2;
    s.vzs += 0.5 * dt * a2.azs;
    s.t += dt;
  }

  function computeEnergy(s) {
    const K1 = M * (s.vx1 * s.vx1 + s.vy1 * s.vy1 + s.vZ1 * s.vZ1); // 2 stars * 0.5 * M * v^2
    const K2 = M * (s.vx2 * s.vx2 + s.vy2 * s.vy2 + s.vZ2 * s.vZ2);
    const Ks = 0.5 * s.m * s.vzs * s.vzs;
    const K = K1 + K2 + Ks;

    const r11 = Math.sqrt(4 * (s.x1 * s.x1 + s.y1 * s.y1) + EPS2);
    const r22 = Math.sqrt(4 * (s.x2 * s.x2 + s.y2 * s.y2) + EPS2);
    const dZ = s.Z2 - s.Z1;
    const r12a = Math.sqrt((s.x2 - s.x1) ** 2 + (s.y2 - s.y1) ** 2 + dZ * dZ + EPS2);
    const r12b = Math.sqrt((-s.x2 - s.x1) ** 2 + (-s.y2 - s.y1) ** 2 + dZ * dZ + EPS2);
    const r1s = Math.sqrt(s.x1 * s.x1 + s.y1 * s.y1 + (s.zs - s.Z1) ** 2 + EPS2);
    const r2s = Math.sqrt(s.x2 * s.x2 + s.y2 * s.y2 + (s.zs - s.Z2) ** 2 + EPS2);

    const U = -G * M * M * (1 / r11 + 1 / r22 + 2 / r12a + 2 / r12b)
              - 2 * G * M * s.m * (1 / r1s + 1 / r2s);

    // Effective semi-major axis of binary 1 & 2 from their internal energy:
    const E1int = M * (s.vx1 * s.vx1 + s.vy1 * s.vy1) - G * M * M / r11;
    const E2int = M * (s.vx2 * s.vx2 + s.vy2 * s.vy2) - G * M * M / r22;
    const a1 = E1int < -1e-4 ? (-G * M * M / (4 * E1int)) : a0Init;
    const a2 = E2int < -1e-4 ? (-G * M * M / (4 * E2int)) : a0Init;
    return { K, U, E: K + U, aAvg: 0.5 * (a1 + a2) };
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
    $('ne-phi-o').textContent = elPhi.value + '°';
    $('ne-m-o').textContent = (+elM.value).toFixed(2);
    $('ne-a-o').textContent = (+elA.value).toFixed(2);
    $('ne-spd-o').textContent = (+elSpd.value).toFixed(2) + '×';
    $('ne-r-o').textContent = (+elR.value).toFixed(2);
    $('ne-g-o').textContent = (+elG.value).toFixed(2) + '×';
  }

  function drawEngine() {
    ctx.fillStyle = '#06111a';
    ctx.fillRect(0, 0, W, H);

    // Auto-zoom to keep both binaries and shuttle in view
    const maxZ = Math.max(3.6, Math.abs(st.Z1) + 1.2, Math.abs(st.Z2) + 1.2, Math.abs(st.zs) + 0.8);
    const scale = (W * 0.42) / maxZ;
    const cx = W * 0.5, cy = H * 0.52;

    // Subtle grid & symmetry axis
    ctx.strokeStyle = 'rgba(120,170,200,0.12)';
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.moveTo(20, cy); ctx.lineTo(W - 20, cy);
    ctx.moveTo(cx, 20); ctx.lineTo(cx, H - 20);
    ctx.stroke();

    // Helper: 3D oblique projection (Z horizontal, x vertical, y slight depth)
    const proj = (x, y, z) => ({
      px: cx + z * scale + y * scale * 0.28,
      py: cy - x * scale + y * scale * 0.18,
      depth: y
    });

    // Draw trails
    const drawTrail = (arr, color) => {
      if (arr.length < 2) return;
      ctx.beginPath();
      for (let i = 0; i < arr.length; i++) {
        const p = proj(arr[i][0], arr[i][1], arr[i][2]);
        if (i === 0) ctx.moveTo(p.px, p.py); else ctx.lineTo(p.px, p.py);
      }
      ctx.strokeStyle = color;
      ctx.lineWidth = 1.6;
      ctx.stroke();
    };
    drawTrail(trail1, 'rgba(116,192,252,0.40)');
    drawTrail(trail2, 'rgba(249,168,212,0.40)');
    drawTrail(trailS, 'rgba(255,212,121,0.75)');

    // Draw binary orbital planes (vertical ellipses at Z1 and Z2)
    const drawPlane = (Z, rad, col) => {
      ctx.save();
      ctx.strokeStyle = col;
      ctx.lineWidth = 1;
      ctx.setLineDash([4, 4]);
      ctx.beginPath();
      const steps = 40;
      for (let i = 0; i <= steps; i++) {
        const th = (i / steps) * Math.PI * 2;
        const p = proj(rad * Math.cos(th), rad * Math.sin(th), Z);
        if (i === 0) ctx.moveTo(p.px, p.py); else ctx.lineTo(p.px, p.py);
      }
      ctx.stroke();
      ctx.restore();
    };
    const r1Now = Math.hypot(st.x1, st.y1);
    const r2Now = Math.hypot(st.x2, st.y2);
    drawPlane(st.Z1, Math.max(0.25, r1Now), 'rgba(116,192,252,0.28)');
    drawPlane(st.Z2, Math.max(0.25, r2Now), 'rgba(249,168,212,0.28)');

    // Bodies sorted by depth
    const bodies = [
      { ...proj(st.x1, st.y1, st.Z1), r: 8.5, col: '#74c0fc', glow: 'rgba(116,192,252,0.45)', label: '' },
      { ...proj(-st.x1, -st.y1, st.Z1), r: 8.5, col: '#74c0fc', glow: 'rgba(116,192,252,0.45)', label: '' },
      { ...proj(st.x2, st.y2, st.Z2), r: 8.5, col: '#f9a8d4', glow: 'rgba(249,168,212,0.45)', label: '' },
      { ...proj(-st.x2, -st.y2, st.Z2), r: 8.5, col: '#f9a8d4', glow: 'rgba(249,168,212,0.45)', label: '' },
      { ...proj(0, 0, st.zs), r: 5.5, col: '#ffd479', glow: 'rgba(255,212,121,0.7)', label: 'shuttle' }
    ].sort((a, b) => a.depth - b.depth);

    for (const b of bodies) {
      const gr = ctx.createRadialGradient(b.px, b.py, 1, b.px, b.py, b.r * 2.8);
      gr.addColorStop(0, b.glow);
      gr.addColorStop(1, 'rgba(6,17,26,0)');
      ctx.fillStyle = gr;
      ctx.beginPath(); ctx.arc(b.px, b.py, b.r * 2.8, 0, Math.PI * 2); ctx.fill();

      ctx.fillStyle = b.col;
      ctx.beginPath(); ctx.arc(b.px, b.py, b.r, 0, Math.PI * 2); ctx.fill();
    }

    // Labels for binaries
    const pB1 = proj(0, 0, st.Z1), pB2 = proj(0, 0, st.Z2);
    ctx.font = '600 11px system-ui,sans-serif';
    ctx.textAlign = 'center';
    ctx.fillStyle = '#74c0fc';
    ctx.fillText('Binary A', pB1.px, H - 18);
    ctx.fillStyle = '#f9a8d4';
    ctx.fillText('Binary B', pB2.px, H - 18);

    // Update readouts
    const eng = computeEnergy(st);
    const drift = Math.abs(eng.E - E0) / Math.max(0.01, Math.abs(E0));
    const scaleBar = Math.max(4, eng.K, Math.abs(eng.U), Math.abs(eng.E));
    $('ne-b-k').style.width = Math.min(100, (eng.K / scaleBar) * 100).toFixed(1) + '%';
    $('ne-b-u').style.width = Math.min(100, (Math.abs(eng.U) / scaleBar) * 100).toFixed(1) + '%';
    $('ne-b-e').style.width = Math.min(100, (Math.abs(eng.E) / scaleBar) * 100).toFixed(1) + '%';
    $('ne-v-k').textContent = '+' + eng.K.toFixed(2);
    $('ne-v-u').textContent = eng.U.toFixed(2);
    $('ne-v-e').textContent = eng.E.toFixed(2);

    const aRatio = Math.max(5, Math.min(250, (eng.aAvg / a0Init) * 100));
    $('ne-r-pass').textContent = String(passCount);
    $('ne-r-v').textContent = Math.abs(st.vzs).toFixed(2);
    $('ne-r-a').textContent = aRatio.toFixed(0) + '%';
    $('ne-r-z').textContent = Math.abs(st.Z1 - st.Z2).toFixed(2);
    $('ne-r-drift').textContent = (drift * 100).toFixed(2) + '%';

    hud.innerHTML = 't = <b>' + st.t.toFixed(2) + '</b> · passes <b>' + passCount + '</b> · |v| = <b>' + Math.abs(st.vzs).toFixed(2) + '</b> · E = <b>' + eng.E.toFixed(3) + '</b>';

    // Mission checks
    if (passCount >= 3 && Math.abs(st.vzs) > v0Init * 1.08) {
      markMission('passes', 'Gravity pump');
    }
    if (aRatio < 80 && drift < 0.05) {
      markMission('tighten', 'Tighten the binary');
    }
  }

  function drawClock() {
    ctx.fillStyle = '#06111a';
    ctx.fillRect(0, 0, W, H);

    const r = +elR.value;
    const g = +elG.value;
    const t0 = 1.0;
    const Tstar = t0 / (1 - r);

    const padL = 56, padR = 36, padT = 46, padB = 50;
    const pw = W - padL - padR, ph = H - padT - padB;
    const tMax = Math.max(Tstar * 1.15, 4.0);

    // Axes
    ctx.strokeStyle = 'rgba(120,170,200,0.35)';
    ctx.lineWidth = 1.2;
    ctx.beginPath();
    ctx.moveTo(padL, padT); ctx.lineTo(padL, padT + ph); ctx.lineTo(padL + pw, padT + ph);
    ctx.stroke();

    // Blowup wall at T*
    const xWall = padL + (Tstar / tMax) * pw;
    ctx.save();
    ctx.strokeStyle = '#ff8787';
    ctx.lineWidth = 2;
    ctx.setLineDash([6, 4]);
    ctx.beginPath(); ctx.moveTo(xWall, padT); ctx.lineTo(xWall, padT + ph); ctx.stroke();
    ctx.restore();
    ctx.fillStyle = '#ff8787';
    ctx.font = '700 12px system-ui,sans-serif';
    ctx.textAlign = 'center';
    ctx.fillText('Blowup wall T* = ' + Tstar.toFixed(2), Math.min(W - 70, Math.max(padL + 70, xWall)), padT - 12);

    // Compute bounces up to current clkTime
    let tSum = 0, dtStep = t0, dist = 1.0;
    const pts = [{ t: 0, R: 1.0, n: 0 }];
    let n = 0;
    while (n < 30) {
      const nextT = tSum + dtStep;
      if (nextT > clkTime) break;
      tSum = nextT;
      dtStep *= r;
      dist *= g;
      n++;
      pts.push({ t: tSum, R: dist, n });
    }
    clkBounces = n;
    const maxR = Math.max(10, dist * 1.15);

    // Plot R(t) curve
    ctx.beginPath();
    for (let i = 0; i < pts.length; i++) {
      const x = padL + (pts[i].t / tMax) * pw;
      const y = padT + ph - (Math.log10(pts[i].R) / Math.log10(maxR)) * ph;
      if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
    }
    ctx.strokeStyle = '#63e6be';
    ctx.lineWidth = 2.4;
    ctx.stroke();

    // Plot bounce dots
    for (let i = 0; i < pts.length; i++) {
      const x = padL + (pts[i].t / tMax) * pw;
      const y = padT + ph - (Math.log10(pts[i].R) / Math.log10(maxR)) * ph;
      ctx.fillStyle = '#ffd479';
      ctx.beginPath(); ctx.arc(x, y, 3.6, 0, Math.PI * 2); ctx.fill();
    }

    // Labels
    ctx.fillStyle = '#8fb3c6';
    ctx.font = '12px system-ui,sans-serif';
    ctx.textAlign = 'center';
    ctx.fillText('Elapsed time t  (never crosses T*)', padL + pw * 0.5, H - 16);
    ctx.save();
    ctx.translate(18, padT + ph * 0.5);
    ctx.rotate(-Math.PI / 2);
    ctx.fillText('Distance Rₙ (log scale)', 0, 0);
    ctx.restore();

    $('ne-c-n').textContent = String(n);
    $('ne-c-t').textContent = Math.min(clkTime, Tstar).toFixed(3);
    $('ne-c-tstar').textContent = Tstar.toFixed(3);
    $('ne-c-dist').textContent = dist > 9999 ? dist.toExponential(2) : dist.toFixed(1);
    hud.innerHTML = 'Bounce <b>#' + n + '</b> · t = <b>' + Math.min(clkTime, Tstar).toFixed(3) + '</b> / T* = <b>' + Tstar.toFixed(3) + '</b>';

    // Mission 4 check: 20 bounces finish before t = 3.0
    const t20 = t0 * (1 - Math.pow(r, 20)) / (1 - r);
    if (n >= 20 && t20 < 3.0) {
      markMission('wall', 'Beat the finite clock');
    }
  }

  let lastTs = 0;
  function frame(ts) {
    requestAnimationFrame(frame);
    const dtReal = Math.min(0.05, (ts - (lastTs || ts)) / 1000);
    lastTs = ts;

    if (scene === 'engine') {
      if (running) {
        const simDt = dtReal * (+elSpd.value) * 1.1;
        const sub = 16;
        const h = simDt / sub;
        for (let i = 0; i < sub; i++) {
          const prevSide = st.zs > st.Z1 ? 1 : (st.zs < st.Z2 ? -1 : 0);
          stepVerlet(st, h);
          const curSide = st.zs > st.Z1 ? 1 : (st.zs < st.Z2 ? -1 : 0);
          // Count a pass when shuttle crosses either binary's Z-plane
          if ((prevSide === 0 && curSide !== 0) || (prevSide !== 0 && curSide === 0)) {
            if (curSide !== lastSide && curSide !== 0) {
              passCount++;
              const curV = Math.abs(st.vzs);
              if (curV < lastPassV * 0.90) {
                markMission('brake', 'Break the timing');
              }
              lastPassV = curV;
              lastSide = curSide;
            }
          }
        }
        // Keep trails bounded
        trailS.push([0, 0, st.zs]);
        trail1.push([st.x1, st.y1, st.Z1]);
        trail2.push([st.x2, st.y2, st.Z2]);
        if (trailS.length > 260) { trailS.shift(); trail1.shift(); trail2.shift(); }

        // If shuttle escapes far offscreen, auto-pause gently with note
        if (Math.abs(st.zs) > 45) {
          running = false;
          elPlay.textContent = '▶';
          hud.innerHTML += ' · <b>Escaped!</b>';
        }
      }
      drawEngine();
    } else {
      if (running) {
        const r = +elR.value;
        const Tstar = 1.0 / (1 - r);
        clkTime += dtReal * 0.85;
        if (clkTime > Tstar + 0.9) clkTime = 0;
      }
      drawClock();
    }
  }

  // Controls
  document.querySelectorAll('#ne-scene button').forEach((btn) => {
    btn.addEventListener('click', () => {
      scene = btn.dataset.scene;
      document.querySelectorAll('#ne-scene button').forEach((b) => b.setAttribute('aria-pressed', String(b === btn)));
      cEngine.hidden = scene !== 'engine';
      cClock.hidden = scene !== 'clock';
      clkTime = 0;
    });
  });

  const PRESETS = {
    tuned: { phi: 38, m: 0.06, a: 0.62 },
    missed: { phi: 175, m: 0.08, a: 0.68 },
    tight: { phi: 24, m: 0.05, a: 0.44 }
  };
  document.querySelectorAll('#ne-preset button').forEach((btn) => {
    btn.addEventListener('click', () => {
      const p = PRESETS[btn.dataset.preset];
      if (!p) return;
      document.querySelectorAll('#ne-preset button').forEach((b) => b.setAttribute('aria-pressed', String(b === btn)));
      elPhi.value = p.phi; elM.value = p.m; elA.value = p.a;
      updateOutputs();
      initEngine();
      running = true;
      elPlay.textContent = '❚❚';
    });
  });

  [elPhi, elM, elA].forEach((el) => el.addEventListener('input', () => {
    updateOutputs();
    initEngine();
  }));
  [elSpd, elR, elG].forEach((el) => el.addEventListener('input', () => {
    updateOutputs();
    if (el === elR || el === elG) clkTime = 0;
  }));

  elPlay.addEventListener('click', () => {
    running = !running;
    elPlay.textContent = running ? '❚❚' : '▶';
  });
  elReset.addEventListener('click', () => {
    if (scene === 'engine') initEngine(); else clkTime = 0;
    running = true;
    elPlay.textContent = '❚❚';
  });
  cv.addEventListener('keydown', (e) => {
    if (e.code === 'Space') { e.preventDefault(); elPlay.click(); }
  });

  new ResizeObserver(resize).observe(cv.parentElement);
  resize();
  updateOutputs();
  initEngine();
  requestAnimationFrame(frame);
})();
