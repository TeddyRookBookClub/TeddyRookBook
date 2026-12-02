/* The cuneiform reader (/languages/cuneiform/reader/). Loads one book at a time from data/<key>.json and shows ten texts
   a page: CDLI's transliteration, the translation as printed, and (for German books) the English version.
   Address: ?ed=<key>&q=<words>&p=<page>; #<text id> opens the book and page that hold that text.
   "Report a problem with this text" uses the site's report dialog (static/js/report.js): nothing is sent from the page. */
(function () {
  'use strict';
  var D = document, W = window, me = D.currentScript;
  var BASE = (me && me.getAttribute('data-base')) || 'data/';
  var EDS = JSON.parse(D.getElementById('cun-eds').textContent || '[]');
  var PER = 10, cache = {}, st = { ed: '', q: '', lq: false, p: 1 }, rows = [], hit = '';
  var $ed = D.getElementById('cun-ed'), $q = D.getElementById('cun-q'), $lq = D.getElementById('cun-lq'),
    $count = D.getElementById('cun-count'), $list = D.getElementById('cun-list'), $pager = D.getElementById('cun-pager'),
    $prev = D.getElementById('cun-prev'), $next = D.getElementById('cun-next'), $pg = D.getElementById('cun-pg');

  function ed(k) { for (var i = 0; i < EDS.length; i++) if (EDS[i].key === k) return EDS[i]; return null; }
  function el(tag, cls, text) { var e = D.createElement(tag); if (cls) e.className = cls; if (text != null) e.textContent = text; return e; }
  function fold(s) { return String(s || '').toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, ''); }

  function load(k) {
    if (cache[k]) return Promise.resolve(cache[k]);
    return fetch(BASE + k + '.json').then(function (r) { if (!r.ok) throw new Error(r.status); return r.json(); })
      .then(function (a) { a.forEach(function (t) { t._s = fold(t.label + ' ' + t.p + ' ' + t.tr + ' ' + (t.en || '')); }); cache[k] = a; return a; });
  }

  function link(href, text) { var a = el('a', '', text); a.href = href; a.rel = 'noopener'; a.target = '_blank'; return a; }

  function card(t, e) {
    var s = el('section', 'cun-text' + (t.id === hit ? ' is-hit' : '')); s.id = t.id;
    var h = el('div', 'cun-text-h');
    h.appendChild(el('h2', '', t.label));
    if (t.lq) h.appendChild(el('span', 'cun-flag', 'Flagged: German read badly from the scan'));
    if (t.names) h.appendChild(el('span', 'cun-flag', 'Matched by one number and names'));
    var links = el('span', 'links');
    links.appendChild(link('https://cdli.earth/' + t.p, 'CDLI ' + t.p));
    if (t.scan) links.appendChild(link(t.scan, 'Scan of the book, near page ' + t.page));
    h.appendChild(links); s.appendChild(h);

    var cols = el('div', 'cun-cols');
    var c1 = el('div', 'cun-col'); var h1 = el('h3', '', 'Transliteration '); h1.appendChild(el('small', '', '(CDLI, August 2022)')); c1.appendChild(h1);
    var pre = el('pre', 'cun-atf', t.atf); pre.lang = 'akk'; pre.tabIndex = 0; c1.appendChild(pre); cols.appendChild(c1);
    var c2 = el('div', 'cun-col'); var h2 = el('h3', '', 'As printed '); h2.appendChild(el('small', '', '(' + (t.lang === 'de' ? 'German' : 'English') + ', ' + e.year + ', read by machine)')); c2.appendChild(h2);
    var p2 = el('p', '', t.tr); p2.lang = t.lang; c2.appendChild(p2); cols.appendChild(c2);
    if (t.lang === 'de') {
      var c3 = el('div', 'cun-col'); var h3 = el('h3', '', 'English version '); h3.appendChild(el('small', '', '(made by machine from the German, not reviewed)')); c3.appendChild(h3);
      c3.appendChild(el('p', '', t.en || 'No English version was made for this text: it is a long list of gifts in which the counts and many terms were lost in the machine reading.'));
      cols.appendChild(c3);
    }
    s.appendChild(cols);

    var f = el('div', 'cun-text-f');
    var b1 = el('button', '', 'Report a problem with this text'); b1.type = 'button';
    b1.addEventListener('click', function () {
      var T = W.TRB = W.TRB || {};
      T.reportContext = function () { return { Text: t.label + ' (CDLI ' + t.p + ')', Book: e.name }; };
      if (T.report && T.report.open) T.report.open({ kind: 'Cuneiform reader' });
    });
    if (!(W.TRB && W.TRB.report)) b1.hidden = true;
    var b2 = el('button', '', 'Copy a link to this text'); b2.type = 'button';
    b2.addEventListener('click', function () {
      var u = location.origin + location.pathname + '?ed=' + st.ed + '#' + t.id;
      var done = function () { b2.textContent = 'Link copied'; setTimeout(function () { b2.textContent = 'Copy a link to this text'; }, 1800); };
      if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(u).then(done, function () { W.prompt('Copy this link', u); });
      else W.prompt('Copy this link', u);
    });
    f.appendChild(b1); f.appendChild(b2); s.appendChild(f);
    return s;
  }

  function url() {
    var q = '?ed=' + st.ed + (st.q ? '&q=' + encodeURIComponent(st.q) : '') + (st.lq ? '&flagged=1' : '') + (st.p > 1 ? '&p=' + st.p : '');
    try { history.replaceState(null, '', location.pathname + q + (hit ? '#' + hit : '')); } catch (e) { }
  }

  function draw(scroll) {
    var e = ed(st.ed), all = cache[st.ed] || [], words = fold(st.q).split(/\s+/).filter(Boolean);
    rows = all.filter(function (t) {
      if (st.lq && !t.lq) return false;
      for (var i = 0; i < words.length; i++) if (t._s.indexOf(words[i]) < 0) return false;
      return true;
    });
    var pages = Math.max(1, Math.ceil(rows.length / PER));
    if (st.p > pages) st.p = pages; if (st.p < 1) st.p = 1;
    $list.textContent = '';
    rows.slice((st.p - 1) * PER, st.p * PER).forEach(function (t) { $list.appendChild(card(t, e)); });
    $count.textContent = rows.length === all.length ? all.length + ' texts in this book.' : rows.length + ' of ' + all.length + ' texts in this book match.';
    if (!rows.length) $list.appendChild(el('p', 'cun-note', 'No text in this book matches. Try another word, or another book.'));
    $pager.hidden = pages < 2; $pg.textContent = 'Page ' + st.p + ' of ' + pages;
    $prev.disabled = st.p <= 1; $next.disabled = st.p >= pages;
    url();
    if (scroll === 'hit' && hit) { var h = D.getElementById(hit); if (h) h.scrollIntoView(); }
    else if (scroll === 'top') { var r = D.getElementById('cun-bar'); if (r) r.scrollIntoView(); }
    // the report dialog's script may load after this one
    if (W.TRB && W.TRB.report) [].forEach.call($list.querySelectorAll('.cun-text-f button[hidden]'), function (b) { b.hidden = false; });
  }

  function show(scroll) {
    $ed.value = st.ed; $q.value = st.q; $lq.checked = st.lq;
    $count.textContent = 'Loading…';
    load(st.ed).then(function (all) {
      if (hit) { for (var i = 0; i < all.length; i++) if (all[i].id === hit) { st.q = ''; st.lq = false; $q.value = ''; $lq.checked = false; st.p = Math.floor(i / PER) + 1; scroll = 'hit'; break; } }
      draw(scroll);
    }).catch(function () { $list.textContent = ''; $count.textContent = 'The texts of this book could not be loaded. Check your connection and try again.'; $pager.hidden = true; });
  }

  // start from the address
  var qs = new URLSearchParams(location.search);
  hit = (location.hash || '').replace(/^#/, '').replace(/[^0-9a-z-]/gi, '');
  var fromHash = hit ? ed(hit.split('-')[0]) : null;
  st.ed = fromHash ? fromHash.key : (ed(qs.get('ed')) ? qs.get('ed') : 'vab6');
  if (!fromHash) hit = '';
  st.q = qs.get('q') || ''; st.lq = qs.get('flagged') === '1'; st.p = parseInt(qs.get('p'), 10) || 1;

  var timer;
  $ed.addEventListener('change', function () { st.ed = $ed.value; st.p = 1; st.q = ''; hit = ''; show(); });
  $q.addEventListener('input', function () { clearTimeout(timer); timer = setTimeout(function () { st.q = $q.value.trim(); st.p = 1; hit = ''; draw(); }, 200); });
  $lq.addEventListener('change', function () { st.lq = $lq.checked; st.p = 1; hit = ''; draw(); });
  $prev.addEventListener('click', function () { st.p--; hit = ''; draw('top'); });
  $next.addEventListener('click', function () { st.p++; hit = ''; draw('top'); });
  W.addEventListener('hashchange', function () {
    var h = (location.hash || '').replace(/^#/, '').replace(/[^0-9a-z-]/gi, ''), e = h ? ed(h.split('-')[0]) : null;
    if (e) { hit = h; st.ed = e.key; show('hit'); }
  });
  W.addEventListener('load', function () { if (W.TRB && W.TRB.report) [].forEach.call(D.querySelectorAll('.cun-text-f button[hidden]'), function (b) { b.hidden = false; }); });
  show(hit ? 'hit' : '');
})();
