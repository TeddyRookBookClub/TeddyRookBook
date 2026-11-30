/* Line-art illustrations, drawn in code. viewBox 480 x 300. Colors come from CSS classes so both themes work. */
(function () {
  const l = (a, b, c, d, k = 'ln') => `<line x1="${a}" y1="${b}" x2="${c}" y2="${d}" class="${k}"/>`;
  const r = (x, y, w, h, k = 'ln fl', rx = 0) => `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${rx}" class="${k}"/>`;
  const c = (x, y, R, k = 'ln fl') => `<circle cx="${x}" cy="${y}" r="${R}" class="${k}"/>`;
  const e = (x, y, a, b, k = 'ln fl') => `<ellipse cx="${x}" cy="${y}" rx="${a}" ry="${b}" class="${k}"/>`;
  const p = (d, k = 'ln') => `<path d="${d}" class="${k}"/>`;
  const t = (x, y, s, a = 'start', k = 'tx') => `<text x="${x}" y="${y}" text-anchor="${a}" class="${k}">${s}</text>`;
  const bolt = (pts) => `<polyline points="${pts}" class="sp"/>`;
  const glow = (x, y, R) => `<circle cx="${x}" cy="${y}" r="${R}" class="gl"/>`;
  const gnd = (x, y) => l(x, y, x, y + 10) + l(x - 12, y + 10, x + 12, y + 10) + l(x - 8, y + 15, x + 8, y + 15) + l(x - 4, y + 20, x + 4, y + 20);
  const arr = (x1, y1, x2, y2, k = 'ar') => {
    const a = Math.atan2(y2 - y1, x2 - x1), s = 9;
    const hx = (d) => (x2 - s * Math.cos(a + d)).toFixed(1), hy = (d) => (y2 - s * Math.sin(a + d)).toFixed(1);
    return l(x1, y1, x2, y2, k) + `<polygon points="${x2},${y2} ${hx(0.45)},${hy(0.45)} ${hx(-0.45)},${hy(-0.45)}" class="${k}f"/>`;
  };
  const sol = (x, y, w, h, n, k = 'cu') => {
    let s = r(x, y, w, h, 'ln fl');
    for (let i = 0; i < n; i++) { const yi = y + h * (i + 0.5) / n; s += p(`M${x} ${yi - 3} q${w / 2} 9 ${w} 0`, k); }
    return s;
  };
  const coilH = (x, y, w, h, n, k = 'cu') => {
    let s = r(x, y, w, h, 'ln fl');
    for (let i = 0; i < n; i++) { const xi = x + w * (i + 0.5) / n; s += p(`M${xi - 3} ${y} q9 ${h / 2} 0 ${h}`, k); }
    return s;
  };
  const man = (x, y, s = 1, arm = '') => `<g transform="translate(${x} ${y}) scale(${s})"><circle cx="0" cy="-62" r="10" class="ln face"/><path d="M-10 -50 h20 l4 44 h-28 z" class="ln ink"/><path d="M-6 -6 l-3 34 M6 -6 l3 34" class="ln"/>${arm}</g>`;
  const waves = (x, y, n, dir = 1, k = 'wv') => { let s = ''; for (let i = 1; i <= n; i++) s += p(`M${x + dir * 12 * i} ${y - 9 * i} q${dir * 9 * i} ${9 * i} 0 ${18 * i}`, k); return s; };
  const rays = (x, y, r1, r2, n, k = 'sp2') => { let s = ''; for (let i = 0; i < n; i++) { const a = 2 * Math.PI * i / n; s += l((x + r1 * Math.cos(a)).toFixed(1), (y + r1 * Math.sin(a)).toFixed(1), (x + r2 * Math.cos(a)).toFixed(1), (y + r2 * Math.sin(a)).toFixed(1), k); } return s; };
  const tesla = (x, y) => r(x - 34, y - 14, 68, 14, 'ln cuf') + e(x, y - 16, 40, 7, 'cu') + e(x, y - 23, 40, 7, 'cu') + sol(x - 13, y - 120, 26, 100, 14) + e(x, y - 126, 34, 11, 'ln fl');
  const sine = (x, y, w, a, n, k = 'cu') => { let d = `M${x} ${y}`; const s = w / (n * 2); for (let i = 0; i < n * 2; i++) d += ` q${s / 2} ${i % 2 ? a : -a} ${s} 0`; return p(d, k); };

  const A = {};
  A.park = () => l(0, 205, 480, 205) + p('M300 205 a55 55 0 0 1 110 0', 'ln sun') + rays(355, 205, 64, 82, 16, 'sp2').replace(/<line[^>]*y2="2[1-9]\d[^>]*>/g, '') +
    c(130, 140, 62) + [[118, 66], [118, 190], [56, 128], [180, 128]].map(q => r(q[0], q[1], 24, 24, 'ln cuf')).join('') + c(130, 140, 22, 'ln fl') +
    p('M96 118 a42 42 0 0 1 68 0', 'ar') + arr(160, 112, 166, 122) + p('M164 162 a42 42 0 0 1 -68 0', 'ar') + arr(100, 168, 94, 158) +
    l(228, 250, 262, 196) + p('M40 262 q46 -16 92 0 t92 0', 'ln thin') + t(300, 262, 'sunset, February 1882');
  A.arc = () => e(240, 150, 86, 110) + sol(222, 22, 36, 60, 7) + r(232, 82, 16, 56, 'ln ink') + r(232, 168, 16, 70, 'ln ink') + glow(240, 153, 34) + glow(240, 153, 18) +
    bolt('236,140 244,150 236,158 244,166') + rays(240, 153, 40, 62, 12) + r(206, 238, 68, 16, 'ln cuf') + l(240, 0, 240, 22) + arr(330, 110, 268, 150, 'ar') + t(336, 106, 'arc') + arr(330, 52, 262, 52, 'ar') + t(336, 56, 'feed magnet');
  A.thermo = () => p('M120 60 h120 a50 50 0 0 1 0 100 h-120 v-30 h115 a20 20 0 0 0 0 -40 h-115 z', 'ln cuf') + t(128, 82, 'N', 'start', 'tx inv') + t(128, 152, 'S', 'start', 'tx inv') +
    r(70, 70, 22, 80, 'ln ink') + c(81, 180, 6) + l(81, 150, 81, 174) + p('M40 110 l8 -6 l8 12 l8 -12 l8 12 l-2 0', 'ln') + l(20, 110, 40, 110) + l(20, 90, 20, 130) +
    p('M70 250 q11 -40 11 -60 q11 20 11 60 z', 'ln flame') + p('M76 250 q5 -18 5 -28 q5 10 5 28 z', 'ln sun') + r(60, 250, 42, 12, 'ln fl') +
    t(270, 220, 'hot iron lets go,') + t(270, 238, 'cool iron is pulled back') + arr(60, 40, 100, 40) + arr(100, 52, 60, 52) + t(112, 50, 'back and forth');
  A.motor = () => c(170, 150, 118) + c(170, 150, 84) + [[150, 36], [150, 240], [56, 138], [244, 138]].map((q, i) => r(q[0], q[1], i < 2 ? 40 : 28, i < 2 ? 26 : 40, 'ln cuf')).join('') +
    c(170, 150, 50) + c(170, 150, 7, 'ln ink') + [0, 1, 2, 3, 4, 5].map(i => { const a = i * Math.PI / 3; return l(170 + 14 * Math.cos(a), 150 + 14 * Math.sin(a), 170 + 46 * Math.cos(a), 150 + 46 * Math.sin(a), 'cu'); }).join('') +
    p('M120 96 a72 72 0 0 1 100 0', 'ar') + arr(214, 90, 222, 98) + sine(320, 80, 140, 26, 2, 'cu') + sine(355, 150, 105, 26, 1.5, 'sp') + t(320, 40, 'phase A') + t(320, 196, 'phase B, a quarter') + t(320, 214, 'cycle later');
  A.egg = () => e(240, 218, 190, 40) + e(240, 210, 150, 28, 'ln') + [80, 150, 310, 380].map(x => coilH(x - 14, 236, 28, 30, 4)).join('') + glow(240, 150, 70) +
    `<g transform="rotate(8 240 150)">` + p('M240 76 C272 76 290 140 282 176 C274 206 206 206 198 176 C190 140 208 76 240 76 Z', 'ln cuf') + `</g>` +
    p('M176 120 a70 22 0 0 1 128 0', 'ar') + arr(298, 112, 306, 122) + p('M304 196 a70 22 0 0 1 -128 0', 'ar') + arr(182, 204, 174, 194) + c(118, 196, 8, 'ln cuf') + c(366, 190, 8, 'ln cuf');
  A.niagara = () => p('M0 40 h90 v190 h-90', 'ln fl') + [14, 30, 46, 62, 78].map(x => l(x, 46, x, 226, 'wt')).join('') + p('M0 230 q30 -14 60 0 t60 0', 'wt') +
    r(100, 150, 90, 80) + c(145, 190, 26, 'ln cuf') + c(145, 190, 6, 'ln ink') + p('M100 150 l45 -30 l45 30', 'ln fl') +
    [230, 310].map(x => p(`M${x} 230 l14 -130 l14 130 M${x - 6} 118 h40 M${x - 2} 140 h32`, 'ln')).join('') + p('M190 120 q40 14 54 -2 q40 22 80 0 q40 22 70 14', 'cu') +
    [394, 420, 446].map((x, i) => r(x, 150 - i * 22, 24, 80 + i * 22) + [0, 1, 2].map(j => r(x + 7, 160 - i * 22 + j * 22, 10, 10, 'ln lit')).join('')).join('') + l(0, 230, 480, 230) +
    t(100, 256, '5,000 hp, 25 Hz') + t(252, 256, '11,000 V, 25 miles') + t(404, 256, 'Buffalo');
  A.unipolar = () => r(60, 40, 60, 220, 'ln cuf') + r(250, 40, 60, 220, 'ln cuf') + t(90, 156, 'N', 'middle', 'tx inv') + t(280, 156, 'S', 'middle', 'tx inv') +
    e(185, 150, 26, 96, 'ln fl') + e(185, 150, 6, 20, 'ln ink') + l(120, 150, 250, 150, 'ln thin') + l(185, 150, 380, 150) + r(360, 142, 50, 16, 'ln fl') +
    p('M196 62 q90 -50 224 -24 v20', 'cu') + p('M398 142 q10 -10 14 -22', 'cu') + c(420, 80, 22) + l(420, 80, 432, 66, 'ar') + t(404, 196, 'steady current', 'middle') +
    p('M150 52 a40 20 0 0 1 70 0', 'ar') + arr(214, 46, 222, 56) + t(330, 230, 'emf = B w R^2 / 2');
  A.alternator = () => { let s = c(150, 150, 110) + c(150, 150, 14, 'ln ink'); for (let i = 0; i < 40; i++) { const a = i * Math.PI / 20; s += l((150 + 96 * Math.cos(a)).toFixed(1), (150 + 96 * Math.sin(a)).toFixed(1), (150 + 110 * Math.cos(a)).toFixed(1), (150 + 110 * Math.sin(a)).toFixed(1), i % 2 ? 'cu' : 'ln'); }
    return s + c(150, 150, 88, 'ln') + p('M90 88 a86 86 0 0 1 120 0', 'ar') + arr(204, 82, 212, 92) + sine(290, 90, 170, 22, 2, 'ln thin') + t(290, 130, '60 cycles a second') + sine(290, 200, 170, 22, 14, 'sp') + t(290, 240, '10,000 and more'); };
  A.coil = () => tesla(240, 270) + bolt('206,146 160,128 172,112 120,96 132,80 84,60') + bolt('274,146 322,126 310,110 364,92 352,74 404,58') + bolt('240,132 228,104 250,92 236,62 256,48 244,18') +
    bolt('208,150 150,160 162,176 104,186') + bolt('272,150 330,162 318,178 380,190') + glow(240, 142, 60) + r(60, 232, 60, 38) + sol(72, 240, 36, 22, 3) + r(360, 232, 60, 38) + l(378, 240, 378, 262) + l(388, 240, 388, 262) + l(398, 250, 402, 250, 'sp') +
    p('M120 260 h86', 'cu') + p('M274 260 h86', 'cu') + t(90, 290, 'supply', 'middle') + t(390, 290, 'capacitor, gap', 'middle');
  A.bifilar = () => { let a = 'M240 150', b = 'M240 150'; for (let i = 0; i < 132; i++) { const th = i * Math.PI / 12, R = 10 + i * 0.87; a += ` L${(240 + R * Math.cos(th)).toFixed(1)} ${(150 + R * Math.sin(th)).toFixed(1)}`; b += ` L${(240 + R * Math.cos(th + Math.PI)).toFixed(1)} ${(150 + R * Math.sin(th + Math.PI)).toFixed(1)}`; }
    return glow(240, 150, 128) + p(a, 'cu') + p(b, 'sp') + c(240, 150, 5, 'ln ink') + t(20, 40, 'wire 1') + l(74, 36, 104, 36, 'cu') + t(20, 62, 'wire 2') + l(74, 58, 104, 58, 'sp') + t(360, 268, 'neighbors half the') + t(360, 286, 'voltage apart'); };
  A.lamps = () => r(40, 30, 16, 240, 'ln cuf') + r(424, 30, 16, 240, 'ln cuf') + [100, 160, 320, 380].map(x => p(`M${x} 50 q18 100 0 200`, 'wv')).join('') + man(230, 238, 1.8, '<path d="M10 -44 l26 -14" class="ln"/>') +
    glow(292, 92, 54) + r(282, 44, 20, 96, 'ln lit', 10) + rays(292, 92, 58, 76, 10) + tesla(120, 288);
  A.button = () => c(240, 130, 104) + glow(240, 130, 56) + glow(240, 130, 30) + c(240, 130, 12, 'ln lit') + l(240, 142, 240, 232) + r(232, 180, 16, 52, 'ln fl') + r(214, 232, 52, 34, 'ln cuf') + rays(240, 130, 36, 60, 14) +
    l(240, 266, 240, 296, 'cu') + t(370, 60, 'one wire in') + t(370, 78, 'good vacuum') + arr(366, 100, 258, 126) + t(40, 250, 'carbon button');
  A.body = () => tesla(90, 270) + bolt('110,146 150,138 144,150 196,140') + man(240, 236, 1.9, '<path d="M-10 -44 l-22 -8" class="ln"/><path d="M10 -44 l24 -12" class="ln"/>') + p('M190 150 q50 -40 100 -8', 'wv') +
    glow(300, 104, 40) + c(300, 104, 20, 'ln lit') + r(292, 122, 16, 14, 'ln cuf') + rays(300, 104, 26, 44, 10) + r(196, 289, 90, 8, 'ln fl') + t(300, 296, 'insulated platform') + t(350, 200, 'no shock felt,') + t(350, 218, 'still dangerous');
  A.photo = () => r(60, 110, 90, 70) + c(150, 145, 22) + c(150, 145, 10, 'ln ink') + p('M80 180 l-24 90 M130 180 l24 90 M105 180 v90', 'ln') + glow(300, 80, 60) + c(300, 80, 26, 'ln lit') + r(290, 104, 20, 18, 'ln cuf') + rays(300, 80, 34, 54, 12) +
    man(390, 236, 1.8) + c(240, 230, 34) + l(240, 230, 240, 206) + l(240, 230, 258, 240) + t(240, 286, '8 minutes', 'middle');
  A.oscillator = () => r(110, 110, 200, 80) + r(180, 120, 60, 60, 'ln cuf') + l(240, 150, 370, 150) + l(50, 150, 180, 150) + r(110, 110, 44, 80, 'ln wtf') + r(266, 110, 44, 80, 'ln wtf') + arr(150, 90, 200, 90) + arr(270, 90, 220, 90) +
    sol(350, 118, 34, 64, 7) + p('M340 104 h54 v-30 h-54 z', 'ln cuf') + p('M340 196 h54 v30 h-54 z', 'ln cuf') + t(367, 94, 'N', 'middle', 'tx inv') + t(367, 216, 'S', 'middle', 'tx inv') + sine(80, 256, 300, 16, 6, 'sp') + t(132, 216, 'air spring') + t(60, 60, 'one moving part');
  A.quake = () => r(250, 40, 170, 220) + [0, 1, 2].map(i => [0, 1, 2].map(j => r(270 + i * 50, 60 + j * 62, 30, 40, 'ln lit')).join('')).join('') + r(190, 100, 20, 160, 'ln cuf') + r(140, 160, 54, 34, 'ln fl', 6) + r(126, 170, 16, 12, 'ln ink') +
    [226, 436, 452].map(x => p(`M${x} 60 l8 20 l-8 20 l8 20 l-8 20 l8 20 l-8 20 l8 20 l-8 20`, 'ar')).join('') + man(70, 217, 1.6) + l(0, 262, 480, 262) + `<text x="96" y="100" class="big">?</text>` + t(20, 26, 'told in 1935. No record from 1898.');
  A.xray = () => e(240, 56, 70, 34) + r(228, 12, 24, 14, 'ln ink') + l(240, 26, 240, 54) + c(240, 56, 6, 'ln cuf') + glow(240, 60, 44) + [176, 208, 240, 272, 304].map(x => l(240, 90, x, 196, 'wv')).join('') +
    r(150, 196, 180, 84, 'ln plate') + [0, 1, 2, 3, 4].map(i => l(206 + 14 * i, 270, 190 + 22 * i, [232, 216, 212, 218, 240][i], 'bone')).join('') + r(200, 256, 70, 18, 'bone2', 6) + t(338, 216, 'photographic plate') + t(330, 50, 'single-electrode') + t(330, 68, 'tube') + t(30, 150, 'bone stops more') + t(30, 168, 'rays than flesh');
  A.ozone = () => r(60, 90, 220, 120) + [100, 140, 180, 220].map((x, i) => r(x, 100, 8, 100, 'ln cuf') + (i < 3 ? bolt(`${x + 8},${120 + i * 20} ${x + 20},${126 + i * 20} ${x + 26},${118 + i * 20} ${x + 40},${124 + i * 20}`) + bolt(`${x + 8},${170 - i * 10} ${x + 22},${164 - i * 10} ${x + 28},${174 - i * 10} ${x + 40},${168 - i * 10}`) : '')).join('') +
    c(30, 150, 22) + p('M30 150 l0 -18 M30 150 l16 9 M30 150 l-16 9', 'ln') + arr(8, 200, 52, 200) + arr(290, 150, 350, 150) +
    [[380, 110], [420, 150], [384, 196]].map(q => c(q[0], q[1], 9, 'ln lit') + c(q[0] + 15, q[1] + 4, 9, 'ln lit') + c(q[0] + 7, q[1] - 12, 9, 'ln lit')).join('') + t(400, 250, 'ozone, O3', 'middle') + t(24, 250, 'air in') + t(170, 70, 'discharge between plates', 'middle');
  A.plan1893 = () => l(0, 250, 480, 250) + l(90, 250, 90, 70) + e(90, 62, 44, 10, 'ln cuf') + sol(76, 150, 28, 70, 8) + gnd(90, 250) + waves(140, 110, 5, 1) + l(390, 250, 390, 70) + e(390, 62, 44, 10, 'ln cuf') + sol(376, 150, 28, 70, 8) + gnd(390, 250) + waves(340, 110, 5, -1) +
    glow(430, 180, 28) + c(430, 180, 12, 'ln lit') + l(404, 180, 418, 180, 'cu') + t(90, 36, 'send', 'middle') + t(390, 36, 'receive', 'middle') + t(240, 36, 'both tuned to one frequency', 'middle') + p('M120 266 q120 30 240 0', 'wv') + t(240, 296, 'earth', 'middle');
  A.four = () => [[70, 1], [170, 2], [300, 3], [400, 4]].map(q => c(q[0], 150, 40) + sol(q[0] - 12, 120, 24, 60, 6) + t(q[0], 272, 'circuit ' + q[1], 'middle')).join('') + [112, 342].map(x => p(`M${x} 138 q8 12 16 0 M${x} 162 q8 -12 16 0`, 'sp')).join('') +
    l(170, 110, 170, 50) + e(170, 44, 30, 8, 'ln cuf') + l(300, 110, 300, 50) + e(300, 44, 30, 8, 'ln cuf') + waves(196, 70, 2, 1) + waves(274, 70, 2, -1) + gnd(170, 190 + 44) + gnd(300, 190 + 44) + l(170, 190, 170, 234) + l(300, 190, 300, 234) +
    bolt('34,150 40,143 46,157 52,150') + c(426, 150, 7, 'ln lit') + t(120, 294, 'transmitter', 'middle') + t(350, 294, 'receiver', 'middle');
  A.boat = () => r(0, 200, 480, 100, 'wtf') + [[20, 240], [150, 270], [330, 250], [400, 282]].map(q => p(`M${q[0]} ${q[1]} q14 -10 28 0 t28 0`, 'wt')).join('') + p('M130 186 h200 l-28 40 h-144 z', 'ln cuf') + r(200, 160, 60, 26) + l(230, 160, 230, 84) + c(230, 78, 7, 'ln lit') +
    glow(150, 178, 14) + c(150, 178, 5, 'ln lit') + glow(310, 178, 14) + c(310, 178, 5, 'ln lit') + r(390, 120, 70, 60) + l(408, 120, 398, 96) + l(442, 120, 452, 96) + c(398, 94, 4, 'ln ink') + c(452, 94, 4, 'ln ink') + waves(376, 110, 4, -1) + t(425, 196, 'control box', 'middle') + t(230, 60, 'aerial', 'middle');
  A.andlock = () => [[70, 90, 'A'], [70, 210, 'B']].map(q => c(q[0], q[1], 34) + sol(q[0] - 10, q[1] - 24, 20, 48, 5) + t(q[0], q[1] - 44, 'signal ' + q[2], 'middle') + l(q[0] + 34, q[1], 190, q[1], 'cu')).join('') +
    p('M190 60 h50 a90 90 0 0 1 0 180 h-50 z', 'ln fl') + t(240, 156, 'AND', 'middle', 'tx big2') + l(330, 150, 390, 150, 'cu') + glow(420, 150, 40) + c(420, 150, 22, 'ln lit') + rays(420, 150, 28, 46, 10) + t(420, 220, 'acts only if', 'middle') + t(420, 238, 'both arrive', 'middle') + waves(14, 90, 2, 1) + waves(14, 210, 2, 1);
  A.magnifier = () => p('M0 250 l90 -120 l60 70 l80 -130 l100 150 l60 -60 l90 90 z', 'ln mtn') + r(170, 190, 150, 70) + p('M160 190 l85 -40 l85 40 z', 'ln cuf') + l(245, 150, 245, 58) + glow(245, 48, 30) + c(245, 48, 10, 'ln cuf') +
    bolt('236,46 190,52 200,68 140,80 152,98 96,110') + bolt('254,46 300,36 292,58 352,62 342,82 404,90') + bolt('245,38 236,22 250,16 242,4') + l(0, 260, 480, 260) + t(245, 284, '142-foot mast, coil about 50 feet across', 'middle') + r(196, 214, 30, 46, 'ln lit') + r(262, 214, 30, 26, 'ln lit');
  A.storm = () => p('M300 40 a34 34 0 0 1 60 -14 a40 40 0 0 1 76 14 a26 26 0 0 1 -6 52 h-120 a28 28 0 0 1 -10 -52 z', 'ln mtn') + bolt('360,92 344,128 366,134 346,178') + l(0, 220, 480, 220) + sine(20, 220, 440, 26, 4, 'sp') +
    [75, 185, 295, 405].map(x => c(x, 220, 5, 'ln ink')).join('') + r(40, 150, 60, 44) + l(70, 150, 70, 104) + e(70, 98, 22, 6, 'ln cuf') + c(70, 172, 12) + l(70, 172, 78, 164, 'ar') + gnd(70, 194) + t(20, 276, 'strong, weak, strong, weak as the storm moves off') + arr(300, 150, 250, 150);
  A.fireball = () => tesla(120, 270) + bolt('150,146 200,130 190,116 244,100') + bolt('150,150 210,160 200,176 260,180') + [[290, 90, 18], [330, 170, 14], [400, 120, 22], [380, 220, 10]].map(q => glow(q[0], q[1], q[2] * 2.2) + glow(q[0], q[1], q[2] * 1.5) + c(q[0], q[1], q[2], 'ln lit')).join('') +
    p('M300 110 q20 20 14 46', 'wv') + p('M350 150 q30 -6 34 -20', 'wv') + t(196, 284, 'seen, described, never photographed');
  A.mars = () => [[40, 40, 2], [110, 90, 3], [200, 30, 2], [260, 80, 2], [330, 40, 3], [450, 110, 2], [60, 140, 2], [300, 130, 2]].map(q => c(q[0], q[1], q[2], 'star')).join('') + c(400, 60, 30, 'ln mars') + p('M376 52 q24 10 48 -4', 'ln') +
    l(0, 250, 480, 250) + r(90, 196, 110, 54) + r(108, 170, 44, 26) + l(180, 196, 180, 110) + e(180, 104, 20, 6, 'ln cuf') + man(260, 208, 1.5) + p('M249 108 a11 11 0 0 1 22 0', 'sp') + p('M200 120 q80 -50 170 -50', 'wv') +
    [[110, 1], [150, 2], [206, 3]].map(q => { let s = ''; for (let i = 0; i < q[1]; i++) s += r(q[0] + i * 12, 272, 7, 14, 'ln lit'); return s; }).join('') + t(280, 286, 'one ... two ... three');
  A.cold = () => p('M70 70 h140 v150 a70 30 0 0 1 -140 0 z', 'ln fl') + r(78, 150, 124, 76, 'wtf') + e(140, 196, 44, 12, 'cu') + e(140, 184, 44, 12, 'cu') + e(140, 172, 44, 12, 'cu') + [[90, 56], [140, 46], [190, 56]].map(q => p(`M${q[0]} ${q[1]} q6 -10 0 -20 q-6 -10 0 -20`, 'wv')).join('') +
    t(140, 276, 'coil in liquid air', 'middle') + l(270, 240, 460, 240) + l(270, 240, 270, 60) + p('M276 232 q70 -6 84 -60 q10 -40 16 0 q14 54 78 60', 'ln thin') + p('M276 236 q76 -2 84 -150 q4 -40 8 -40 q4 0 8 40 q8 148 78 150', 'sp') + t(372, 262, 'frequency', 'middle') + t(384, 80, 'cold: sharp') + t(404, 204, 'warm: dull');
  A.tower = () => l(0, 260, 480, 260) + r(40, 200, 130, 60) + r(96, 170, 16, 30) + [56, 86, 116, 142].map(x => r(x, 220, 14, 22, 'ln lit')).join('') + p('M270 260 l40 -160 h40 l40 160', 'ln') +
    [[280, 220, 380, 220], [290, 180, 370, 180], [300, 140, 360, 140], [280, 220, 370, 180], [380, 220, 290, 180], [290, 180, 360, 140], [370, 180, 300, 140]].map(q => l(q[0], q[1], q[2], q[3], 'ln thin')).join('') +
    p('M260 100 a70 46 0 0 1 140 0 z', 'ln cuf') + l(330, 260, 330, 296, 'cu') + p('M330 290 l-30 8 M330 290 l30 8', 'cu') + p('M236 80 a94 50 0 0 1 188 0', 'wv') + p('M216 66 a114 60 0 0 1 228 0', 'wv') + t(440, 200, '187 ft', 'middle') + l(440, 108, 440, 186, 'ln thin') + l(440, 206, 440, 258, 'ln thin');
  A.radiant = () => c(60, 50, 26, 'ln sun') + rays(60, 50, 32, 46, 12) + [[96, 70, 250, 96], [100, 90, 250, 110], [90, 104, 250, 126]].map(q => arr(q[0], q[1], q[2], q[3], 'wv2')).join('') + r(250, 80, 12, 70, 'ln cuf') + l(256, 150, 256, 196) +
    l(236, 196, 276, 196, 'ln thick') + l(236, 208, 276, 208, 'ln thick') + l(256, 208, 256, 250) + gnd(256, 250) + l(256, 110, 256, 110) + p('M276 196 h70 v30', 'cu') + c(346, 240, 14) + p('M276 208 h20 v46 h36', 'cu') + t(300, 96, 'insulated plate,') + t(300, 114, 'held high') + t(300, 190, 'capacitor fills slowly') + t(366, 262, 'relay');
  A.turbine = () => [116, 92, 68, 44].map((R, i) => c(170, 150, R, i % 2 ? 'ln fl2' : 'ln fl')).join('') + c(170, 150, 14, 'ln ink') + r(20, 34, 110, 26, 'ln cuf') + p('M130 47 C300 30 330 190 190 232 C100 250 90 150 150 122 C190 108 206 150 176 160', 'wv2') + arr(182, 157, 172, 161, 'ar') +
    [360, 376, 392, 408, 424].map(x => r(x, 80, 8, 140, 'ln fl')).join('') + l(340, 150, 452, 150, 'ln thick') + t(396, 248, 'side view:', 'middle') + t(396, 266, 'smooth discs', 'middle') + t(24, 26, 'steam in at the rim') + t(170, 290, 'out at the center', 'middle');
  A.valve = () => { const cell = (x, y, f) => p(`M${x} ${y} l44 ${f * 0} M${x + 6} ${y} q14 ${f * -44} 40 ${f * -30} q10 ${f * 8} -6 ${f * 30}`, 'ln');
    let s = r(20, 126, 440, 48, 'ln fl'); for (let i = 0; i < 4; i++) { s += p(`M${50 + i * 100} 126 q10 -60 60 -50 q24 10 -6 50`, 'ln fl') + p(`M${100 + i * 100} 174 q10 60 60 50 q24 -10 -6 -50`, 'ln fl'); }
    return s + arr(30, 150, 440, 150, 'ar') + t(240, 30, 'easy way: straight through', 'middle') + [0, 1, 2, 3].map(i => p(`M${118 + i * 100} 142 q-8 -52 -50 -42 q-22 8 -10 34`, 'wv2') + arr(60 + i * 100, 132, 64 + i * 100, 142, 'wv2')).join('') + t(240, 284, 'hard way: each loop turns flow back on itself', 'middle'); };
  A.meters = () => p('M60 220 a110 110 0 0 1 220 0', 'ln fl') + [0, 1, 2, 3, 4, 5, 6].map(i => { const a = Math.PI + i * Math.PI / 6; return l(170 + 96 * Math.cos(a), 220 + 96 * Math.sin(a), 170 + 108 * Math.cos(a), 220 + 108 * Math.sin(a)) + t((170 + 80 * Math.cos(a)).toFixed(0), (214 + 80 * Math.sin(a)).toFixed(0), String(i * 10), 'middle'); }).join('') +
    arr(170, 220, 226, 150, 'ar') + c(170, 220, 8, 'ln ink') + l(60, 220, 280, 220) + p('M340 90 h100 v90 h-100 z', 'ln fl') + p('M352 104 h76 v76', 'cu') + p('M352 104 v76', 'cu') + p('M364 116 h52 v64', 'sp') + p('M364 116 v64', 'sp') + l(390, 180, 390, 230) + l(390, 90, 390, 50) +
    p('M374 44 a16 8 0 0 1 32 0', 'ar') + t(390, 256, 'spinning cup drags', 'middle') + t(390, 274, 'the inner cup by air', 'middle');
  A.vtol = () => `<g transform="rotate(-18 150 170)" class="dash">` + r(90, 120, 120, 14) + r(90, 200, 120, 14) + l(100, 134, 100, 200) + l(200, 134, 200, 200) + r(136, 150, 28, 36) + l(150, 120, 150, 96) + e(150, 92, 70, 8) + `</g>` + arr(150, 250, 150, 214, 'ar') + t(150, 276, '1. rise', 'middle') +
    `<g transform="rotate(-80 370 130)" class="dash">` + r(310, 80, 120, 14) + r(310, 160, 120, 14) + l(320, 94, 320, 160) + l(420, 94, 420, 160) + r(356, 110, 28, 36) + l(370, 80, 370, 56) + e(370, 52, 70, 8) + `</g>` + arr(250, 130, 290, 130, 'ar') + t(370, 276, '2. tip over and fly', 'middle') + t(240, 30, 'drawn, never built', 'middle');
  A.subray = () => r(0, 110, 480, 190, 'wtf') + p('M0 110 q20 -10 40 0 t40 0 t40 0 t40 0 t40 0 t40 0 t40 0 t40 0 t40 0 t40 0 t40 0 t40 0', 'wt') + p('M40 96 h130 l-18 26 h-96 z', 'ln cuf') + r(84, 70, 40, 26) + l(104, 70, 104, 40) +
    `<g class="dash">` + e(330, 220, 80, 20) + r(318, 190, 20, 14) + `</g>` + arr(150, 122, 270, 204, 'wv2') + arr(262, 214, 160, 136, 'ar') + r(18, 30, 50, 40, 'ln lit') + t(43, 22, 'screen', 'middle') + t(330, 268, 'hidden hull', 'middle') + t(300, 60, 'right idea,') + t(300, 78, 'wrong medium: sea water') + t(300, 96, 'swallows radio waves');
  A.teleforce = () => l(0, 260, 480, 260) + `<g class="dash">` + p('M80 260 l24 -120 h32 l24 120', 'ln') + c(120, 116, 30) + p('M146 104 l60 -22 l6 14 l-60 24 z', 'ln') + `</g>` + p('M210 86 L450 6', 'sp') + p('M210 90 L456 20', 'wv2') +
    p('M380 60 l24 -8 l8 6 l20 -2 l-6 10 l-40 6 z', 'ln fl') + t(250, 150, 'open-ended vacuum tube,') + t(250, 168, 'millions of volts,') + t(250, 186, 'a stream of tiny particles') + t(120, 286, 'a proposal: nothing built', 'middle');

  window.TCart = (id, label) => `<svg viewBox="0 0 480 300" class="art" role="img" aria-label="${label}">${(A[id] || (() => ''))()}</svg>`;
})();
