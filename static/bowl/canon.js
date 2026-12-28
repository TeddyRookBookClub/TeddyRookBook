/* Search, subject filtering, Idioms & Allusions / Dates to Know filters, sorting, and self-quiz mode for /knowledge-bowl/what-to-know/. */
(function () {
  'use strict';
  var grid = document.getElementById('kb-canon-grid');
  if (!grid) return;

  var cards = [].slice.call(grid.querySelectorAll('.kb-canon-card'));
  var subPills = [].slice.call(document.querySelectorAll('.kb-pill[data-sub]'));
  var tagPills = [].slice.call(document.querySelectorAll('.kb-pill[data-tag]'));
  var search = document.getElementById('kb-canon-search');
  var sortSel = document.getElementById('kb-canon-sort');
  var quizBtn = document.getElementById('kb-canon-quiz');
  var revealBtn = document.getElementById('kb-canon-revealall');
  var status = document.getElementById('kb-canon-status');
  var empty = document.getElementById('kb-canon-empty');
  var resetBtn = document.getElementById('kb-canon-reset');

  var activeSub = 'all';
  var activeTag = '';
  var activeSort = 'default';
  var userSetSort = false;
  var quizMode = false;
  var total = cards.length;

  // Pre-parse card metadata for snappy 1,000-card filtering & sorting
  var meta = cards.map(function (el) {
    var yrRaw = el.getAttribute('data-year');
    var yr = yrRaw !== null && yrRaw !== '' ? parseInt(yrRaw, 10) : null;
    var tagsRaw = el.getAttribute('data-tags') || '';
    return {
      el: el,
      idx: parseInt(el.getAttribute('data-idx') || '0', 10),
      sub: el.getAttribute('data-sub') || '',
      title: el.getAttribute('data-title') || '',
      tags: tagsRaw ? tagsRaw.split(',') : [],
      yr: isNaN(yr) ? null : yr,
      text: el.getAttribute('data-text') || ''
    };
  });

  // Read ?subject=<id>, ?tag=idiom|date (or ?filter=), ?sort=az|chrono on load
  try {
    var params = new URLSearchParams(location.search);
    var pSub = params.get('subject');
    if (pSub && subPills.some(function (p) { return p.getAttribute('data-sub') === pSub; })) {
      activeSub = pSub;
    }
    var pTag = params.get('tag') || params.get('filter');
    if (pTag && tagPills.some(function (p) { return p.getAttribute('data-tag') === pTag; })) {
      activeTag = pTag;
    }
    var pSort = params.get('sort');
    if (pSort === 'az' || pSort === 'chrono' || pSort === 'default') {
      activeSort = pSort;
      userSetSort = true;
    } else if (activeTag === 'date') {
      activeSort = 'chrono';
    }
  } catch (e) { }

  function syncControls() {
    subPills.forEach(function (p) {
      var on = p.getAttribute('data-sub') === activeSub;
      p.classList.toggle('active', on);
      p.setAttribute('aria-pressed', on ? 'true' : 'false');
    });
    tagPills.forEach(function (p) {
      var on = p.getAttribute('data-tag') === activeTag;
      p.classList.toggle('active', on);
      p.setAttribute('aria-pressed', on ? 'true' : 'false');
    });
    if (sortSel) sortSel.value = activeSort;
  }

  function syncUrl() {
    try {
      var u = new URL(location.href);
      u.searchParams.delete('filter');
      if (activeSub === 'all') u.searchParams.delete('subject');
      else u.searchParams.set('subject', activeSub);
      if (!activeTag) u.searchParams.delete('tag');
      else u.searchParams.set('tag', activeTag);
      if (activeSort === 'default' || (!userSetSort && activeTag === 'date' && activeSort === 'chrono')) {
        u.searchParams.delete('sort');
      } else {
        u.searchParams.set('sort', activeSort);
      }
      history.replaceState(null, '', u.pathname + u.search + u.hash);
    } catch (e) { }
  }

  var lastSortApplied = 'default';
  function applySort() {
    if (activeSort === lastSortApplied) return;
    lastSortApplied = activeSort;

    var sorted = meta.slice();
    if (activeSort === 'az') {
      sorted.sort(function (a, b) {
        return a.title.localeCompare(b.title);
      });
    } else if (activeSort === 'chrono') {
      sorted.sort(function (a, b) {
        var aHas = a.yr !== null;
        var bHas = b.yr !== null;
        if (aHas && bHas) return a.yr - b.yr || a.idx - b.idx;
        if (aHas) return -1;
        if (bHas) return 1;
        return a.idx - b.idx;
      });
    } else {
      sorted.sort(function (a, b) { return a.idx - b.idx; });
    }

    var frag = document.createDocumentFragment();
    for (var i = 0; i < sorted.length; i++) {
      frag.appendChild(sorted[i].el);
    }
    grid.appendChild(frag);
  }

  function applyFilters() {
    applySort();

    var q = (search ? search.value : '').trim().toLowerCase();
    var terms = q ? q.split(/\s+/).filter(Boolean) : [];
    var shown = 0;

    for (var i = 0; i < meta.length; i++) {
      var m = meta[i];
      var subOk = activeSub === 'all' || m.sub === activeSub;
      var tagOk = !activeTag || m.tags.indexOf(activeTag) !== -1;
      var qOk = !terms.length || terms.every(function (t) { return m.text.indexOf(t) !== -1; });
      var vis = subOk && tagOk && qOk;
      m.el.hidden = !vis;
      if (vis) shown++;
    }

    if (status) {
      var parts = ['Showing ' + shown + ' of ' + total + ' entries'];
      if (activeTag === 'idiom') parts.push('Idioms & Allusions');
      else if (activeTag === 'date') parts.push('Dates to Know (chronological)');
      if (quizMode) parts.push('Self-quiz on: click any card to reveal');
      status.textContent = parts.join(' · ') + '.';
    }
    if (empty) empty.hidden = shown > 0;
  }

  function setQuizMode(on) {
    quizMode = on;
    grid.classList.toggle('quiz-mode', on);
    if (quizBtn) {
      quizBtn.classList.toggle('main', on);
      quizBtn.setAttribute('aria-pressed', on ? 'true' : 'false');
      quizBtn.textContent = on ? '🧠 Self-quiz: ON' : '🧠 Self-quiz (hide explanations)';
    }
    if (revealBtn) {
      revealBtn.hidden = !on;
      revealBtn.textContent = 'Reveal all';
    }
    cards.forEach(function (card) {
      card.classList.remove('revealed');
      if (on) {
        card.setAttribute('tabindex', '0');
        card.setAttribute('role', 'button');
        card.setAttribute('aria-expanded', 'false');
      } else {
        card.removeAttribute('tabindex');
        card.removeAttribute('role');
        card.removeAttribute('aria-expanded');
      }
    });
    applyFilters();
  }

  subPills.forEach(function (p) {
    p.addEventListener('click', function () {
      activeSub = p.getAttribute('data-sub') || 'all';
      syncControls();
      syncUrl();
      applyFilters();
    });
  });

  tagPills.forEach(function (p) {
    p.addEventListener('click', function () {
      var clicked = p.getAttribute('data-tag') || '';
      activeTag = (activeTag === clicked) ? '' : clicked;
      if (!userSetSort) {
        activeSort = (activeTag === 'date') ? 'chrono' : 'default';
      }
      syncControls();
      syncUrl();
      applyFilters();
    });
  });

  if (sortSel) {
    sortSel.addEventListener('change', function () {
      activeSort = sortSel.value || 'default';
      userSetSort = true;
      syncUrl();
      applyFilters();
    });
  }

  if (search) {
    var searchTimer = null;
    search.addEventListener('input', function () {
      if (searchTimer) clearTimeout(searchTimer);
      searchTimer = setTimeout(applyFilters, 60);
    });
  }

  if (quizBtn) {
    quizBtn.addEventListener('click', function () { setQuizMode(!quizMode); });
  }

  if (revealBtn) {
    revealBtn.addEventListener('click', function () {
      var visible = cards.filter(function (c) { return !c.hidden; });
      var allOpen = visible.length && visible.every(function (c) { return c.classList.contains('revealed'); });
      visible.forEach(function (c) {
        c.classList.toggle('revealed', !allOpen);
        c.setAttribute('aria-expanded', !allOpen ? 'true' : 'false');
      });
      revealBtn.textContent = allOpen ? 'Reveal all' : 'Hide all';
    });
  }

  if (resetBtn) {
    resetBtn.addEventListener('click', function () {
      activeSub = 'all';
      activeTag = '';
      activeSort = 'default';
      userSetSort = false;
      if (search) search.value = '';
      syncControls();
      syncUrl();
      applyFilters();
    });
  }

  function toggleCard(card, e) {
    if (!quizMode) return;
    if (e && e.target && e.target.closest && e.target.closest('a')) return;
    var open = card.classList.toggle('revealed');
    card.setAttribute('aria-expanded', open ? 'true' : 'false');
  }

  cards.forEach(function (card) {
    card.addEventListener('click', function (e) { toggleCard(card, e); });
    card.addEventListener('keydown', function (e) {
      if (!quizMode) return;
      if (e.key === 'Enter' || e.key === ' ') {
        e.preventDefault();
        toggleCard(card, e);
      }
    });
  });

  syncControls();
  applyFilters();
})();
