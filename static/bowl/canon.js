/* Search, subject filtering, and self-quiz mode for /knowledge-bowl/what-to-know/. */
(function () {
  'use strict';
  var grid = document.getElementById('kb-canon-grid');
  if (!grid) return;

  var cards = [].slice.call(grid.querySelectorAll('.kb-canon-card'));
  var pills = [].slice.call(document.querySelectorAll('.kb-pill'));
  var search = document.getElementById('kb-canon-search');
  var quizBtn = document.getElementById('kb-canon-quiz');
  var revealBtn = document.getElementById('kb-canon-revealall');
  var status = document.getElementById('kb-canon-status');
  var empty = document.getElementById('kb-canon-empty');
  var resetBtn = document.getElementById('kb-canon-reset');

  var activeSub = 'all';
  var quizMode = false;
  var total = cards.length;

  // Read ?subject=<id> on load
  try {
    var params = new URLSearchParams(location.search);
    var pSub = params.get('subject');
    if (pSub && pills.some(function (p) { return p.getAttribute('data-sub') === pSub; })) {
      activeSub = pSub;
    }
  } catch (e) { }

  function syncPills() {
    pills.forEach(function (p) {
      var on = p.getAttribute('data-sub') === activeSub;
      p.classList.toggle('active', on);
      p.setAttribute('aria-pressed', on ? 'true' : 'false');
    });
  }

  function syncUrl() {
    try {
      var u = new URL(location.href);
      if (activeSub === 'all') u.searchParams.delete('subject');
      else u.searchParams.set('subject', activeSub);
      history.replaceState(null, '', u.pathname + u.search + u.hash);
    } catch (e) { }
  }

  function applyFilters() {
    var q = (search ? search.value : '').trim().toLowerCase();
    var terms = q ? q.split(/\s+/).filter(Boolean) : [];
    var shown = 0;

    cards.forEach(function (card) {
      var subOk = activeSub === 'all' || card.getAttribute('data-sub') === activeSub;
      var text = card.getAttribute('data-text') || '';
      var qOk = !terms.length || terms.every(function (t) { return text.indexOf(t) !== -1; });
      var vis = subOk && qOk;
      card.hidden = !vis;
      if (vis) shown++;
    });

    if (status) {
      status.textContent = 'Showing ' + shown + ' of ' + total + ' entries' +
        (quizMode ? ' · Self-quiz on: click any card to reveal its explanation.' : '.');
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

  pills.forEach(function (p) {
    p.addEventListener('click', function () {
      activeSub = p.getAttribute('data-sub') || 'all';
      syncPills();
      syncUrl();
      applyFilters();
    });
  });

  if (search) {
    search.addEventListener('input', applyFilters);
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
      if (search) search.value = '';
      syncPills();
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

  syncPills();
  applyFilters();
})();
