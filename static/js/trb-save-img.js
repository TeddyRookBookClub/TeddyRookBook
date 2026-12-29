/* Teddy Rook Book — sitewide "Save as image (PNG)" helper for printable/PDF pages.
   Automatically places a matching "🖼️ Save as image" button beside Print / Save as PDF buttons
   (skipping pages with data-has-img="1" that provide their own custom image exporter).
   Pure HTML5 Canvas 2D: zero external libraries, works offline and across Safari/Chrome/Firefox. */
(function (W, D) {
  'use strict';

  var SERIF = 'Georgia, "Times New Roman", serif';
  var SANS = 'system-ui, -apple-system, "Segoe UI", Roboto, Helvetica, Arial, sans-serif';
  var GREEN = '#004225';
  var GOLD = '#b8963e';
  var INK = '#1a231e';
  var MUTED = '#5a665f';
  var LINE = '#cdd6d0';
  var HEADBG = '#eef4f0';
  var ALTROW = '#f8faf9';

  function cleanText(s) {
    return String(s == null ? '' : s).replace(/\s+/g, ' ').trim();
  }

  function slugName() {
    var p = (W.location.pathname || '').replace(/^\/|\/$/g, '').replace(/[^a-z0-9]+/gi, '-').toLowerCase();
    return (p || 'teddy-rook-book') + '.png';
  }

  function isHiddenEl(el) {
    if (!el || el.nodeType !== 1) return true;
    if (el.hidden || el.getAttribute('aria-hidden') === 'true') return true;
    var tag = el.tagName;
    if (/^(SCRIPT|STYLE|NOSCRIPT|TEMPLATE|DIALOG|NAV|BUTTON|INPUT|SELECT|TEXTAREA|IFRAME)$/.test(tag)) return true;
    var cls = el.className && typeof el.className === 'string' ? el.className : '';
    if (/(^|\s)(hs-noprint|no-print|noprint|trb-social|trb-img-btn|lp-sr|sr-only|mc-crumbs|hs-crumbs|mc-tabs|rc-tabs|rc-toolbar)(\s|$)/.test(cls)) return true;
    try {
      var cs = W.getComputedStyle(el);
      if (cs.display === 'none' || cs.visibility === 'hidden') return true;
    } catch (e) { }
    return false;
  }

  function extractBlocks(root) {
    var blocks = [];
    var seenText = {};

    function walk(el) {
      if (!el || el.nodeType !== 1 || isHiddenEl(el)) return;
      var tag = el.tagName;
      if (tag === 'FOOTER' && el.classList && el.classList.contains('footer')) return;

      if (/^H[1-4]$/.test(tag)) {
        var ht = cleanText(el.textContent);
        if (ht) blocks.push({ type: tag.toLowerCase(), text: ht });
        return;
      }
      if (tag === 'TABLE') {
        var rows = [];
        var trs = el.querySelectorAll('tr');
        for (var i = 0; i < trs.length; i++) {
          if (isHiddenEl(trs[i])) continue;
          var cells = [], isHead = trs[i].parentElement && trs[i].parentElement.tagName === 'THEAD';
          var cs = trs[i].children;
          for (var j = 0; j < cs.length; j++) {
            if (isHiddenEl(cs[j])) continue;
            cells.push(cleanText(cs[j].textContent));
            if (cs[j].tagName === 'TH' && i === 0) isHead = true;
          }
          if (cells.length && cells.some(Boolean)) rows.push({ head: isHead, cells: cells });
        }
        if (rows.length) blocks.push({ type: 'table', rows: rows });
        return;
      }
      if (tag === 'UL' || tag === 'OL') {
        var items = [];
        var lis = el.children;
        for (var k = 0; k < lis.length; k++) {
          if (lis[k].tagName !== 'LI' || isHiddenEl(lis[k])) continue;
          var lt = cleanText(lis[k].textContent);
          if (lt) items.push((tag === 'OL' ? (items.length + 1) + '. ' : '• ') + lt);
        }
        if (items.length) blocks.push({ type: 'list', items: items });
        return;
      }
      if (tag === 'CANVAS' && el.width > 40 && el.height > 40) {
        blocks.push({ type: 'canvas', el: el });
        return;
      }
      if (tag === 'P' || tag === 'BLOCKQUOTE') {
        var pt = cleanText(el.textContent);
        if (pt && !seenText[pt]) {
          seenText[pt] = 1;
          blocks.push({ type: tag === 'BLOCKQUOTE' ? 'quote' : 'p', text: pt });
        }
        return;
      }
      var ch = el.children;
      if (!ch || !ch.length) {
        var dt = cleanText(el.textContent);
        if (dt && dt.length > 2 && !seenText[dt]) {
          seenText[dt] = 1;
          blocks.push({ type: 'p', text: dt });
        }
        return;
      }
      for (var c = 0; c < ch.length; c++) walk(ch[c]);
    }

    walk(root);
    return blocks;
  }

  function wrap(ctx, text, maxW) {
    var words = String(text || '').split(/\s+/).filter(Boolean);
    if (!words.length) return [''];
    var lines = [], cur = '';
    for (var i = 0; i < words.length; i++) {
      var w = words[i], test = cur ? cur + ' ' + w : w;
      if (ctx.measureText(test).width <= maxW) { cur = test; }
      else {
        if (cur) lines.push(cur);
        if (ctx.measureText(w).width > maxW) {
          var part = '';
          for (var j = 0; j < w.length; j++) {
            if (ctx.measureText(part + w[j]).width > maxW && part) { lines.push(part); part = w[j]; }
            else part += w[j];
          }
          cur = part;
        } else cur = w;
      }
    }
    if (cur) lines.push(cur);
    return lines;
  }

  function renderPages(title, blocks) {
    var Wpx = 1600, PAD = 72, CW = Wpx - PAD * 2;
    var MAX_PAGE_H = 3600;
    var mcv = D.createElement('canvas'); mcv.width = 16; mcv.height = 16;
    var mctx = mcv.getContext('2d');

    // Measure every block into drawable primitives
    var measured = [];
    for (var i = 0; i < blocks.length; i++) {
      var b = blocks[i];
      if (b.type === 'h1' || b.type === 'h2' || b.type === 'h3' || b.type === 'h4') {
        var sz = b.type === 'h1' ? 42 : b.type === 'h2' ? 32 : b.type === 'h3' ? 25 : 22;
        var lh = Math.round(sz * 1.28);
        mctx.font = '700 ' + sz + 'px ' + (b.type === 'h4' ? SANS : SERIF);
        var hl = wrap(mctx, b.text, CW);
        measured.push({ type: b.type, sz: sz, lh: lh, lines: hl, h: hl.length * lh + (b.type === 'h2' ? 26 : 18) });
      } else if (b.type === 'p' || b.type === 'quote') {
        var ind = b.type === 'quote' ? 26 : 0;
        mctx.font = (b.type === 'quote' ? 'italic ' : '400 ') + '22px ' + SANS;
        var pl = wrap(mctx, b.text, CW - ind);
        measured.push({ type: b.type, ind: ind, lines: pl, h: pl.length * 30 + 16 });
      } else if (b.type === 'list') {
        mctx.font = '400 22px ' + SANS;
        var lItems = [];
        for (var li = 0; li < b.items.length; li++) {
          var il = wrap(mctx, b.items[li], CW - 20);
          lItems.push(il);
        }
        // Emit individual list items so long lists paginate cleanly
        for (var lj = 0; lj < lItems.length; lj++) {
          measured.push({ type: 'li', lines: lItems[lj], h: lItems[lj].length * 30 + 8 });
        }
      } else if (b.type === 'canvas') {
        var scale = Math.min(1, CW / b.el.width);
        var dw = Math.round(b.el.width * scale), dh = Math.round(b.el.height * scale);
        measured.push({ type: 'canvas', el: b.el, dw: dw, dh: dh, h: dh + 24 });
      } else if (b.type === 'table') {
        var ncols = 1;
        b.rows.forEach(function (r) { if (r.cells.length > ncols) ncols = r.cells.length; });
        var colW = CW / ncols;
        var cellPad = 10;
        var mRows = b.rows.map(function (r) {
          mctx.font = (r.head ? '700 ' : '400 ') + '19px ' + SANS;
          var wrapped = [], maxLines = 1;
          for (var c = 0; c < ncols; c++) {
            var wl = wrap(mctx, r.cells[c] || '', Math.max(40, colW - cellPad * 2));
            wrapped.push(wl);
            if (wl.length > maxLines) maxLines = wl.length;
          }
          return { head: r.head, wrapped: wrapped, h: maxLines * 25 + 16 };
        });
        // Emit each row as a table-row item so large tables split neatly across pages
        var headRow = mRows[0] && mRows[0].head ? mRows[0] : null;
        for (var ri = 0; ri < mRows.length; ri++) {
          measured.push({ type: 'tr', row: mRows[ri], headRow: headRow, ncols: ncols, colW: colW, idx: ri, h: mRows[ri].h });
        }
      }
    }

    // Paginate into pages <= MAX_PAGE_H
    var HDR = 150, FTR = 64;
    var pages = [], cur = [], curY = HDR;
    for (var mi = 0; mi < measured.length; mi++) {
      var item = measured[mi];
      if (cur.length && curY + item.h + FTR > MAX_PAGE_H) {
        pages.push({ items: cur, h: curY + FTR });
        cur = []; curY = 92;
        if (item.type === 'tr' && !item.row.head && item.headRow) {
          cur.push({ type: 'tr', row: item.headRow, ncols: item.ncols, colW: item.colW, idx: 0, h: item.headRow.h });
          curY += item.headRow.h;
        }
      }
      cur.push(item);
      curY += item.h;
    }
    if (cur.length || !pages.length) pages.push({ items: cur, h: Math.max(900, curY + FTR) });

    // Draw each page canvas
    return pages.map(function (pg, pi) {
      var cv = D.createElement('canvas');
      cv.width = Wpx; cv.height = pg.h;
      var ctx = cv.getContext('2d');

      ctx.fillStyle = '#ffffff';
      ctx.fillRect(0, 0, Wpx, pg.h);
      ctx.fillStyle = GREEN;
      ctx.fillRect(0, 0, Wpx, 12);

      var y = 66;
      if (pi === 0) {
        ctx.fillStyle = MUTED;
        ctx.font = '600 18px ' + SANS;
        ctx.fillText('TEDDY ROOK BOOK', PAD, 54);
        ctx.fillStyle = GREEN;
        ctx.font = '700 40px ' + SERIF;
        var tLines = wrap(ctx, title, CW);
        ctx.fillText(tLines[0] || title, PAD, 104);
        ctx.fillStyle = GOLD;
        ctx.fillRect(PAD, 124, CW, 4);
        y = HDR;
      } else {
        ctx.fillStyle = MUTED;
        ctx.font = '600 18px ' + SANS;
        ctx.fillText(title + ' · Page ' + (pi + 1) + ' of ' + pages.length, PAD, 54);
        ctx.fillStyle = GOLD;
        ctx.fillRect(PAD, 68, CW, 3);
        y = 92;
      }

      pg.items.forEach(function (it) {
        if (it.type === 'h1' || it.type === 'h2' || it.type === 'h3' || it.type === 'h4') {
          ctx.fillStyle = GREEN;
          ctx.font = '700 ' + it.sz + 'px ' + (it.type === 'h4' ? SANS : SERIF);
          var ly = y + it.sz;
          it.lines.forEach(function (ln) { ctx.fillText(ln, PAD, ly); ly += it.lh; });
          if (it.type === 'h2') {
            ctx.fillStyle = GOLD;
            ctx.fillRect(PAD, ly - it.lh + 10, 96, 3);
          }
          y += it.h;
        } else if (it.type === 'p' || it.type === 'quote') {
          if (it.type === 'quote') {
            ctx.fillStyle = GOLD;
            ctx.fillRect(PAD, y + 4, 5, it.h - 16);
          }
          ctx.fillStyle = it.type === 'quote' ? MUTED : INK;
          ctx.font = (it.type === 'quote' ? 'italic ' : '400 ') + '22px ' + SANS;
          var py = y + 24;
          it.lines.forEach(function (ln) { ctx.fillText(ln, PAD + it.ind, py); py += 30; });
          y += it.h;
        } else if (it.type === 'li') {
          ctx.fillStyle = INK;
          ctx.font = '400 22px ' + SANS;
          var liy = y + 24;
          it.lines.forEach(function (ln, idx) { ctx.fillText(ln, PAD + (idx ? 20 : 6), liy); liy += 30; });
          y += it.h;
        } else if (it.type === 'canvas') {
          try { ctx.drawImage(it.el, PAD, y + 8, it.dw, it.dh); } catch (e) { }
          y += it.h;
        } else if (it.type === 'tr') {
          var r = it.row;
          ctx.fillStyle = r.head ? HEADBG : (it.idx % 2 === 1 ? ALTROW : '#ffffff');
          ctx.fillRect(PAD, y, CW, r.h);
          ctx.strokeStyle = LINE;
          ctx.lineWidth = 1.5;
          ctx.strokeRect(PAD, y, CW, r.h);
          ctx.fillStyle = r.head ? GREEN : INK;
          ctx.font = (r.head ? '700 ' : '400 ') + '19px ' + SANS;
          for (var c = 0; c < it.ncols; c++) {
            var cx = PAD + c * it.colW;
            if (c > 0) { ctx.beginPath(); ctx.moveTo(cx, y); ctx.lineTo(cx, y + r.h); ctx.stroke(); }
            var cy = y + 24;
            (r.wrapped[c] || []).forEach(function (ln) { ctx.fillText(ln, cx + 10, cy); cy += 25; });
          }
          y += it.h;
        }
      });

      // Footer
      ctx.fillStyle = MUTED;
      ctx.font = '400 17px ' + SANS;
      ctx.fillText('teddyrookbook.com' + W.location.pathname, PAD, pg.h - 24);
      if (pages.length > 1) {
        ctx.textAlign = 'right';
        ctx.fillText('Page ' + (pi + 1) + ' of ' + pages.length, Wpx - PAD, pg.h - 24);
        ctx.textAlign = 'left';
      }
      return cv;
    });
  }

  function downloadCanvas(canvas, filename) {
    function go(url, rev) {
      var a = D.createElement('a'); a.href = url; a.download = filename;
      D.body.appendChild(a); a.click(); a.remove();
      setTimeout(function () { if (rev) URL.revokeObjectURL(url); }, 60000);
    }
    if (canvas.toBlob) {
      canvas.toBlob(function (blob) { if (blob) go(URL.createObjectURL(blob), true); else go(canvas.toDataURL('image/png'), false); }, 'image/png');
    } else go(canvas.toDataURL('image/png'), false);
  }

  function dataUrlToBlob(url) {
    var bin = atob(url.split(',')[1]), arr = new Uint8Array(bin.length);
    for (var i = 0; i < bin.length; i++) arr[i] = bin.charCodeAt(i);
    return new Blob([arr], { type: 'image/png' });
  }

  function canShareFiles() {
    try {
      if (!navigator.share || !navigator.canShare || typeof File === 'undefined') return false;
      return navigator.canShare({ files: [new File([new Uint8Array([0])], 't.png', { type: 'image/png' })] });
    } catch (e) { return false; }
  }

  function openPreview(canvases, baseName) {
    var dlg = D.getElementById('trb-img-dlg');
    if (!dlg) {
      dlg = D.createElement('dialog');
      dlg.id = 'trb-img-dlg';
      dlg.className = 'trb-img-dlg hs-noprint';
      dlg.style.cssText = 'border:1px solid #c8d2cc;border-radius:14px;padding:0;max-width:min(760px,calc(100vw - 16px));width:100%;background:#fff;color:#1a231e;max-height:calc(100dvh - 16px);overflow:hidden;box-shadow:0 16px 48px rgba(0,0,0,.28);font-family:' + SANS;
      D.body.appendChild(dlg);
    }
    var cur = 0, curUrl = '';
    var stem = baseName.replace(/\.png$/i, '');
    var n = canvases.length;
    var shareOk = canShareFiles();
    dlg.innerHTML =
      '<div style="display:flex;flex-direction:column;max-height:calc(100dvh - 18px);overflow:hidden">' +
      '<div style="display:flex;justify-content:space-between;align-items:center;gap:.5rem;padding:.7rem 1rem;border-bottom:1px solid #c8d2cc;flex:0 0 auto;background:#fff">' +
      '<h2 style="margin:0;font:700 1.15rem ' + SERIF + ';color:' + GREEN + '">Save as image (PNG)</h2>' +
      '<button type="button" id="trb-img-x" aria-label="Close" style="border:1px solid #c8d2cc;background:#fff;color:#1a231e;border-radius:8px;padding:.25rem .6rem;cursor:pointer;font-size:1rem">✕</button>' +
      '</div>' +
      '<div style="padding:.7rem 1rem;overflow-y:auto;-webkit-overflow-scrolling:touch;flex:1 1 auto;min-height:0;display:flex;flex-direction:column;gap:.55rem">' +
      (n > 1 ? '<div style="display:flex;align-items:center;gap:.5rem;font-size:.9rem"><button type="button" id="trb-img-prev" style="border:1px solid #c8d2cc;background:#fff;border-radius:8px;padding:.25rem .6rem;cursor:pointer">‹ Prev</button><span id="trb-img-pg">Page 1 of ' + n + '</span><button type="button" id="trb-img-next" style="border:1px solid #c8d2cc;background:#fff;border-radius:8px;padding:.25rem .6rem;cursor:pointer">Next ›</button></div>' : '') +
      '<div style="border:1px solid #c8d2cc;border-radius:10px;background:#f3f5f4;padding:.45rem;max-height:46dvh;overflow:auto;text-align:center"><img id="trb-img-previmg" alt="Image preview" style="max-width:100%;height:auto;display:block;margin:0 auto;border-radius:6px;box-shadow:0 2px 10px rgba(0,0,0,.12);-webkit-touch-callout:default"></div>' +
      '<p style="margin:0;font-size:.82rem;color:' + MUTED + '">On iPhone (Brave or Safari): tap “Share / Save Image” or press and hold the preview image above → “Save to Photos”.</p>' +
      '</div>' +
      '<div style="display:flex;flex-wrap:wrap;gap:.5rem;padding:.65rem 1rem;border-top:1px solid #c8d2cc;flex:0 0 auto;background:#fff">' +
      (shareOk ? '<button type="button" id="trb-img-share" style="background:' + GREEN + ';color:#fff;border:none;border-radius:8px;padding:.5rem .95rem;font-weight:600;cursor:pointer;font-size:.92rem">📱 Share / Save Image' + (n > 1 ? 's' : '') + '</button>' : '') +
      '<button type="button" id="trb-img-dl" style="background:' + (shareOk ? '#eef4f0' : GREEN) + ';color:' + (shareOk ? GREEN : '#fff') + ';border:' + (shareOk ? '1px solid #004225' : 'none') + ';border-radius:8px;padding:.5rem .95rem;font-weight:600;cursor:pointer;font-size:.92rem">🖼️ Download PNG' + (n > 1 ? ' (this page)' : '') + '</button>' +
      (n > 1 ? '<button type="button" id="trb-img-dlall" style="background:#eef4f0;color:' + GREEN + ';border:1px solid #004225;border-radius:8px;padding:.5rem .95rem;font-weight:600;cursor:pointer;font-size:.92rem">🖼️ Download all ' + n + ' pages</button>' : '') +
      '</div></div>';

    var img = dlg.querySelector('#trb-img-previmg');
    var pgEl = dlg.querySelector('#trb-img-pg');
    function show(i) {
      cur = Math.max(0, Math.min(n - 1, i));
      try { curUrl = canvases[cur].toDataURL('image/png'); img.src = curUrl; } catch (e) { }
      if (pgEl) pgEl.textContent = 'Page ' + (cur + 1) + ' of ' + n;
    }
    show(0);

    dlg.querySelector('#trb-img-x').addEventListener('click', function () { if (dlg.close) dlg.close(); else dlg.removeAttribute('open'); });
    var shBtn = dlg.querySelector('#trb-img-share');
    if (shBtn) {
      shBtn.addEventListener('click', function () {
        try {
          var files = canvases.map(function (cv, idx) {
            var fn = n > 1 ? stem + '-p' + (idx + 1) + '.png' : baseName;
            return new File([dataUrlToBlob(cv.toDataURL('image/png'))], fn, { type: 'image/png' });
          });
          navigator.share({ files: files }).catch(function (err) {
            if (err && err.name === 'AbortError') return;
            downloadCanvas(canvases[cur], n > 1 ? stem + '-p' + (cur + 1) + '.png' : baseName);
          });
        } catch (e) { downloadCanvas(canvases[cur], n > 1 ? stem + '-p' + (cur + 1) + '.png' : baseName); }
      });
    }
    if (n > 1) {
      dlg.querySelector('#trb-img-prev').addEventListener('click', function () { show(cur - 1); });
      dlg.querySelector('#trb-img-next').addEventListener('click', function () { show(cur + 1); });
      dlg.querySelector('#trb-img-dlall').addEventListener('click', function () {
        var idx = 0;
        function next() {
          if (idx >= n) return;
          downloadCanvas(canvases[idx], stem + '-p' + (idx + 1) + '.png');
          idx++; setTimeout(next, 260);
        }
        next();
      });
    }
    dlg.querySelector('#trb-img-dl').addEventListener('click', function () {
      downloadCanvas(canvases[cur], n > 1 ? stem + '-p' + (cur + 1) + '.png' : baseName);
    });

    if (dlg.showModal) dlg.showModal(); else dlg.setAttribute('open', '');
  }

  function capturePage(triggerBtn) {
    var root = D.querySelector('#main-content') || D.querySelector('main') || D.body;
    // Prefer a specific printable container if one is currently populated and visible
    var h1 = root.querySelector('h1');
    var title = cleanText((h1 && h1.textContent) || D.title.replace(/\s*[|–—-]\s*Teddy Rook.*$/i, '') || 'Teddy Rook Book');
    var blocks = extractBlocks(root);
    if (h1 && blocks.length && blocks[0].type === 'h1' && blocks[0].text === title) blocks.shift();
    if (!blocks.length) blocks.push({ type: 'p', text: title });
    var canvases = renderPages(title, blocks);
    openPreview(canvases, slugName());
  }

  function looksLikePrintBtn(b) {
    if (!b || b.tagName !== 'BUTTON') return false;
    if (b.dataset.hasImg === '1' || b.dataset.imgWired === '1') return false;
    if (b.classList.contains('trb-img-btn')) return false;
    if (b.closest('dialog')) return false;
    var oc = b.getAttribute('onclick') || '';
    var id = b.id || '';
    var tx = cleanText(b.textContent);
    if (/\bprint\s*\(/.test(oc)) return true;
    if (/(^|-)print($|-)/i.test(id) || id === 'mpp-go') return true;
    if (/🖨/.test(tx) || /^print\b/i.test(tx) || /save as pdf/i.test(tx)) return true;
    return false;
  }

  function wireButtons(scope) {
    var btns = (scope || D).querySelectorAll('button');
    for (var i = 0; i < btns.length; i++) {
      var b = btns[i];
      if (!looksLikePrintBtn(b)) continue;
      b.dataset.imgWired = '1';
      var next = b.nextElementSibling;
      if (next && next.classList && next.classList.contains('trb-img-btn')) continue;
      var ib = D.createElement('button');
      ib.type = 'button';
      // Mirror button styling classes (e.g. hs-btn, mc-btn, bz-btn) without primary fill
      var cls = (b.className || '').split(/\s+/).filter(function (c) {
        return c && c !== 'pri' && c !== 'mc-primary' && c !== 'primary';
      });
      cls.push('trb-img-btn', 'hs-noprint');
      ib.className = cls.join(' ');
      ib.title = 'Save printable view as a PNG image';
      ib.textContent = '🖼️ Save as image';
      ib.addEventListener('click', function () { capturePage(b); });
      b.insertAdjacentElement('afterend', ib);
    }
  }

  W.TRBSaveImg = { openPreview: openPreview, downloadCanvas: downloadCanvas, capturePage: capturePage, wireButtons: wireButtons };

  function init() {
    wireButtons(D);
    if (W.MutationObserver && D.body) {
      var pending = false;
      var obs = new MutationObserver(function () {
        if (pending) return;
        pending = true;
        setTimeout(function () { pending = false; wireButtons(D); }, 120);
      });
      obs.observe(D.body, { childList: true, subtree: true });
    }
  }

  if (D.readyState === 'loading') D.addEventListener('DOMContentLoaded', init);
  else init();
})(window, document);
