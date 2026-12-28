/* Buzzer practice for Knowledge Bowl and quiz bowl (/knowledge-bowl/practice/).
   The questions are in the page as JSON (#kb-data: { subjects, questions }). A question is read out a few words at a time;
   the player buzzes, types an answer and is scored by the rules chosen:
     Knowledge Bowl: +1 right, 0 wrong, 15 seconds to answer.
     Quiz bowl:      +10 right, -5 for a wrong answer that interrupts the question, 0 once it has been read, 8 seconds.
   Team mode is for a reader with two or three teams: the question and answer are shown to the reader, who gives the points.
   Missed questions are saved only in this browser (localStorage) for "Drill my misses"; nothing is sent anywhere.
   Exposes window.KBowl = { check(question, answer), norm } for tests. */
(function () {
  'use strict';
  var host = document.getElementById('kb-app'), raw = document.getElementById('kb-data');
  var DATA = { subjects: [], questions: [] };
  try { if (raw) DATA = JSON.parse(raw.textContent); } catch (e) { }
  var SUB = {}; DATA.subjects.forEach(function (s) { SUB[s.id] = s; });

  /* ---------- checking an answer ---------- */
  var NUMS = { zero: 0, one: 1, two: 2, three: 3, four: 4, five: 5, six: 6, seven: 7, eight: 8, nine: 9, ten: 10, eleven: 11, twelve: 12 };
  function norm(s) {
    s = String(s == null ? '' : s).toLowerCase();
    try { s = s.normalize('NFD').replace(/[\u0300-\u036f]/g, ''); } catch (e) { }
    s = s.replace(/&/g, ' and ').replace(/[’'`]/g, '').replace(/²/g, '^2').replace(/[^a-z0-9.^?π ]+/g, ' ').replace(/\.(?!\d)/g, ' ');
    s = ' ' + s.replace(/\s+/g, ' ').trim() + ' ';
    s = s.replace(/^ (the|a|an) /, ' ');
    return s.trim();
  }
  function words(s) { return norm(s).split(' ').filter(function (w) { return w && w !== 'and' && w !== 'the' && w !== 'or'; }).map(function (w) { return NUMS[w] !== undefined ? String(NUMS[w]) : w; }).sort().join(' '); }
  function lev(a, b) { // edit distance, small strings
    if (a === b) return 0; var m = a.length, n = b.length; if (!m) return n; if (!n) return m;
    var prev = [], cur = [], i, j; for (j = 0; j <= n; j++) prev[j] = j;
    for (i = 1; i <= m; i++) { cur = [i]; for (j = 1; j <= n; j++) cur[j] = Math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (a.charAt(i - 1) === b.charAt(j - 1) ? 0 : 1)); prev = cur; }
    return prev[n];
  }
  function close(a, b) { // a typing slip is forgiven in longer answers; numbers must be exact
    if (a === b) return true;
    if (/\d/.test(a) || /\d/.test(b)) return false;
    var L = Math.min(a.length, b.length), d = lev(a, b);
    return L >= 9 ? d <= 2 : L >= 5 ? d <= 1 : false;
  }
  function check(q, given) {
    var g = norm(given); if (!g) return 'wrong';
    var okList = [q.a].concat(q.ok || []), i;
    if (q.set) { var gw = words(given); for (i = 0; i < okList.length; i++) if (words(okList[i]) === gw) return 'right'; }
    for (i = 0; i < okList.length; i++) if (close(g, norm(okList[i]))) return 'right';
    var pr = q.prompt || []; for (i = 0; i < pr.length; i++) if (close(g, norm(pr[i]))) return 'prompt';
    return 'wrong';
  }
  window.KBowl = { check: check, norm: norm };
  if (!host) return;

  /* ---------- local missed-question tracking ---------- */
  var MISS_KEY = 'trb-kb-misses-v1';
  function qKey(q) { return q.c + '|' + q.l + '|' + norm(q.a); }
  function loadMisses() {
    var m = {};
    try {
      var arr = JSON.parse(localStorage.getItem(MISS_KEY) || '[]');
      if (Array.isArray(arr)) arr.forEach(function (k) { m[k] = true; });
    } catch (e) { }
    return m;
  }
  function saveMisses(m) {
    try { localStorage.setItem(MISS_KEY, JSON.stringify(Object.keys(m))); } catch (e) { }
  }
  function recordResult(q, isRight) {
    var m = loadMisses(), k = qKey(q);
    if (isRight) delete m[k];
    else m[k] = true;
    saveMisses(m);
  }
  function missedQuestions() {
    var m = loadMisses();
    return DATA.questions.filter(function (q) { return !!m[qKey(q)]; });
  }
  function clearMisses() {
    try { localStorage.removeItem(MISS_KEY); } catch (e) { }
  }

  /* ---------- small helpers ---------- */
  function el(tag, cls, html) { var e = document.createElement(tag); if (cls) e.className = cls; if (html != null) e.innerHTML = html; return e; }
  function esc(s) { return String(s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }
  function shuffle(a) { for (var i = a.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)), t = a[i]; a[i] = a[j]; a[j] = t; } return a; }
  function fullText(q, mode) { var last = q.q; if (mode === 'qb') last = 'For 10 points, ' + last.charAt(0).toLowerCase() + last.slice(1); return (q.lead ? q.lead + ' ' : '') + last; }
  function ansLine(q) { var o = (q.ok || []).filter(function (x) { return x.length > 1; }); return '<b>' + esc(q.a) + '</b>' + (q.prompt && q.prompt.length ? ' <span class="kb-hint">(ask for more on “' + esc(q.prompt.join('”, “')) + '”)</span>' : '') + (o.length ? '<br><span class="kb-hint">Also accept: ' + esc(o.slice(0, 5).join('; ')) + '</span>' : ''); }
  var P = {}; try { new URLSearchParams(location.search).forEach(function (v, k) { P[k] = v; }); } catch (e) { }
  var S = { mode: P.mode === 'qb' ? 'qb' : 'kb', who: P.who === 'team' ? 'team' : 'solo', level: P.level === 'ms' || P.level === 'hs' ? P.level : 'both', subs: {}, count: 10, speed: 2 };
  DATA.subjects.forEach(function (s) { S.subs[s.id] = !P.subject || P.subject === s.id; });
  var SPEED = [520, 330, 210], timers = [];
  function later(f, ms) { var t = setTimeout(f, ms); timers.push(t); return t; }
  function stopAll() { timers.forEach(clearTimeout); timers = []; document.removeEventListener('keydown', onKey); }
  var keyHandler = null; function onKey(e) { if (keyHandler) keyHandler(e); }

  /* ---------- the settings ---------- */
  function setup() {
    stopAll(); host.innerHTML = '';
    function radios(name, legend, opts) { return '<fieldset><legend>' + legend + '</legend>' + opts.map(function (o) { return '<label><input type="radio" name="kb-' + name + '" value="' + o[0] + '"' + (String(S[name]) === String(o[0]) ? ' checked' : '') + '> <span>' + o[1] + '</span></label>'; }).join('') + '</fieldset>'; }
    var f = el('form', 'kb-set',
      radios('mode', 'Rules', [['kb', '<b>Knowledge Bowl</b>: 1 point, no penalty'], ['qb', '<b>Quiz bowl</b>: 10 points, −5 for an early miss']]) +
      radios('who', 'Who is playing', [['solo', '<b>Just me</b>: I buzz and type'], ['team', '<b>Teams</b>: I read aloud and keep score']]) +
      radios('level', 'Level', [['ms', 'Middle school'], ['hs', 'High school'], ['both', 'Both']]) +
      radios('count', 'Questions', [[10, '10'], [20, '20'], [45, '45 (a Knowledge Bowl round)']]) +
      radios('speed', 'Reading speed', [[1, 'Slow'], [2, 'Normal'], [3, 'Fast']]) +
      '<fieldset class="kb-subs"><legend>Subjects</legend><div class="kb-subgrid">' + DATA.subjects.map(function (s) { return '<label><input type="checkbox" name="kb-sub" value="' + s.id + '"' + (S.subs[s.id] ? ' checked' : '') + '> <span>' + s.icon + ' ' + esc(s.name) + '</span></label>'; }).join('') + '</div></fieldset>');
    host.appendChild(f);
    var bar = el('div', 'kb-bar'), go = el('button', 'kb-btn main', 'Start'), all = el('button', 'kb-btn', 'All subjects'), msg = el('span', 'kb-hint');
    go.type = 'button'; all.type = 'button'; bar.appendChild(go); bar.appendChild(all); bar.appendChild(msg); host.appendChild(bar);
    function read() {
      ['mode', 'who', 'level', 'count', 'speed'].forEach(function (n) { var r = f.querySelector('input[name="kb-' + n + '"]:checked'); if (r) S[n] = /^\d+$/.test(r.value) ? +r.value : r.value; });
      [].forEach.call(f.querySelectorAll('input[name="kb-sub"]'), function (c) { S.subs[c.value] = c.checked; });
      var n = pool().length; msg.textContent = n ? n + ' questions match.' : 'Choose at least one subject.'; go.disabled = !n;
    }
    f.addEventListener('change', read); read();
    all.addEventListener('click', function () { [].forEach.call(f.querySelectorAll('input[name="kb-sub"]'), function (c) { c.checked = true; }); read(); });
    go.addEventListener('click', function () { read(); var qs = shuffle(pool()).slice(0, S.count); if (S.who === 'team') team(qs); else solo(qs); });

    var savedMisses = missedQuestions();
    if (savedMisses.length) {
      var mbox = el('div', 'kb-missbox');
      var mbar = el('div', 'kb-bar');
      var drill = el('button', 'kb-btn drill', '🎯 Drill my misses (' + savedMisses.length + ')');
      var clr = el('button', 'kb-btn', 'Clear misses');
      drill.type = clr.type = 'button';
      mbar.appendChild(drill); mbar.appendChild(clr);
      mbox.appendChild(mbar);
      mbox.appendChild(el('p', 'kb-hint', 'Missed questions are saved only in this browser and clear automatically once you answer them right.'));
      host.appendChild(mbox);
      drill.addEventListener('click', function () { read(); var qs = shuffle(missedQuestions()); if (qs.length) { if (S.who === 'team') team(qs); else solo(qs); } });
      clr.addEventListener('click', function () { clearMisses(); setup(); });
    }
  }
  function pool() { return DATA.questions.filter(function (q) { return S.subs[q.c] && (S.level === 'both' || q.l === S.level); }); }

  /* ---------- one player ---------- */
  function solo(qs) {
    var i = 0, score = 0, log = [], per = S.mode === 'kb' ? 1 : 10, T = S.mode === 'kb' ? 15 : 8;
    function next() {
      stopAll(); if (i >= qs.length) return summary();
      var q = qs[i], text = fullText(q, S.mode).split(' '), shown = 0, done = false, buzzed = false, over = false, prompted = false, left = T;
      host.innerHTML = '';
      var top = el('div', 'kb-top', '<span>Question ' + (i + 1) + ' of ' + qs.length + ' · ' + (S.mode === 'kb' ? 'Knowledge Bowl rules' : 'Quiz bowl rules') + '</span><span class="kb-score">Score: ' + score + '</span>');
      var cat = el('div', 'kb-cat', esc(SUB[q.c] ? SUB[q.c].name : '') + ' · ' + (q.l === 'ms' ? 'middle school' : 'high school'));
      var body = el('p', 'kb-q'); body.setAttribute('aria-live', 'off');
      var act = el('div', 'kb-bar'), buzz = el('button', 'kb-btn buzz', '🔔 Buzz'), hint = el('p', 'kb-hint', 'Press the space bar or the button to buzz.');
      buzz.type = 'button'; act.appendChild(buzz);
      host.appendChild(top); host.appendChild(cat); host.appendChild(body); host.appendChild(act); host.appendChild(hint);
      function draw() { body.textContent = text.slice(0, shown).join(' '); }
      function tick() { if (buzzed || over) return; if (shown < text.length) { shown++; draw(); later(tick, SPEED[S.speed - 1] * (/[.?!,”]$/.test(text[shown - 1]) ? 1.8 : 1)); } else { done = true; wait(); } }
      function wait() { var n = S.mode === 'kb' ? 10 : 5; hint.textContent = 'The question is finished. ' + n + ' seconds to buzz.'; later(function () { if (!buzzed && !over) finish('time', ''); }, n * 1000); }
      function doBuzz() {
        if (buzzed || over) return; buzzed = true; timers.forEach(clearTimeout); timers = [];
        act.innerHTML = ''; var form = el('form', 'kb-answer'), inp = el('input'), ok = el('button', 'kb-btn main', 'Answer'), clock = el('span', 'kb-clock', left + ' s');
        inp.type = 'text'; inp.autocomplete = 'off'; inp.autocapitalize = 'off'; inp.spellcheck = false; inp.setAttribute('aria-label', 'Your answer'); ok.type = 'submit';
        form.appendChild(inp); form.appendChild(ok); form.appendChild(clock); act.appendChild(form); inp.focus();
        hint.textContent = done ? 'Type your answer and press Enter.' : 'You stopped the question early. Type your answer and press Enter.';
        (function count() { later(function () { if (over) return; left--; clock.textContent = left + ' s'; clock.className = 'kb-clock' + (left <= 5 ? ' low' : ''); if (left <= 0) finish(check(q, inp.value) === 'right' ? 'right' : 'time', inp.value); else count(); }, 1000); })();
        form.addEventListener('submit', function (e) { e.preventDefault(); if (over) return; var r = check(q, inp.value);
          if (r === 'prompt' && !prompted) { prompted = true; hint.textContent = 'Right so far, but be more specific.'; inp.select(); return; }
          finish(r === 'right' ? 'right' : 'wrong', inp.value); });
      }
      function finish(res, given) {
        if (over) return; over = true; timers.forEach(clearTimeout); timers = [];
        var early = buzzed && !done, pts = res === 'right' ? per : (S.mode === 'qb' && early && res !== 'time' ? -5 : (S.mode === 'qb' && early && res === 'time' ? -5 : 0));
        score += pts; log.push({ q: q, res: res, pts: pts }); i++;
        recordResult(q, res === 'right');
        body.innerHTML = esc(text.slice(0, shown).join(' ')) + (shown < text.length ? ' <span class="kb-rest">' + esc(text.slice(shown).join(' ')) + '</span>' : '');
        act.innerHTML = '';
        var box = el('div', 'kb-res ' + (res === 'right' ? 'good' : 'bad'), (res === 'right' ? '<b>Right.</b> ' : res === 'time' ? '<b>Time.</b> ' : '<b>Not this time.</b> ') + (pts ? (pts > 0 ? '+' + pts : '−' + (-pts)) + (Math.abs(pts) === 1 ? ' point. ' : ' points. ') : '') + (given && res !== 'right' ? 'You said “' + esc(given) + '”. ' : '') + 'The answer: ' + ansLine(q));
        var nb = el('button', 'kb-btn main', i >= qs.length ? 'See the result' : 'Next question'); nb.type = 'button';
        host.insertBefore(box, act); act.appendChild(nb); hint.textContent = 'Press Enter for the next one.'; top.querySelector('.kb-score').textContent = 'Score: ' + score;
        nb.focus(); nb.addEventListener('click', next);
      }
      buzz.addEventListener('click', doBuzz);
      keyHandler = function (e) { if ((e.key === ' ' || e.code === 'Space') && !buzzed && !over && e.target.tagName !== 'INPUT') { e.preventDefault(); doBuzz(); } };
      document.addEventListener('keydown', onKey);
      later(tick, 700);
    }
    function summary() {
      stopAll(); host.innerHTML = '';
      var right = log.filter(function (x) { return x.res === 'right'; }).length, by = {};
      log.forEach(function (x) { var k = x.q.c; by[k] = by[k] || [0, 0]; by[k][1]++; if (x.res === 'right') by[k][0]++; });
      host.appendChild(el('h2', '', 'Round over: ' + score + (Math.abs(score) === 1 ? ' point' : ' points')));
      host.appendChild(el('p', 'kb-intro', right + ' of ' + log.length + ' right.' + (S.mode === 'qb' ? ' Early misses cost 5 points each: ' + log.filter(function (x) { return x.pts < 0; }).length + '.' : '')));
      host.appendChild(el('table', 'kb-sum', '<thead><tr><th>Subject</th><th>Right</th></tr></thead><tbody>' + Object.keys(by).map(function (k) { return '<tr><td>' + esc(SUB[k].name) + '</td><td>' + by[k][0] + ' of ' + by[k][1] + '</td></tr>'; }).join('') + '</tbody>'));
      var miss = log.filter(function (x) { return x.res !== 'right'; });
      if (miss.length) { host.appendChild(el('h3', '', 'To look up')); host.appendChild(el('ul', 'kb-list', miss.map(function (x) { var st = SUB[x.q.c].study[0]; return '<li><b>' + esc(x.q.a) + '</b> (' + esc(SUB[x.q.c].name) + '): <a href="' + st[0] + '">' + esc(st[1]) + '</a> · <a href="/knowledge-bowl/what-to-know/?subject=' + encodeURIComponent(x.q.c) + '">What to Know</a></li>'; }).join(''))); }
      var bar = el('div', 'kb-bar'), again = el('button', 'kb-btn main', 'Play again'), ch = el('button', 'kb-btn', 'Change the settings'); again.type = ch.type = 'button';
      bar.appendChild(again);
      if (miss.length) {
        var dm = el('button', 'kb-btn drill', '🎯 Drill the ' + miss.length + ' I missed');
        dm.type = 'button';
        bar.appendChild(dm);
        dm.addEventListener('click', function () { solo(shuffle(miss.map(function (x) { return x.q; }))); });
      }
      bar.appendChild(ch); host.appendChild(bar);
      again.addEventListener('click', function () { solo(shuffle(pool()).slice(0, S.count)); }); ch.addEventListener('click', setup);
    }
    next();
  }

  /* ---------- a reader with teams ---------- */
  function team(qs) {
    stopAll();
    var i = 0, teams = [{ n: 'Team 1', p: 0 }, { n: 'Team 2', p: 0 }, { n: 'Team 3', p: 0 }], nTeams = S.mode === 'kb' ? 3 : 2, per = S.mode === 'kb' ? 1 : 10, T = S.mode === 'kb' ? 15 : 5;
    function draw() {
      stopAll(); host.innerHTML = '';
      if (i >= qs.length) {
        host.appendChild(el('h2', '', 'Round over')); var o = teams.slice(0, nTeams).slice().sort(function (a, b) { return b.p - a.p; });
        host.appendChild(el('table', 'kb-sum', '<thead><tr><th>Team</th><th>Points</th></tr></thead><tbody>' + o.map(function (t) { return '<tr><td>' + esc(t.n) + '</td><td>' + t.p + '</td></tr>'; }).join('') + '</tbody>'));
        var b2 = el('div', 'kb-bar'), ag = el('button', 'kb-btn main', 'Another round, same teams'), ch = el('button', 'kb-btn', 'Change the settings'); ag.type = ch.type = 'button'; b2.appendChild(ag); b2.appendChild(ch); host.appendChild(b2);
        ag.addEventListener('click', function () { qs = shuffle(pool()).slice(0, S.count); i = 0; draw(); }); ch.addEventListener('click', setup); return;
      }
      var q = qs[i];
      host.appendChild(el('div', 'kb-top', '<span>Question ' + (i + 1) + ' of ' + qs.length + ' · ' + (S.mode === 'kb' ? 'Knowledge Bowl rules' : 'Quiz bowl rules') + ' · you are the reader</span>'));
      host.appendChild(el('div', 'kb-cat', esc(SUB[q.c].name) + ' · ' + (q.l === 'ms' ? 'middle school' : 'high school')));
      host.appendChild(el('p', 'kb-q', esc(fullText(q, S.mode))));
      host.appendChild(el('div', 'kb-ansline', 'Answer: ' + ansLine(q)));
      var bar = el('div', 'kb-bar'), tb = el('button', 'kb-btn', 'Start ' + T + ' seconds'), clock = el('span', 'kb-clock', ''), nx = el('button', 'kb-btn main', i + 1 >= qs.length ? 'Finish' : 'Next question'), two = el('button', 'kb-btn', nTeams === 3 ? 'Two teams' : 'Three teams');
      tb.type = nx.type = two.type = 'button'; bar.appendChild(tb); bar.appendChild(clock); bar.appendChild(nx); bar.appendChild(two); host.appendChild(bar);
      var grid = el('div', 'kb-teams');
      teams.slice(0, nTeams).forEach(function (t) {
        var c = el('div', 'kb-team'), name = el('input'), pts = el('div', 'kb-pts', String(t.p)), row = el('div', 'kb-row');
        name.value = t.n; name.setAttribute('aria-label', 'Team name'); name.addEventListener('input', function () { t.n = name.value || 'Team'; });
        function b(label, d) { var x = el('button', 'kb-btn', label); x.type = 'button'; x.addEventListener('click', function () { t.p += d; pts.textContent = String(t.p); }); row.appendChild(x); }
        b('Right +' + per, per); if (S.mode === 'qb') b('Early miss −5', -5); b('Undo', 0);
        row.lastChild.addEventListener('click', function () { var v = prompt('Set the score for ' + t.n, String(t.p)); if (v !== null && /^-?\d+$/.test(v.trim())) { t.p = +v; pts.textContent = String(t.p); } });
        row.lastChild.textContent = 'Fix score';
        c.appendChild(name); c.appendChild(pts); c.appendChild(row); grid.appendChild(c);
      });
      host.appendChild(grid);
      host.appendChild(el('p', 'kb-hint', S.mode === 'kb' ? 'Read the subject, then the question. Stop when a team buzzes. A wrong answer costs nothing, and the other teams may then answer.' : 'Read until a player buzzes. A wrong answer before you finish costs that team 5 points, and you finish the question for the other team.'));
      tb.addEventListener('click', function () { timers.forEach(clearTimeout); timers = []; var left = T; clock.className = 'kb-clock'; clock.textContent = left + ' s'; (function c() { later(function () { left--; clock.textContent = left > 0 ? left + ' s' : 'Time'; clock.className = 'kb-clock' + (left <= 5 ? ' low' : ''); if (left > 0) c(); }, 1000); })(); });
      nx.addEventListener('click', function () { i++; draw(); });
      two.addEventListener('click', function () { nTeams = nTeams === 3 ? 2 : 3; draw(); });
    }
    draw();
  }
  setup();
})();
