/* /logic/symbols/: the search box and "click a symbol to copy it". The table itself is plain HTML. */
(function () {
  'use strict';
  var root = document.querySelector('.lsy'); if (!root) return;
  var tools = root.querySelector('.lsy-tools'), q = document.getElementById('lsy-q'), msg = document.getElementById('lsy-msg');
  if (tools) tools.hidden = false;
  var rows = [].slice.call(root.querySelectorAll('.lsy-t tbody tr'));
  function filter() {
    var words = (q.value || '').toLowerCase().split(/\s+/).filter(Boolean), shown = 0;
    rows.forEach(function (r) { var f = r.getAttribute('data-find') || '', ok = words.every(function (w) { return f.indexOf(w) >= 0; }); r.hidden = !ok; if (ok) shown++; });
    [].slice.call(root.querySelectorAll('.lsy-sec[id]')).forEach(function (s) { var t = s.querySelector('.lsy-t'); if (t) s.hidden = !s.querySelector('tbody tr:not([hidden])'); });
    msg.textContent = words.length ? (shown ? shown + (shown === 1 ? ' symbol matches.' : ' symbols match.') : 'No symbol matches. Try a shorter word.') : 'Click a symbol to copy it.';
  }
  if (q) q.addEventListener('input', filter);
  root.addEventListener('click', function (e) {
    var b = e.target.closest ? e.target.closest('.lsy-sym') : null; if (!b) return;
    var s = b.getAttribute('data-copy');
    function done(ok) { msg.textContent = ok ? 'Copied ' + s : 'Could not copy; select the symbol and copy it by hand.'; }
    try { navigator.clipboard.writeText(s).then(function () { done(true); }, function () { done(false); }); } catch (err) { done(false); }
  });
})();
