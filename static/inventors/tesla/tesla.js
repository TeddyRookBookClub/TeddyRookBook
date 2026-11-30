/* /inventors/tesla-experiments/: reading level, live labs, "copy table", and redrawing the labs when the theme changes.
   Every page works without this file: all four explanations are then shown one under another. */
(function () {
  var root = document.querySelector('.tc'); if (!root) return;
  var KEY = 'tc-level', level = 's';
  try { level = localStorage.getItem(KEY) || 's'; } catch (e) {}
  if (!/^[ksep]$/.test(level)) level = 's';
  function show() {
    root.setAttribute('data-level', level);
    [].forEach.call(root.querySelectorAll('[data-lv]'), function (b) { if (b.tagName === 'BUTTON') b.setAttribute('aria-pressed', b.getAttribute('data-lv') === level); });
    var n = root.querySelector('.tc-lvname'); if (n) { var b = root.querySelector('button[data-lv="' + level + '"]'); if (b) n.textContent = b.getAttribute('data-name'); }
  }
  root.addEventListener('click', function (ev) {
    var b = ev.target.closest ? ev.target.closest('button[data-lv]') : null; if (!b) return;
    level = b.getAttribute('data-lv'); try { localStorage.setItem(KEY, level); } catch (e) {} show();
  });
  show();

  var stops = [];
  function labs() {
    stops.forEach(function (s) { try { s(); } catch (e) {} }); stops = [];
    if (!window.TClab) return;
    [].forEach.call(root.querySelectorAll('[data-lab]'), function (box) { var f = window.TClab[box.getAttribute('data-lab')]; if (f) stops.push(f(box, { small: box.hasAttribute('data-small') })); });
  }
  labs();
  new MutationObserver(function () { labs(); }).observe(document.documentElement, { attributes: true, attributeFilter: ['data-theme'] });

  var cp = document.getElementById('tc-copy');
  if (cp) cp.addEventListener('click', function () {
    var rows = [].map.call(root.querySelectorAll('.tc-table tr'), function (tr) {
      return [].map.call(tr.children, function (td) {
        var c = td.cloneNode(true); [].forEach.call(c.querySelectorAll('.tc-lv:not([data-lv="' + level + '"])'), function (x) { x.remove(); }); [].forEach.call(c.querySelectorAll('.tc-lvlab'), function (x) { x.remove(); });
        return c.textContent.replace(/\s+/g, ' ').trim();
      }).join('\t');
    }).join('\n'), msg = document.getElementById('tc-copymsg');
    (navigator.clipboard ? navigator.clipboard.writeText(rows) : Promise.reject()).then(function () { msg.textContent = 'Copied. Paste into any spreadsheet.'; }, function () { msg.textContent = 'Copying was blocked here. Select the table and copy it by hand.'; });
  });
})();
