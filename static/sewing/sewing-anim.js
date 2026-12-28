/* Interactive step-by-step animated stitch trainer for Sewing & Knitting.
   Replaces flat static SVGs on hand-technique guides with a smooth HTML5 Canvas
   trainer featuring Play/Pause, Step 1–4 scrubber, 0.5x Slow mode, and
   English/Continental yarn-hold toggle on knitting stitches. */
(function (root) {
  'use strict';
  var D = root.document;
  var host = D.getElementById('os-skill');
  if (!host) return;
  var skill = host.dataset.skill || '';
  var diagSec = host.querySelector('.sw-diag');
  if (!diagSec) return;

  function lerp(a, b, t) { return a + (b - a) * t; }
  function ease(t) { return t < 0.5 ? 2 * t * t : 1 - Math.pow(-2 * t + 2, 2) / 2; }
  function clamp(v, lo, hi) { return v < lo ? lo : v > hi ? hi : v; }

  function colors() {
    var dark = D.documentElement.getAttribute('data-theme') === 'dark';
    return dark ? {
      bg: '#141c17', card: '#1a251f', grid: '#26362d', ink: '#e8eee9', muted: '#9cb2a4',
      leftNeedle: '#d4a36a', leftNeedleHi: '#f0c994', rightNeedle: '#c4ccd2', rightNeedleHi: '#eef3f7',
      frontLeg: '#5fd49a', backLeg: '#5c7568', yarn: '#e8b954', yarnAlt: '#5fd49a',
      arrow: '#ffcf6e', fabric: '#24362c', fabric2: '#2e473a', fabricEdge: '#60856f',
      skin: '#c79b73', metal: '#d2dae0'
    } : {
      bg: '#fbfaf6', card: '#ffffff', grid: '#e6e3d8', ink: '#1c241f', muted: '#56645b',
      leftNeedle: '#b57b3c', leftNeedleHi: '#dfb078', rightNeedle: '#6e7780', rightNeedleHi: '#aeb7c0',
      frontLeg: '#006b3c', backLeg: '#8da397', yarn: '#c77d12', yarnAlt: '#006b3c',
      arrow: '#c44b19', fabric: '#e4eee7', fabric2: '#cfe0d5', fabricEdge: '#7fa38c',
      skin: '#e7be96', metal: '#6a747e'
    };
  }

  function drawNeedle(ctx, x1, y1, x2, y2, w, col, hi) {
    ctx.save();
    ctx.lineCap = 'round';
    ctx.strokeStyle = 'rgba(0,0,0,0.16)';
    ctx.lineWidth = w + 2;
    ctx.beginPath(); ctx.moveTo(x1, y1 + 3); ctx.lineTo(x2, y2 + 3); ctx.stroke();
    ctx.strokeStyle = col;
    ctx.lineWidth = w;
    ctx.beginPath(); ctx.moveTo(x1, y1); ctx.lineTo(x2, y2); ctx.stroke();
    ctx.strokeStyle = hi;
    ctx.lineWidth = Math.max(1.5, w * 0.28);
    ctx.beginPath(); ctx.moveTo(x1, y1 - w * 0.22); ctx.lineTo(x2, y2 - w * 0.22); ctx.stroke();
    // Pointed tip at (x2, y2)
    var ang = Math.atan2(y2 - y1, x2 - x1);
    var tip = w * 1.45;
    ctx.fillStyle = col;
    ctx.beginPath();
    ctx.moveTo(x2 + Math.cos(ang) * tip, y2 + Math.sin(ang) * tip);
    ctx.lineTo(x2 + Math.cos(ang + 1.57) * (w * 0.5), y2 + Math.sin(ang + 1.57) * (w * 0.5));
    ctx.lineTo(x2 + Math.cos(ang - 1.57) * (w * 0.5), y2 + Math.sin(ang - 1.57) * (w * 0.5));
    ctx.closePath(); ctx.fill();
    ctx.restore();
  }

  function drawArrow(ctx, x1, y1, cx, cy, x2, y2, col) {
    ctx.save();
    ctx.strokeStyle = col; ctx.fillStyle = col;
    ctx.lineWidth = 2.6; ctx.lineCap = 'round';
    ctx.setLineDash([5, 4]);
    ctx.beginPath(); ctx.moveTo(x1, y1); ctx.quadraticCurveTo(cx, cy, x2, y2); ctx.stroke();
    ctx.setLineDash([]);
    var ang = Math.atan2(y2 - cy, x2 - cx);
    ctx.beginPath();
    ctx.moveTo(x2, y2);
    ctx.lineTo(x2 - 9 * Math.cos(ang - 0.48), y2 - 9 * Math.sin(ang - 0.48));
    ctx.lineTo(x2 - 9 * Math.cos(ang + 0.48), y2 - 9 * Math.sin(ang + 0.48));
    ctx.closePath(); ctx.fill();
    ctx.restore();
  }

  function drawYarn(ctx, pts, col, w, dashed) {
    if (pts.length < 2) return;
    ctx.save();
    ctx.strokeStyle = col; ctx.lineWidth = w || 5;
    ctx.lineCap = 'round'; ctx.lineJoin = 'round';
    if (dashed) ctx.setLineDash([6, 5]);
    ctx.beginPath();
    ctx.moveTo(pts[0][0], pts[0][1]);
    for (var i = 1; i < pts.length; i++) {
      if (pts[i].length === 4) ctx.quadraticCurveTo(pts[i][0], pts[i][1], pts[i][2], pts[i][3]);
      else ctx.lineTo(pts[i][0], pts[i][1]);
    }
    ctx.stroke();
    ctx.restore();
  }

  function drawStitchLoop(ctx, x, y, rx, ry, backCol, frontCol, lw) {
    // Back leg (drawn first so needle sits in front of it)
    ctx.save();
    ctx.strokeStyle = backCol; ctx.lineWidth = lw || 4.5; ctx.lineCap = 'round';
    ctx.beginPath(); ctx.ellipse(x, y, rx, ry, 0, Math.PI * 1.1, Math.PI * 2.15); ctx.stroke();
    ctx.restore();
    return function drawFront() {
      ctx.save();
      ctx.strokeStyle = frontCol; ctx.lineWidth = (lw || 4.5) + 0.6; ctx.lineCap = 'round';
      ctx.beginPath(); ctx.ellipse(x, y, rx, ry, 0, Math.PI * 0.1, Math.PI * 1.15); ctx.stroke();
      ctx.restore();
    };
  }

  // ---------- SCENE DEFINITIONS ----------
  var SCENES = {
    'knit-stitch': {
      hasStyle: true,
      legend: [['leftNeedle', 'Left needle'], ['rightNeedle', 'Right needle'], ['frontLeg', 'Front leg (enter here)'], ['yarn', 'Working yarn (back)']],
      steps: [
        { name: '1. In (front to back)', desc: 'Working yarn stays in BACK. Slide the right needle tip left-to-right through the GREEN front leg, passing BEHIND the left needle.' },
        { name: '2. Wrap counterclockwise', desc: 'Bring the working yarn under and over the right needle tip (counterclockwise looking at the tip).' },
        { name: '3. Pull through', desc: 'Dip the right needle tip forward through the stitch, catching the new gold loop and bringing it to the front.' },
        { name: '4. Slide off', desc: 'Gently slide the old green loop off the left needle tip. One finished knit stitch now sits on the right needle.' }
      ],
      draw: function (ctx, W, H, step, p, style, c) {
        var e = ease(p);
        var lx1 = 42, ly1 = 112, lx2 = 250, ly2 = 112;
        var stX = 224, stY = 122;

        // Static waiting stitches on left needle (back legs)
        var f1 = drawStitchLoop(ctx, 130, 122, 10, 22, c.backLeg, c.frontLeg, 4);
        var f2 = drawStitchLoop(ctx, 162, 122, 10, 22, c.backLeg, c.frontLeg, 4);
        var f3 = drawStitchLoop(ctx, 194, 122, 10, 22, c.backLeg, c.frontLeg, 4);

        // Active stitch position (slides off in step 3)
        var offX = step === 3 ? lerp(stX, stX + 42, e) : stX;
        var offY = step === 3 ? lerp(stY, stY + 26, e) : stY;
        var activeFront = drawStitchLoop(ctx, offX, offY, 12, 26, c.backLeg, c.frontLeg, 5);

        // Right needle coordinates per step
        var rx1, ry1, rx2, ry2, behindLeft = true;
        if (step === 0) {
          rx1 = lerp(390, 355, e); ry1 = lerp(215, 205, e);
          rx2 = lerp(262, 208, e); ry2 = lerp(148, 86, e);
        } else if (step === 1) {
          rx1 = 355; ry1 = 205; rx2 = 208; ry2 = 86;
        } else if (step === 2) {
          rx1 = lerp(355, 372, e); ry1 = lerp(205, 196, e);
          rx2 = lerp(208, 250, e); ry2 = lerp(86, 128, e);
          behindLeft = e < 0.55;
        } else {
          rx1 = 372; ry1 = 196; rx2 = lerp(250, 274, e); ry2 = lerp(128, 108, e);
          behindLeft = false;
        }

        // Yarn source (English = right side, Continental = left side)
        var ySrcX = style === 'continental' ? 76 : 420;
        var ySrcY = style === 'continental' ? 42 : 48;

        // Draw right needle BEHIND left needle when behindLeft is true
        if (behindLeft) drawNeedle(ctx, rx1, ry1, rx2, ry2, 8.5, c.rightNeedle, c.rightNeedleHi);

        // Left needle
        drawNeedle(ctx, lx1, ly1, lx2, ly2, 9, c.leftNeedle, c.leftNeedleHi);

        // Draw right needle IN FRONT if pulled through
        if (!behindLeft) drawNeedle(ctx, rx1, ry1, rx2, ry2, 8.5, c.rightNeedle, c.rightNeedleHi);

        // Front legs of waiting stitches + active stitch
        f1(); f2(); f3();
        if (step < 3 || e < 0.7) activeFront();

        // Working yarn & animated wrap
        if (step === 0) {
          drawYarn(ctx, [[ySrcX, ySrcY], [280, 68, 232, 134]], c.yarn, 5, false);
          drawArrow(ctx, 290, 170, 248, 130, 212, 92, c.arrow);
        } else if (step === 1) {
          var ang = lerp(-0.6, Math.PI * 1.45, e);
          var wx = 218 + Math.cos(ang) * 26;
          var wy = 98 + Math.sin(ang) * 22;
          drawYarn(ctx, [[ySrcX, ySrcY], [lerp(275, 224, e), lerp(52, 66, e), wx, wy]], c.yarn, 5.2, false);
          drawArrow(ctx, 246, 114, 218, 62, 192, 96, c.arrow);
        } else if (step === 2) {
          var nx = lerp(218, 248, e), ny = lerp(98, 128, e);
          drawYarn(ctx, [[ySrcX, ySrcY], [270, 74, nx, ny], [nx - 14, ny + 18, 224, 145]], c.yarn, 5.2, false);
          drawArrow(ctx, 214, 92, 234, 114, 252, 132, c.arrow);
        } else {
          drawYarn(ctx, [[ySrcX, ySrcY], [312, 80, 274, 114], [260, 140, offX, offY + 12]], c.yarn, 5.2, false);
          drawArrow(ctx, 230, 124, 254, 136, 272, 148, c.arrow);
        }
      }
    },

    'purl-stitch': {
      hasStyle: true,
      legend: [['leftNeedle', 'Left needle'], ['rightNeedle', 'Right needle (in front)'], ['frontLeg', 'Front leg'], ['yarn', 'Working yarn (IN FRONT)']],
      steps: [
        { name: '1. Yarn in front, needle right-to-left', desc: 'Hold working yarn IN FRONT of your work. Insert the right needle tip right-to-left through the green front leg, IN FRONT of the left needle.' },
        { name: '2. Wrap counterclockwise', desc: 'Wrap the working yarn up, over, and counterclockwise around the right needle tip.' },
        { name: '3. Push loop to the back', desc: 'Push the right needle tip backward through the old stitch, carrying the new gold loop behind.' },
        { name: '4. Slide off', desc: 'Slide the old stitch off the left needle. The little horizontal purl bump sits right on the front.' }
      ],
      draw: function (ctx, W, H, step, p, style, c) {
        var e = ease(p);
        var f1 = drawStitchLoop(ctx, 130, 122, 10, 22, c.backLeg, c.frontLeg, 4);
        var f2 = drawStitchLoop(ctx, 162, 122, 10, 22, c.backLeg, c.frontLeg, 4);
        var f3 = drawStitchLoop(ctx, 194, 122, 10, 22, c.backLeg, c.frontLeg, 4);
        var offX = step === 3 ? lerp(224, 266, e) : 224;
        var offY = step === 3 ? lerp(122, 146, e) : 122;
        var activeFront = drawStitchLoop(ctx, offX, offY, 12, 26, c.backLeg, c.frontLeg, 5);

        // Left needle ALWAYS behind right needle during purl entry
        drawNeedle(ctx, 42, 112, 250, 112, 9, c.leftNeedle, c.leftNeedleHi);
        f1(); f2(); f3();
        if (step < 3 || e < 0.75) activeFront();

        // Right needle enters right-to-left IN FRONT
        var rx1, ry1, rx2, ry2;
        if (step === 0) {
          rx1 = lerp(390, 352, e); ry1 = lerp(195, 178, e);
          rx2 = lerp(260, 194, e); ry2 = lerp(136, 134, e);
        } else if (step === 1) {
          rx1 = 352; ry1 = 178; rx2 = 194; ry2 = 134;
        } else if (step === 2) {
          rx1 = lerp(352, 376, e); ry1 = lerp(178, 192, e);
          rx2 = lerp(194, 256, e); ry2 = lerp(134, 114, e);
        } else {
          rx1 = 376; ry1 = 192; rx2 = lerp(256, 282, e); ry2 = lerp(114, 104, e);
        }
        drawNeedle(ctx, rx1, ry1, rx2, ry2, 8.5, c.rightNeedle, c.rightNeedleHi);

        var ySrcX = style === 'continental' ? 76 : 420;
        var ySrcY = style === 'continental' ? 190 : 196;
        if (step === 0) {
          drawYarn(ctx, [[ySrcX, ySrcY], [285, 198, 228, 148]], c.yarn, 5.2, false);
          drawArrow(ctx, 274, 146, 236, 142, 198, 136, c.arrow);
        } else if (step === 1) {
          var ang = lerp(1.2, -Math.PI * 0.9, e);
          var wx = 205 + Math.cos(ang) * 24, wy = 132 + Math.sin(ang) * 24;
          drawYarn(ctx, [[ySrcX, ySrcY], [270, 186, wx, wy]], c.yarn, 5.2, false);
          drawArrow(ctx, 212, 160, 176, 130, 206, 104, c.arrow);
        } else if (step === 2) {
          var nx = lerp(206, 252, e), ny = lerp(132, 118, e);
          drawYarn(ctx, [[ySrcX, ySrcY], [280, 176, nx, ny], [234, 138, 224, 148]], c.yarn, 5.2, false);
          drawArrow(ctx, 204, 134, 232, 126, 258, 114, c.arrow);
        } else {
          drawYarn(ctx, [[ySrcX, ySrcY], [308, 164, 276, 114], [250, 136, offX, offY + 8]], c.yarn, 5.2, false);
          // Purl bump highlight
          ctx.save(); ctx.strokeStyle = c.yarn; ctx.lineWidth = 6; ctx.lineCap = 'round';
          ctx.beginPath(); ctx.moveTo(260, 128); ctx.quadraticCurveTo(272, 138, 284, 126); ctx.stroke(); ctx.restore();
        }
      }
    },

    'cast-on': {
      hasStyle: false,
      legend: [['yarn', 'Tail (over thumb)'], ['frontLeg', 'Working yarn (over index)'], ['rightNeedle', 'Needle tip path']],
      steps: [
        { name: '1. Slingshot hold', desc: 'Slip knot on the needle. Spread the GOLD tail around your thumb and the GREEN working yarn around your index finger to form a V.' },
        { name: '2. Up under thumb', desc: 'Bring the needle tip down and scoop UP under the front strand of the gold thumb loop.' },
        { name: '3. Over index strand', desc: 'Swing over to the index finger and hook the front GREEN strand from top to bottom.' },
        { name: '4. Back through & snug', desc: 'Pull that green strand back down through the gold thumb loop, drop the thumb loop, and snug evenly on the needle.' }
      ],
      draw: function (ctx, W, H, step, p, style, c) {
        var e = ease(p);
        // Thumb (bottom-left) and Index finger (top-left) as clear rounded fingers
        ctx.save();
        ctx.fillStyle = c.skin; ctx.strokeStyle = c.muted; ctx.lineWidth = 1.6;
        // Index finger
        ctx.beginPath(); ctx.roundRect(42, 46, 78, 28, 14); ctx.fill(); ctx.stroke();
        // Thumb
        ctx.beginPath(); ctx.roundRect(42, 152, 78, 30, 15); ctx.fill(); ctx.stroke();
        ctx.fillStyle = c.ink; ctx.font = '600 11px system-ui,sans-serif';
        ctx.fillText('Index', 54, 64); ctx.fillText('Thumb', 52, 171);
        ctx.restore();

        // Slingshot yarn strands
        var knotX = 248, knotY = 92;
        drawYarn(ctx, [[106, 52], [180, 62, knotX, knotY]], c.frontLeg, 4.5, false); // index top
        drawYarn(ctx, [[106, 72], [160, 112, 108, 124]], c.frontLeg, 3.5, true); // palm
        drawYarn(ctx, [[106, 156], [180, 134, knotX, knotY]], c.yarn, 4.5, false); // thumb top
        drawYarn(ctx, [[106, 180], [165, 198, 224, 196]], c.yarn, 4.5, false); // thumb bottom

        // Needle tip moves along slingshot path
        var tx, ty;
        if (step === 0) { tx = 232; ty = 95; }
        else if (step === 1) { tx = lerp(232, 122, e); ty = lerp(95, 168, e); }
        else if (step === 2) { tx = lerp(122, 124, e); ty = lerp(168, 56, e); }
        else { tx = lerp(124, 232, e); ty = lerp(56, 96, e); }

        drawNeedle(ctx, 415, 56, tx, ty, 8.5, c.rightNeedle, c.rightNeedleHi);
        // Existing stitches on needle
        for (var i = 0; i < 4; i++) {
          var sx = 264 + i * 24, sy = 90 - i * 4.5;
          drawStitchLoop(ctx, sx, sy + 6, 6, 12, c.backLeg, c.frontLeg, 3.5)();
        }

        if (step === 1) drawArrow(ctx, 216, 116, 170, 186, 118, 168, c.arrow);
        else if (step === 2) drawArrow(ctx, 126, 154, 148, 106, 126, 62, c.arrow);
        else if (step === 3) drawArrow(ctx, 130, 74, 160, 138, 226, 102, c.arrow);
      }
    },

    'slip-knot': {
      hasStyle: false,
      legend: [['yarn', 'Working yarn (to ball)'], ['frontLeg', 'Short tail (6 in)']],
      steps: [
        { name: '1. Cross into a loop', desc: 'Lay the yarn in a loop with the GREEN tail crossing over the GOLD working yarn.' },
        { name: '2. Reach through', desc: 'Reach two fingers through the circle and pinch the gold working yarn behind it.' },
        { name: '3. Pull a fresh loop', desc: 'Pull the working yarn up through the circle while holding the tail steady.' },
        { name: '4. Slip onto needle', desc: 'Place the new loop on your needle and tug the working yarn gently—it should slide smoothly.' }
      ],
      draw: function (ctx, W, H, step, p, style, c) {
        var e = ease(p);
        var cx = 230, cy = 122;
        if (step === 0) {
          drawYarn(ctx, [[360, 180], [260, 150, 210, 90], [170, 50, 160, 120], [160, 185, 250, 155]], c.yarn, 5.5, false);
          drawYarn(ctx, [[250, 155], [295, 130, 320, 78]], c.frontLeg, 5.5, false);
          drawArrow(ctx, 286, 164, 256, 128, 232, 112, c.arrow);
        } else if (step === 1) {
          drawYarn(ctx, [[360, 185], [270, 156, 228, 120], [180, 62, 170, 122], [170, 182, 260, 150]], c.yarn, 5.5, false);
          drawYarn(ctx, [[260, 150], [305, 130, 330, 82]], c.frontLeg, 5.5, false);
          drawArrow(ctx, 228, 60, 228, 92, 228, 118, c.arrow);
        } else if (step === 2) {
          var lift = lerp(120, 54, e);
          drawYarn(ctx, [[360, 185], [270, 162, 230, lift], [202, lift, 206, 130], [180, 178, 256, 154]], c.yarn, 5.5, false);
          drawYarn(ctx, [[256, 154], [304, 146, 334, 120]], c.frontLeg, 5.5, false);
          drawArrow(ctx, 228, 124, 228, 90, 228, 52, c.arrow);
        } else {
          drawNeedle(ctx, 110, 86, 355, 86, 9, c.leftNeedle, c.leftNeedleHi);
          var r = lerp(26, 15, e);
          drawYarn(ctx, [[230 - r, 86], [230 - r, 132, 230, 140], [230 + r, 132, 230 + r, 86]], c.yarn, 5.5, false);
          drawYarn(ctx, [[230, 140], [275, 168, 350, 184]], c.yarn, 5.5, false);
          drawYarn(ctx, [[230, 140], [185, 168, 120, 184]], c.frontLeg, 5.5, false);
          drawArrow(ctx, 290, 174, 326, 182, 360, 188, c.arrow);
        }
      }
    },

    'bind-off': {
      hasStyle: false,
      legend: [['frontLeg', '1st stitch (lift over)'], ['yarn', '2nd stitch (stays)'], ['leftNeedle', 'Left needle lifts']],
      steps: [
        { name: '1. Knit two stitches', desc: 'Start with 2 freshly knitted stitches on the right needle.' },
        { name: '2. Catch the 1st stitch', desc: 'Insert the left needle tip left-to-right into the front of the FIRST (back) green stitch.' },
        { name: '3. Lift up & over', desc: 'Lift that green stitch UP and OVER the gold second stitch and off the tip of the right needle.' },
        { name: '4. One remains — repeat', desc: 'One stitch is now bound off cleanly along the top edge. Knit 1 more stitch and repeat until 1 stitch is left.' }
      ],
      draw: function (ctx, W, H, step, p, style, c) {
        var e = ease(p);
        // Right needle holding 2 stitches
        drawNeedle(ctx, 415, 130, 188, 130, 9, c.rightNeedle, c.rightNeedleHi);
        // 2nd stitch (gold, closer to tip)
        drawStitchLoop(ctx, 224, 142, 11, 24, c.yarn, c.yarn, 5)();
        // 1st stitch (green, lifted over in step 2-3)
        var s1x = 266, s1y = 142;
        if (step === 2) {
          s1x = lerp(266, 200, e);
          s1y = 142 - Math.sin(e * Math.PI) * 56;
        } else if (step === 3) {
          s1x = lerp(200, 170, e); s1y = lerp(142, 152, e);
        }
        drawStitchLoop(ctx, s1x, s1y, 11, 24, c.backLeg, c.frontLeg, 5)();

        // Left needle lifting
        var lx2 = step === 0 ? 150 : step === 1 ? lerp(150, 270, e) : step === 2 ? lerp(270, 206, e) : lerp(206, 150, e);
        var ly2 = step === 2 ? 128 - Math.sin(e * Math.PI) * 50 : 128;
        drawNeedle(ctx, 36, 136, lx2, ly2, 8.5, c.leftNeedle, c.leftNeedleHi);
        if (step === 1) drawArrow(ctx, 162, 110, 214, 104, 262, 122, c.arrow);
        if (step === 2) drawArrow(ctx, 266, 110, 232, 62, 194, 112, c.arrow);
      }
    },

    'increase-and-decrease': {
      hasStyle: false,
      legend: [['frontLeg', 'Two stitches worked together (K2tog)'], ['yarn', 'Single resulting stitch']],
      steps: [
        { name: '1. Enter TWO stitches at once', desc: 'For K2tog (right-leaning decrease), slide the right needle through the front legs of TWO green stitches at the same time.' },
        { name: '2. Wrap yarn once', desc: 'Wrap the gold working yarn counterclockwise around the right needle tip, just like a normal knit stitch.' },
        { name: '3. Pull one loop through both', desc: 'Pull a single gold loop forward through BOTH stitches together.' },
        { name: '4. Slide both off', desc: 'Drop both old stitches off the left needle. Two stitches have become one, leaning gently to the right.' }
      ],
      draw: function (ctx, W, H, step, p, style, c) {
        var e = ease(p);
        var f1 = drawStitchLoop(ctx, 198, 122, 11, 24, c.backLeg, c.frontLeg, 4.5);
        var f2 = drawStitchLoop(ctx, 228, 122, 11, 24, c.backLeg, c.frontLeg, 4.5);
        var rx2 = step === 0 ? lerp(275, 186, e) : step === 1 ? 186 : step === 2 ? lerp(186, 258, e) : 272;
        var ry2 = step === 0 ? lerp(146, 86, e) : step === 1 ? 86 : step === 2 ? lerp(86, 124, e) : 112;
        if (step < 2) drawNeedle(ctx, 370, 206, rx2, ry2, 8.5, c.rightNeedle, c.rightNeedleHi);
        drawNeedle(ctx, 42, 112, 258, 112, 9, c.leftNeedle, c.leftNeedleHi);
        if (step >= 2) drawNeedle(ctx, 370, 206, rx2, ry2, 8.5, c.rightNeedle, c.rightNeedleHi);
        if (step < 3 || e < 0.65) { f1(); f2(); }
        if (step === 0) drawArrow(ctx, 272, 162, 232, 126, 188, 92, c.arrow);
        else if (step === 1) {
          drawYarn(ctx, [[410, 56], [260, 60, 196, 94]], c.yarn, 5, false);
          drawArrow(ctx, 224, 108, 194, 58, 174, 92, c.arrow);
        } else {
          drawYarn(ctx, [[410, 56], [300, 74, rx2, ry2], [240, 138, 214, 148]], c.yarn, 5, false);
        }
      }
    },

    'pick-up-stitches': {
      hasStyle: false,
      legend: [['fabricEdge', 'Knitted edge (1 stitch in)'], ['rightNeedle', 'Needle tip'], ['yarn', 'New yarn (held behind)']],
      steps: [
        { name: '1. Go in 1 stitch from edge', desc: 'With the right side facing you, poke the needle front-to-back one full stitch inside the knitted edge (never the loose outer half-loop).' },
        { name: '2. Wrap yarn in back', desc: 'Hold the new gold yarn behind the fabric and wrap it counterclockwise around the needle tip.' },
        { name: '3. Pull loop to the front', desc: 'Draw the new gold loop cleanly to the front of the fabric—that is your first picked-up stitch.' },
        { name: '4. Space evenly (3 of 4 rows)', desc: 'Along a vertical edge, pick up about 3 stitches for every 4 rows so the new border lies flat without ruffling.' }
      ],
      draw: function (ctx, W, H, step, p, style, c) {
        var e = ease(p);
        ctx.save();
        ctx.fillStyle = c.fabric; ctx.strokeStyle = c.fabricEdge; ctx.lineWidth = 2;
        ctx.beginPath(); ctx.roundRect(50, 96, 360, 104, 10); ctx.fill(); ctx.stroke();
        // Edge stitch holes
        for (var i = 0; i < 6; i++) {
          ctx.fillStyle = c.bg; ctx.strokeStyle = c.fabricEdge; ctx.lineWidth = 1.5;
          ctx.beginPath(); ctx.arc(105 + i * 48, 118, 5, 0, Math.PI * 2); ctx.fill(); ctx.stroke();
        }
        ctx.restore();
        var nx = step === 3 ? lerp(201, 249, e) : 201;
        var ny = step === 0 ? lerp(72, 122, e) : step === 2 ? lerp(122, 86, e) : 118;
        drawNeedle(ctx, 355, 48, nx, ny, 8.5, c.rightNeedle, c.rightNeedleHi);
        if (step >= 1) drawYarn(ctx, [[390, 175], [270, 152, nx, ny]], c.yarn, 5, step === 1);
        if (step === 0) drawArrow(ctx, 212, 64, 206, 92, 201, 114, c.arrow);
        if (step === 2) drawArrow(ctx, 201, 124, 198, 98, 204, 78, c.arrow);
        if (step === 3) drawArrow(ctx, 204, 90, 226, 82, 249, 108, c.arrow);
      }
    }
  };

  // Hand-sewing animated scenes (shared engine for 6 stitches)
  function makeSewScene(kind, titleSteps) {
    return {
      hasStyle: false,
      legend: [['frontLeg', 'Thread on front'], ['backLeg', 'Thread underneath (dashed)'], ['metal', 'Needle']],
      steps: titleSteps,
      draw: function (ctx, W, H, step, p, style, c) {
        var e = ease(p);
        // Fabric panel
        ctx.save();
        ctx.fillStyle = c.fabric; ctx.strokeStyle = c.fabricEdge; ctx.lineWidth = 1.8;
        ctx.beginPath(); ctx.roundRect(36, 56, 388, 124, 10); ctx.fill(); ctx.stroke();
        if (kind === 'slipstitch' || kind === 'whipstitch' || kind === 'catchstitch') {
          ctx.fillStyle = c.fabric2;
          ctx.beginPath(); ctx.roundRect(36, 120, 388, 60, 8); ctx.fill(); ctx.stroke();
        }
        ctx.restore();

        var total = step + e;
        var prog = clamp(total / 4, 0, 1);
        var nx = 70 + prog * 300;
        var ny = 118;

        if (kind === 'running-stitch') {
          for (var i = 0; i < 6; i++) {
            var x0 = 66 + i * 52, x1 = x0 + 26, x2 = x0 + 52;
            if (nx > x0) drawYarn(ctx, [[x0, 118], [Math.min(nx, x1), 118]], c.frontLeg, 4.5, false);
            if (nx > x1) drawYarn(ctx, [[x1, 118], [Math.min(nx, x2), 118]], c.backLeg, 3, true);
          }
          ny = 118 + Math.sin(prog * Math.PI * 12) * 18;
        } else if (kind === 'backstitch') {
          for (var b = 0; b < 5; b++) {
            var bx = 76 + b * 56;
            if (b < step + 1) {
              drawYarn(ctx, [[bx, 118], [bx + 56, 118]], c.frontLeg, 4.5, false);
              drawYarn(ctx, [[bx, 128], [bx + 84, 128]], c.backLeg, 2.8, true);
            }
          }
          nx = 76 + step * 56 + (e < 0.5 ? lerp(56, 0, e * 2) : lerp(0, 112, (e - 0.5) * 2));
          ny = e < 0.5 ? 114 : 132;
        } else if (kind === 'whipstitch') {
          for (var w = 0; w < 7; w++) {
            var wx = 72 + w * 44;
            if (wx < nx) {
              drawYarn(ctx, [[wx, 134], [wx + 22, 104]], c.frontLeg, 4.5, false);
              drawYarn(ctx, [[wx + 22, 104], [wx + 44, 134]], c.backLeg, 2.8, true);
            }
          }
          ny = 118 - Math.sin(prog * Math.PI * 14) * 20;
        } else if (kind === 'slipstitch') {
          for (var s = 0; s < 5; s++) {
            var sx = 82 + s * 56;
            if (sx < nx) {
              drawYarn(ctx, [[sx, 108], [sx, 130]], c.frontLeg, 4.5, false);
              drawYarn(ctx, [[sx, s % 2 ? 102 : 136], [sx + 56, s % 2 ? 102 : 136]], c.backLeg, 2.8, true);
            }
          }
          ny = 118 + (step % 2 ? -14 : 14);
        } else if (kind === 'blanket-stitch') {
          for (var k = 0; k < 6; k++) {
            var kx = 76 + k * 52;
            if (kx < nx) {
              drawYarn(ctx, [[kx, 88], [kx, 146], [kx + 52, 146]], c.frontLeg, 4.2, false);
            }
          }
          ny = 118 + Math.sin(prog * Math.PI * 10) * 26;
        } else { // catchstitch
          for (var g = 0; g < 6; g++) {
            var gx = 72 + g * 50;
            if (gx < nx) {
              drawYarn(ctx, [[gx, 96], [gx + 34, 142], [gx + 22, 142], [gx + 56, 96]], c.frontLeg, 3.8, false);
            }
          }
          ny = 118 + Math.sin(prog * Math.PI * 10) * 24;
        }
        drawNeedle(ctx, nx - 44, ny - 18, nx + 14, ny + 4, 4.5, c.metal, '#ffffff');
      }
    };
  }

  SCENES['running-stitch'] = makeSewScene('running-stitch', [
    { name: '1. Up from back', desc: 'Bring the knotted needle up through the fabric from the underside.' },
    { name: '2. Down one stitch ahead', desc: 'Push the needle down one even stitch-length forward.' },
    { name: '3. Travel underneath', desc: 'Move one equal gap underneath (dashed line) and come back up.' },
    { name: '4. Keep stitches even', desc: 'Repeat left to right with equal stitches and gaps.' }
  ]);
  SCENES['backstitch'] = makeSewScene('backstitch', [
    { name: '1. Come up ahead', desc: 'Bring the needle up one stitch-length ahead of your starting point.' },
    { name: '2. Stitch backward', desc: 'Go back down right at the end of the previous stitch so front stitches touch end-to-end.' },
    { name: '3. Advance two lengths under', desc: 'Travel two stitch-lengths forward on the back and come up.' },
    { name: '4. Solid seam', desc: 'Repeat—this is the strongest everyday hand-sewing seam.' }
  ]);
  SCENES['whipstitch'] = makeSewScene('whipstitch', [
    { name: '1. Hold edges together', desc: 'Align both fabric edges evenly with the right sides together or folded.' },
    { name: '2. Poke through from back', desc: 'Push the needle from the back edge through to the front.' },
    { name: '3. Loop over the edge', desc: 'Bring the thread diagonally up and over both edges to the back.' },
    { name: '4. Even slant', desc: 'Space stitches evenly along the edge without pulling so tight that the fabric puckers.' }
  ]);
  SCENES['slipstitch'] = makeSewScene('slipstitch', [
    { name: '1. Hide inside top fold', desc: 'Slide the needle along inside the upper folded edge.' },
    { name: '2. Cross straight down', desc: 'Cross straight across the gap like a ladder rung into the opposite fold.' },
    { name: '3. Hide inside bottom fold', desc: 'Tunnel inside the lower fold for 1/4 inch before crossing straight back up.' },
    { name: '4. Pull gently to close', desc: 'Tug the thread gently—the ladder rungs vanish and the seam becomes invisible.' }
  ]);
  SCENES['blanket-stitch'] = makeSewScene('blanket-stitch', [
    { name: '1. Anchor at the edge', desc: 'Bring the needle up at the bottom fabric edge, working left to right.' },
    { name: '2. Enter above the edge', desc: 'Insert the needle straight down from the front, one stitch-height above the edge.' },
    { name: '3. Catch the loop', desc: 'Keep the working thread under the needle tip as you pull through so it locks along the edge.' },
    { name: '4. Uniform uprights', desc: 'Keep height and spacing matched for a neat, fray-proof border.' }
  ]);
  SCENES['catchstitch'] = makeSewScene('catchstitch', [
    { name: '1. Tiny bite in garment', desc: 'Working left to right, take a tiny backward stitch (just 1–2 threads) in the main garment.' },
    { name: '2. Cross diagonally down', desc: 'Bring the thread diagonally down to the folded hem.' },
    { name: '3. Tiny bite in hem', desc: 'Take a small backward stitch in the hem—your thread crosses itself in a little X.' },
    { name: '4. Flexible hem', desc: 'The crossed threads give slightly when the fabric stretches.' }
  ]);

  var scene = SCENES[skill];
  if (!scene) return;

  // Build interactive UI
  var wrap = D.createElement('div');
  wrap.className = 'sw-anim';
  wrap.innerHTML =
    '<div class="sw-anim-head">' +
      '<span class="sw-anim-badge">Interactive step-by-step</span>' +
      (scene.hasStyle ? '<div class="sw-anim-tog" role="group" aria-label="Knitting style"><button type="button" data-st="english" aria-pressed="true">English (right hand)</button><button type="button" data-st="continental" aria-pressed="false">Continental (left hand)</button></div>' : '') +
    '</div>' +
    '<canvas class="sw-anim-cv" width="460" height="236" role="img" aria-label="Interactive animated stitch diagram"></canvas>' +
    '<div class="sw-anim-legend"></div>' +
    '<p class="sw-anim-cap" aria-live="polite"></p>' +
    '<div class="sw-anim-ctrl">' +
      '<button type="button" class="sw-anim-play" aria-pressed="true">❚❚ Pause</button>' +
      '<button type="button" class="sw-anim-spd" aria-pressed="false">0.5× Slow</button>' +
      '<div class="sw-anim-steps" role="group" aria-label="Steps"></div>' +
    '</div>';

  // Insert interactive trainer at top of .sw-diag, tuck static SVG into a collapsible fallback
  var oldFig = diagSec.querySelector('figure.sd');
  diagSec.insertBefore(wrap, diagSec.firstChild);
  if (oldFig) {
    var det = D.createElement('details');
    det.className = 'sw-anim-static';
    det.innerHTML = '<summary>Show static print diagram</summary>';
    det.appendChild(oldFig);
    diagSec.appendChild(det);
  }

  var cv = wrap.querySelector('canvas');
  var ctx = cv.getContext('2d');
  var capEl = wrap.querySelector('.sw-anim-cap');
  var legEl = wrap.querySelector('.sw-anim-legend');
  var playBtn = wrap.querySelector('.sw-anim-play');
  var spdBtn = wrap.querySelector('.sw-anim-spd');
  var stepsBox = wrap.querySelector('.sw-anim-steps');

  var playing = true, slow = false, style = 'english', step = 0, prog = 0, lastT = 0;

  // Render step buttons
  scene.steps.forEach(function (st, idx) {
    var b = D.createElement('button');
    b.type = 'button';
    b.textContent = (idx + 1);
    b.title = st.name;
    b.dataset.i = idx;
    b.setAttribute('aria-pressed', idx === 0 ? 'true' : 'false');
    stepsBox.appendChild(b);
  });

  function renderLegend() {
    var c = colors();
    legEl.innerHTML = scene.legend.map(function (it) {
      return '<span><i style="background:' + c[it[0]] + '"></i>' + it[1] + '</span>';
    }).join('');
  }

  function updateUI() {
    var st = scene.steps[step];
    capEl.innerHTML = '<b>' + st.name + ':</b> ' + st.desc;
    Array.prototype.forEach.call(stepsBox.children, function (b, i) {
      b.setAttribute('aria-pressed', i === step ? 'true' : 'false');
    });
  }

  playBtn.addEventListener('click', function () {
    playing = !playing;
    playBtn.setAttribute('aria-pressed', playing ? 'true' : 'false');
    playBtn.textContent = playing ? '❚❚ Pause' : '▶ Play';
  });
  spdBtn.addEventListener('click', function () {
    slow = !slow;
    spdBtn.setAttribute('aria-pressed', slow ? 'true' : 'false');
    spdBtn.textContent = slow ? '0.5× Slow ✓' : '0.5× Slow';
  });
  stepsBox.addEventListener('click', function (e) {
    var b = e.target.closest('button[data-i]');
    if (!b) return;
    step = parseInt(b.dataset.i, 10);
    prog = 0;
    updateUI();
  });
  var tog = wrap.querySelector('.sw-anim-tog');
  if (tog) {
    tog.addEventListener('click', function (e) {
      var b = e.target.closest('button[data-st]');
      if (!b) return;
      style = b.dataset.st;
      Array.prototype.forEach.call(tog.children, function (btn) {
        btn.setAttribute('aria-pressed', btn.dataset.st === style ? 'true' : 'false');
      });
    });
  }

  renderLegend();
  updateUI();

  // Respect prefers-reduced-motion
  if (root.matchMedia && root.matchMedia('(prefers-reduced-motion: reduce)').matches) {
    playing = false; playBtn.setAttribute('aria-pressed', 'false'); playBtn.textContent = '▶ Play'; prog = 0.85;
  }

  function frame(ts) {
    if (!lastT) lastT = ts;
    var dt = Math.min(0.1, (ts - lastT) / 1000);
    lastT = ts;
    if (playing) {
      var dur = slow ? 3.2 : 1.7;
      prog += dt / dur;
      if (prog >= 1) {
        prog = 0;
        step = (step + 1) % scene.steps.length;
        updateUI();
      }
    }
    var c = colors();
    ctx.clearRect(0, 0, cv.width, cv.height);
    ctx.fillStyle = c.bg;
    ctx.fillRect(0, 0, cv.width, cv.height);
    // Subtle step pill in top-left
    ctx.fillStyle = c.grid;
    ctx.beginPath(); ctx.roundRect(10, 10, 68, 22, 11); ctx.fill();
    ctx.fillStyle = c.ink; ctx.font = '700 11px system-ui,sans-serif';
    ctx.fillText('Step ' + (step + 1) + ' / ' + scene.steps.length, 20, 25);

    scene.draw(ctx, cv.width, cv.height, step, prog, style, c);
    root.requestAnimationFrame(frame);
  }
  root.requestAnimationFrame(frame);
})(typeof window !== 'undefined' ? window : this);
