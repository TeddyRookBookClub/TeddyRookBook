/* Life Planner: PNG image export (pure HTML5 Canvas 2D, no external libraries).
   Renders crisp high-DPI monthly calendar PNGs and resolution cover cards for saving, printing or sharing. */
(function (root, factory) {
  var api = factory(root.LPCore || (typeof require === 'function' ? require('./lp-core.js') : null));
  if (typeof module === 'object' && module.exports) module.exports = api; else root.LPImg = api;
})(this, function (C) {
  'use strict';

  var SERIF = 'Georgia, "Times New Roman", serif';
  var SANS = 'system-ui, -apple-system, "Segoe UI", Roboto, Helvetica, Arial, sans-serif';
  var GREEN = '#004225';
  var GOLD = '#b8963e';
  var INK = '#1a231e';
  var MUTED = '#5a665f';
  var LINE = '#c8d2cc';
  var OUTBG = '#f3f5f4';
  var HEADBG = '#eef4f0';

  function fm(m) {
    m = Math.round(m || 0);
    return m < 60 ? m + ' min' : Math.floor(m / 60) + ' h' + (m % 60 ? ' ' + (m % 60) + ' min' : '');
  }
  function fd(dn, o) {
    return new Date(dn * C.DAY).toLocaleDateString('en-US', Object.assign({ timeZone: 'UTC' }, o || { month: 'long', day: 'numeric', year: 'numeric' }));
  }

  // All calendar months overlapping [S.from, S.to]
  function monthsIn(S) {
    var out = [], p = C.ymd(S.from), y = p.y, m = p.m;
    while (C.dnYMD(y, m, 1) <= S.to) {
      var first = Math.max(S.from, C.dnYMD(y, m, 1));
      var last = Math.min(S.to, C.dnYMD(y, m, C.monthLen(y, m)));
      out.push({ y: y, m: m, key: y + '-' + (m < 10 ? '0' : '') + m, label: C.MON[m - 1] + ' ' + y, first: first, last: last });
      m++; if (m > 12) { m = 1; y++; }
    }
    return out;
  }

  // Plain-text version of lp.js plabel(it, tr)
  function itemParts(it, tr) {
    var s = it.label || tr.name, note = it.sub || '', day = '';
    if (tr.kind === 'bible') {
      var mm = /^(Days? [\d–]+): (.*)$/.exec(s);
      if (mm) { day = mm[1]; s = mm[2]; }
    }
    if (tr.kind === 'lessons') note = it.r1 === -1 ? 'start' : (note === 'continued' ? 'finish' : '');
    var main = (tr.icon ? tr.icon + ' ' : '') + s + (note ? ' (' + note + ')' : '');
    var meta = (day ? day + ' · ' : '') + fm(it.mins);
    return { main: main, meta: meta, color: tr.color || GREEN };
  }

  // Word-wrap text to fit maxW pixels using ctx.measureText
  function wrap(ctx, text, maxW) {
    var words = String(text || '').split(/\s+/).filter(Boolean);
    if (!words.length) return [''];
    var lines = [], cur = '';
    for (var i = 0; i < words.length; i++) {
      var w = words[i];
      var test = cur ? cur + ' ' + w : w;
      if (ctx.measureText(test).width <= maxW) {
        cur = test;
      } else {
        if (cur) lines.push(cur);
        // Break a single overly long token if needed
        if (ctx.measureText(w).width > maxW) {
          var part = '';
          for (var j = 0; j < w.length; j++) {
            if (ctx.measureText(part + w[j]).width > maxW && part) {
              lines.push(part); part = w[j];
            } else part += w[j];
          }
          cur = part;
        } else {
          cur = w;
        }
      }
    }
    if (cur) lines.push(cur);
    return lines;
  }

  function makeCanvas(w, h) {
    var cv = document.createElement('canvas');
    cv.width = w; cv.height = h;
    return cv;
  }

  // Render a single month calendar as a crisp PNG canvas (landscape 2400px wide or portrait 1650px wide)
  function monthCanvas(S, y, m, opts) {
    opts = opts || {};
    var port = opts.orient === 'portrait';
    var W = port ? 1650 : 2400, PAD = port ? 48 : 64, HDR = port ? 116 : 128, DOWH = port ? 44 : 48, FTR = 54;
    var first = Math.max(S.from, C.dnYMD(y, m, 1));
    var last = Math.min(S.to, C.dnYMD(y, m, C.monthLen(y, m)));
    var g0 = C.weekStart(first);
    var weeks = [];
    for (var w = g0; w <= last; w += 7) weeks.push(w);

    var gridW = W - PAD * 2;
    var colW = gridW / 7;
    var cellPadX = port ? 9 : 12, cellPadY = port ? 9 : 10;
    var taskTextW = colW - cellPadX * 2 - (port ? 24 : 28); // leave space for color bar + checkbox

    // Measure layout on a scratch context first so no cell ever clips
    var mcv = makeCanvas(16, 16);
    var mctx = mcv.getContext('2d');
    var MAIN_FONT = (port ? '500 15.5px ' : '500 18px ') + SANS;
    var META_FONT = (port ? '400 13px ' : '400 15px ') + SANS;
    var LINE_H = port ? 19 : 22, META_H = port ? 17 : 19, TASK_GAP = port ? 7 : 8, DAY_NUM_H = port ? 28 : 30;

    var gridData = []; // per week -> per day -> { dn, inM, d, entries: [{ lines, meta, color }] }
    var rowHeights = [];
    var minRowH = port ? (weeks.length <= 5 ? 360 : 300) : (weeks.length <= 5 ? 250 : 215);

    for (var wi = 0; wi < weeks.length; wi++) {
      var wStart = weeks[wi], row = [], maxH = minRowH;
      for (var ci = 0; ci < 7; ci++) {
        var dn = wStart + ci;
        var inM = dn >= first && dn <= last;
        var d = inM ? S.byDn[dn] : null;
        var entries = [];
        var h = cellPadY * 2 + DAY_NUM_H;
        if (d) {
          if (d.off) h += 20;
          mctx.font = MAIN_FONT;
          for (var ti = 0; ti < d.items.length; ti++) {
            var it = d.items[ti], tr = S.tracks[it.t];
            var pt = itemParts(it, tr);
            var lines = wrap(mctx, pt.main, taskTextW);
            entries.push({ lines: lines, meta: pt.meta, color: pt.color });
            h += lines.length * LINE_H + META_H + TASK_GAP;
          }
        }
        row.push({ dn: dn, inM: inM, d: d, entries: entries });
        if (h > maxH) maxH = Math.ceil(h);
      }
      gridData.push(row);
      rowHeights.push(maxH);
    }

    var totalGridH = DOWH + rowHeights.reduce(function (a, b) { return a + b; }, 0);
    var H = Math.max(port ? 2250 : 1650, PAD + HDR + totalGridH + FTR + PAD / 2);

    var cv = makeCanvas(W, H);
    var ctx = cv.getContext('2d');

    // White background
    ctx.fillStyle = '#ffffff';
    ctx.fillRect(0, 0, W, H);

    // Top forest green bar
    ctx.fillStyle = GREEN;
    ctx.fillRect(0, 0, W, 12);

    // Header
    var hy = PAD + 48;
    ctx.fillStyle = GREEN;
    ctx.font = '700 54px ' + SERIF;
    var title = C.MON[m - 1] + ' ' + y;
    ctx.fillText(title, PAD, hy);

    var titleW = ctx.measureText(title).width;
    var planned = fm(C.minutesIn(S, first, last)) + ' planned';
    ctx.fillStyle = MUTED;
    ctx.font = '500 24px ' + SANS;
    ctx.fillText(planned, PAD + titleW + 24, hy - 4);

    // Right-aligned subtitle
    var sub = (opts.title ? opts.title + ' · ' : '') + 'Teddy Rook Book';
    ctx.textAlign = 'right';
    ctx.fillStyle = MUTED;
    ctx.font = '500 22px ' + SANS;
    ctx.fillText(sub, W - PAD, hy - 6);
    ctx.textAlign = 'left';

    // Gold rule under header
    ctx.fillStyle = GOLD;
    ctx.fillRect(PAD, PAD + HDR - 24, gridW, 4);

    // Weekday header row
    var gy = PAD + HDR;
    ctx.fillStyle = HEADBG;
    ctx.fillRect(PAD, gy, gridW, DOWH);
    ctx.strokeStyle = LINE;
    ctx.lineWidth = 2;
    ctx.strokeRect(PAD, gy, gridW, DOWH);

    var dows = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    ctx.fillStyle = GREEN;
    ctx.font = '700 22px ' + SANS;
    ctx.textAlign = 'center';
    for (var di = 0; di < 7; di++) {
      var cx = PAD + di * colW;
      if (di > 0) {
        ctx.beginPath(); ctx.moveTo(cx, gy); ctx.lineTo(cx, gy + DOWH); ctx.stroke();
      }
      ctx.fillText(dows[di], cx + colW / 2, gy + 32);
    }
    ctx.textAlign = 'left';

    // Calendar cells
    var ry = gy + DOWH;
    for (var wi2 = 0; wi2 < weeks.length; wi2++) {
      var rh = rowHeights[wi2];
      for (var ci2 = 0; ci2 < 7; ci2++) {
        var cell = gridData[wi2][ci2];
        var x = PAD + ci2 * colW;

        if (!cell.inM || !cell.d) {
          ctx.fillStyle = OUTBG;
          ctx.fillRect(x, ry, colW, rh);
        } else if (cell.d.off) {
          ctx.fillStyle = '#faf8f2';
          ctx.fillRect(x, ry, colW, rh);
        } else {
          ctx.fillStyle = '#ffffff';
          ctx.fillRect(x, ry, colW, rh);
        }

        ctx.strokeStyle = LINE;
        ctx.lineWidth = 1.5;
        ctx.strokeRect(x, ry, colW, rh);

        if (!cell.inM || !cell.d) continue;

        // Day number
        var dy = ry + cellPadY + 20;
        ctx.fillStyle = GREEN;
        ctx.font = '700 23px ' + SANS;
        ctx.fillText(String(C.ymd(cell.dn).d), x + cellPadX, dy);

        // Day off tag
        if (cell.d.off) {
          ctx.fillStyle = MUTED;
          ctx.font = 'italic 16px ' + SANS;
          ctx.fillText(cell.d.off, x + cellPadX + 38, dy - 1);
          dy += 6;
        }

        var ty = dy + 14;
        for (var ei = 0; ei < cell.entries.length; ei++) {
          var en = cell.entries[ei];
          var blockH = en.lines.length * LINE_H + META_H;

          // Left track color bar
          ctx.fillStyle = en.color;
          ctx.fillRect(x + cellPadX, ty - 14, 4, blockH - 4);

          // Checkbox square
          ctx.strokeStyle = '#6c7a72';
          ctx.lineWidth = 1.6;
          ctx.strokeRect(x + cellPadX + 10, ty - 12, 13, 13);

          // Task main lines
          ctx.fillStyle = INK;
          ctx.font = MAIN_FONT;
          for (var li = 0; li < en.lines.length; li++) {
            ctx.fillText(en.lines[li], x + cellPadX + 28, ty + li * LINE_H);
          }

          // Task metadata line
          ctx.fillStyle = MUTED;
          ctx.font = META_FONT;
          ctx.fillText(en.meta, x + cellPadX + 28, ty + en.lines.length * LINE_H - 2);

          ty += blockH + TASK_GAP;
        }
      }
      ry += rh;
    }

    // Footer
    ctx.fillStyle = MUTED;
    ctx.font = '400 18px ' + SANS;
    ctx.fillText('teddyrookbook.com/life-planner/', PAD, H - 24);
    ctx.textAlign = 'right';
    ctx.fillText(fd(S.from, { month: 'short', day: 'numeric', year: 'numeric' }) + ' – ' + fd(S.to, { month: 'short', day: 'numeric', year: 'numeric' }), W - PAD, H - 24);
    ctx.textAlign = 'left';

    return cv;
  }

  // Render the Resolution Cover Card as a crisp 1600px-wide portrait PNG canvas
  function coverCanvas(S, res) {
    var W = 1600, PAD = 96, contentW = W - PAD * 2;
    var y0 = C.ymd(S.from);
    var title = (res && res.title) || ('My resolution for ' + (y0.m >= 10 && y0.d > 1 ? y0.y + 1 : y0.y));
    var when = fd(S.from) + ' – ' + fd(S.to) + (res && res.daysText ? ' · ' + res.daysText : '') + (res && res.mins ? ' · about ' + fm(res.mins) + ' a day' : '');
    var goals = (res && res.goals) || [];
    var ms = (res && res.milestones) || [];

    // Measure height first
    var mcv = makeCanvas(16, 16), mctx = mcv.getContext('2d');
    var y = 260; // top banner + title block
    y += 64; // "This year I will" heading
    var goalBlocks = goals.map(function (g, idx) {
      mctx.font = '700 30px ' + SANS;
      var tLines = wrap(mctx, (idx + 1) + '. ' + (g.icon ? g.icon + ' ' : '') + g.title, contentW - 24);
      mctx.font = '400 23px ' + SANS;
      var pLines = g.pace ? wrap(mctx, g.pace, contentW - 44) : [];
      var h = tLines.length * 38 + pLines.length * 30 + 26;
      y += h;
      return { tLines: tLines, pLines: pLines, h: h };
    });

    var msBlocks = [];
    if (ms.length) {
      y += 84; // "Milestones" heading
      var msCol = 280;
      msBlocks = ms.map(function (m) {
        mctx.font = '400 23px ' + SANS;
        var allLines = [];
        (m.lines || []).forEach(function (ln) {
          wrap(mctx, ln, contentW - msCol - 20).forEach(function (wl) { allLines.push(wl); });
        });
        var h = Math.max(46, allLines.length * 31 + 24);
        y += h;
        return { when: m.when, lines: allLines, h: h };
      });
    }

    y += 220; // commitment + signature + footer
    var H = Math.max(2000, y);

    var cv = makeCanvas(W, H), ctx = cv.getContext('2d');
    ctx.fillStyle = '#ffffff';
    ctx.fillRect(0, 0, W, H);

    // Top banner
    ctx.fillStyle = GREEN;
    ctx.fillRect(0, 0, W, 210);
    ctx.fillStyle = GOLD;
    ctx.fillRect(0, 210, W, 8);

    ctx.fillStyle = '#d7e6dc';
    ctx.font = '600 22px ' + SANS;
    ctx.fillText('TEDDY ROOK BOOK · LIFE PLANNER', PAD, 68);

    ctx.fillStyle = '#ffffff';
    ctx.font = '700 62px ' + SERIF;
    ctx.fillText(title, PAD, 140);

    ctx.fillStyle = '#e7efe9';
    ctx.font = '400 24px ' + SANS;
    ctx.fillText(when, PAD, 184);

    // Goals section
    var cy = 282;
    ctx.fillStyle = GREEN;
    ctx.font = '700 38px ' + SERIF;
    ctx.fillText('This year I will', PAD, cy);
    cy += 18;
    ctx.fillStyle = GOLD;
    ctx.fillRect(PAD, cy, 120, 4);
    cy += 44;

    goalBlocks.forEach(function (gb) {
      ctx.fillStyle = INK;
      ctx.font = '700 30px ' + SANS;
      gb.tLines.forEach(function (ln) { ctx.fillText(ln, PAD, cy); cy += 38; });
      ctx.fillStyle = MUTED;
      ctx.font = '400 23px ' + SANS;
      gb.pLines.forEach(function (ln) { ctx.fillText(ln, PAD + 28, cy); cy += 30; });
      cy += 22;
    });

    // Milestones section
    if (msBlocks.length) {
      cy += 28;
      ctx.fillStyle = GREEN;
      ctx.font = '700 38px ' + SERIF;
      ctx.fillText('Milestones', PAD, cy);
      cy += 18;
      ctx.fillStyle = GOLD;
      ctx.fillRect(PAD, cy, 120, 4);
      cy += 34;

      msBlocks.forEach(function (mb) {
        ctx.strokeStyle = LINE;
        ctx.lineWidth = 1.5;
        ctx.beginPath(); ctx.moveTo(PAD, cy); ctx.lineTo(W - PAD, cy); ctx.stroke();
        cy += 34;

        ctx.fillStyle = GREEN;
        ctx.font = '700 24px ' + SANS;
        ctx.fillText(mb.when, PAD, cy);

        ctx.fillStyle = INK;
        ctx.font = '400 23px ' + SANS;
        var ly = cy;
        mb.lines.forEach(function (ln) { ctx.fillText(ln, PAD + 280, ly); ly += 31; });
        cy = Math.max(cy + 36, ly + 10);
      });
    }

    // Commitment & signature near bottom
    var footY = Math.max(cy + 70, H - 220);
    ctx.fillStyle = INK;
    ctx.font = 'italic 28px ' + SERIF;
    ctx.fillText('“I’ll take it one day at a time. When I miss a day, I’ll pick up where I left off.”', PAD, footY);

    ctx.font = '400 24px ' + SANS;
    ctx.fillStyle = MUTED;
    ctx.fillText('Signed ________________________________________     Date ____________________', PAD, footY + 76);

    ctx.font = '400 20px ' + SANS;
    ctx.fillText('teddyrookbook.com/life-planner/', PAD, H - 36);

    return cv;
  }

  function downloadBlob(blob, filename, cb) {
    var url = URL.createObjectURL(blob);
    var a = document.createElement('a');
    a.href = url; a.download = filename;
    document.body.appendChild(a);
    a.click();
    a.remove();
    setTimeout(function () { URL.revokeObjectURL(url); if (cb) cb(); }, 60000);
  }

  function dataUrlToBlob(url) {
    var bin = atob(url.split(',')[1]), arr = new Uint8Array(bin.length);
    for (var i = 0; i < bin.length; i++) arr[i] = bin.charCodeAt(i);
    return new Blob([arr], { type: 'image/png' });
  }

  function canvasToBlob(canvas, cb) {
    if (canvas.toBlob) {
      canvas.toBlob(function (blob) {
        if (blob) { cb(blob); return; }
        cb(dataUrlToBlob(canvas.toDataURL('image/png')));
      }, 'image/png');
    } else {
      cb(dataUrlToBlob(canvas.toDataURL('image/png')));
    }
  }

  function downloadCanvas(canvas, filename, cb) {
    canvasToBlob(canvas, function (blob) { downloadBlob(blob, filename, cb); });
  }

  function canShareFiles() {
    try {
      if (!navigator.share || !navigator.canShare || typeof File === 'undefined') return false;
      return navigator.canShare({ files: [new File([new Uint8Array([0])], 't.png', { type: 'image/png' })] });
    } catch (e) { return false; }
  }

  // Share one or more PNGs via native share sheet.
  // Pass ONLY { files } (no title/text) so iOS Brave/Safari recognize pure images and show "Save Image(s)" -> Photos.
  function shareDataUrls(items, onFail) {
    try {
      var files = items.map(function (it) {
        return new File([dataUrlToBlob(it.url)], it.name, { type: 'image/png' });
      });
      if (navigator.canShare && !navigator.canShare({ files: files })) {
        if (onFail) onFail();
        return;
      }
      navigator.share({ files: files }).catch(function (err) {
        if (err && err.name === 'AbortError') return;
        if (onFail) onFail();
      });
    } catch (e) { if (onFail) onFail(); }
  }

  function shareDataUrl(dataUrl, filename, _title, onFail) {
    shareDataUrls([{ url: dataUrl, name: filename }], onFail);
  }

  // Pure-JS uncompressed ZIP (STORE method — PNGs are already compressed) so multi-month exports are 1 clean download
  var CRC_TAB = (function () {
    var t = new Uint32Array(256);
    for (var n = 0; n < 256; n++) {
      var c = n;
      for (var k = 0; k < 8; k++) c = (c & 1) ? (0xedb88320 ^ (c >>> 1)) : (c >>> 1);
      t[n] = c >>> 0;
    }
    return t;
  })();
  function crc32(bytes) {
    var c = 0xffffffff;
    for (var i = 0; i < bytes.length; i++) c = CRC_TAB[(c ^ bytes[i]) & 0xff] ^ (c >>> 8);
    return (c ^ 0xffffffff) >>> 0;
  }
  function makeZipBytes(entries) {
    var enc = typeof TextEncoder !== 'undefined' ? new TextEncoder() : null;
    function utf8(s) {
      if (enc) return enc.encode(s);
      var out = []; for (var i = 0; i < s.length; i++) out.push(s.charCodeAt(i) & 0xff);
      return new Uint8Array(out);
    }
    var parts = [], centrals = [], off = 0, csize = 0;
    entries.forEach(function (e) {
      var nb = utf8(e.name), data = e.bytes, crc = crc32(data), len = data.length;
      var lh = new Uint8Array(30 + nb.length), lv = new DataView(lh.buffer);
      lv.setUint32(0, 0x04034b50, true); lv.setUint16(4, 20, true);
      lv.setUint32(14, crc, true); lv.setUint32(18, len, true); lv.setUint32(22, len, true);
      lv.setUint16(26, nb.length, true); lh.set(nb, 30);
      parts.push(lh, data);

      var ch = new Uint8Array(46 + nb.length), cv = new DataView(ch.buffer);
      cv.setUint32(0, 0x02014b50, true); cv.setUint16(4, 20, true); cv.setUint16(6, 20, true);
      cv.setUint32(16, crc, true); cv.setUint32(20, len, true); cv.setUint32(24, len, true);
      cv.setUint16(28, nb.length, true); cv.setUint32(42, off, true); ch.set(nb, 46);
      centrals.push(ch);
      off += lh.length + len; csize += ch.length;
    });
    var eocd = new Uint8Array(22), ev = new DataView(eocd.buffer);
    ev.setUint32(0, 0x06054b50, true);
    ev.setUint16(8, entries.length, true); ev.setUint16(10, entries.length, true);
    ev.setUint32(12, csize, true); ev.setUint32(16, off, true);
    return parts.concat(centrals, [eocd]);
  }
  function makeZip(entries) {
    return new Blob(makeZipBytes(entries), { type: 'application/zip' });
  }

  function downloadZip(items, zipName, cb) {
    var entries = new Array(items.length), done = 0;
    items.forEach(function (it, idx) {
      canvasToBlob(it.cv, function (blob) {
        var finish = function (buf) {
          entries[idx] = { name: it.name, bytes: new Uint8Array(buf) };
          if (++done === items.length) downloadBlob(makeZip(entries), zipName, cb);
        };
        if (blob.arrayBuffer) blob.arrayBuffer().then(finish);
        else { var fr = new FileReader(); fr.onload = function () { finish(fr.result); }; fr.readAsArrayBuffer(blob); }
      });
    });
  }

  return {
    monthsIn: monthsIn,
    itemParts: itemParts,
    monthCanvas: monthCanvas,
    coverCanvas: coverCanvas,
    downloadCanvas: downloadCanvas,
    downloadZip: downloadZip,
    canShareFiles: canShareFiles,
    shareDataUrl: shareDataUrl,
    shareDataUrls: shareDataUrls,
    makeZip: makeZip,
    makeZipBytes: makeZipBytes
  };
});
