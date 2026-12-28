(function () {
  "use strict";
  var dataEl = document.getElementById("rc-data");
  var app = document.getElementById("rc-app");
  if (!dataEl || !app) return;

  var DATA = JSON.parse(dataEl.textContent);
  var CARDS = DATA.cards || [];
  var SUITS = DATA.suits || [];
  var PALACES = DATA.palaces || { home: [], rome: [] };
  var CURATED = DATA.walkthrough || [];

  var BY_CODE = {};
  CARDS.forEach(function (c) { BY_CODE[c.code] = c; });

  var STORE_KEY = "trb-roman-cards-v1";
  function loadState() {
    try { return JSON.parse(localStorage.getItem(STORE_KEY) || "{}"); }
    catch (e) { return {}; }
  }
  function saveState(patch) {
    var s = loadState();
    Object.keys(patch).forEach(function (k) { s[k] = patch[k]; });
    try { localStorage.setItem(STORE_KEY, JSON.stringify(s)); } catch (e) {}
  }

  function esc(str) {
    return String(str == null ? "" : str)
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;");
  }

  function shuffle(arr) {
    var a = arr.slice();
    for (var i = a.length - 1; i > 0; i--) {
      var j = Math.floor(Math.random() * (i + 1));
      var t = a[i]; a[i] = a[j]; a[j] = t;
    }
    return a;
  }

  function lowerFirst(s) {
    if (!s) return "";
    return s.charAt(0).toLowerCase() + s.slice(1);
  }

  function autoScene(codes) {
    if (codes.length === 1) {
      var c = BY_CODE[codes[0]];
      return '<span class="rc-hl-p">' + esc(c.person) + '</span> is <span class="rc-hl-a">' + esc(lowerFirst(c.action)) + '</span> with a <span class="rc-hl-o">' + esc(lowerFirst(c.object)) + '</span> (solo final card #52).';
    }
    var c1 = BY_CODE[codes[0]], c2 = BY_CODE[codes[1]], c3 = BY_CODE[codes[2]];
    return '<span class="rc-hl-p">' + esc(c1.person) + '</span> is <span class="rc-hl-a">' + esc(lowerFirst(c2.action)) + '</span> with <span class="rc-hl-o">' + esc(lowerFirst(c3.object)) + '</span> ' + c3.icon;
  }

  function fmtTime(sec) {
    var m = Math.floor(sec / 60), s = sec % 60;
    return m + ":" + (s < 10 ? "0" : "") + s;
  }

  /* ================= 90s QUEST MODE & PRINT ================= */
  var retroBtn = document.getElementById("rc-retro-toggle");
  function setRetro(on) {
    app.classList.toggle("rc-retro", on);
    if (retroBtn) retroBtn.setAttribute("aria-pressed", on ? "true" : "false");
    saveState({ retro: !!on });
  }
  if (loadState().retro) setRetro(true);
  if (retroBtn) {
    retroBtn.addEventListener("click", function () {
      setRetro(!app.classList.contains("rc-retro"));
    });
  }
  var printBtn = document.getElementById("rc-print-btn");
  if (printBtn) {
    printBtn.addEventListener("click", function () { window.print(); });
  }

  /* Bespoke 1-page 52-Card Roman PAO Cheat Sheet PNG exporter */
  function buildCheatSheetCanvas() {
    var W = 2400, H = 1720, PAD = 56;
    var SERIF = 'Georgia, "Times New Roman", serif';
    var SANS = 'system-ui, -apple-system, "Segoe UI", Roboto, Helvetica, Arial, sans-serif';
    var GREEN = "#004225", GOLD = "#b8963e", INK = "#1a231e", MUTED = "#5a665f", LINE = "#cdd6d0";
    var cv = document.createElement("canvas");
    cv.width = W; cv.height = H;
    var ctx = cv.getContext("2d");

    ctx.fillStyle = "#ffffff";
    ctx.fillRect(0, 0, W, H);
    ctx.fillStyle = GREEN;
    ctx.fillRect(0, 0, W, 12);

    // Header
    ctx.fillStyle = GREEN;
    ctx.font = "700 44px " + SERIF;
    ctx.fillText("Roman History 52-Card PAO Deck — 1-Page Cheat Sheet", PAD, 68);
    ctx.fillStyle = MUTED;
    ctx.font = "500 20px " + SANS;
    ctx.fillText("753 BC – AD 1453 · Card 1 = Person · Card 2 = Action · Card 3 = Object · 17 three-card scenes + 1 solo card = 18 Memory Palace stops", PAD, 100);
    ctx.textAlign = "right";
    ctx.fillText("Teddy Rook Book", W - PAD, 66);
    ctx.textAlign = "left";
    ctx.fillStyle = GOLD;
    ctx.fillRect(PAD, 114, W - PAD * 2, 4);

    // 2x2 grid for the 4 suits (13 cards each)
    var gapX = 36, gapY = 28;
    var boxW = (W - PAD * 2 - gapX) / 2;
    var topY = 136;
    var boxH = (H - topY - 52 - gapY) / 2;
    var cols = [
      { label: "Card", w: 72 },
      { label: "Person", w: 280 },
      { label: "Action", w: 380 },
      { label: "Object", w: boxW - 72 - 280 - 380 }
    ];

    function fitText(text, maxW) {
      var s = String(text || "");
      if (ctx.measureText(s).width <= maxW) return s;
      while (s.length > 3 && ctx.measureText(s + "…").width > maxW) s = s.slice(0, -1);
      return s + "…";
    }

    SUITS.forEach(function (suit, si) {
      var colIdx = si % 2, rowIdx = Math.floor(si / 2);
      var bx = PAD + colIdx * (boxW + gapX);
      var by = topY + rowIdx * (boxH + gapY);
      var isRed = suit.color === "red";
      var headBg = isRed ? "#7a1c1c" : GREEN;

      // Suit header bar
      ctx.fillStyle = headBg;
      ctx.fillRect(bx, by, boxW, 40);
      ctx.fillStyle = "#ffffff";
      ctx.font = "700 21px " + SERIF;
      ctx.fillText(suit.sym + " " + suit.name + " — " + suit.era + " (" + suit.dates + ")", bx + 14, by + 27);

      // Column headers
      var cy = by + 40;
      ctx.fillStyle = isRed ? "#fdf3f3" : "#eef4f0";
      ctx.fillRect(bx, cy, boxW, 30);
      ctx.strokeStyle = LINE;
      ctx.lineWidth = 1.2;
      ctx.strokeRect(bx, cy, boxW, 30);
      ctx.fillStyle = isRed ? "#7a1c1c" : GREEN;
      ctx.font = "700 16px " + SANS;
      var cx = bx;
      cols.forEach(function (col) {
        ctx.fillText(col.label, cx + 8, cy + 20);
        cx += col.w;
      });

      // 13 card rows
      var suitCards = CARDS.filter(function (c) { return c.suit === suit.id; });
      var rowH = (boxH - 70) / 13;
      suitCards.forEach(function (c, ri) {
        var ry = cy + 30 + ri * rowH;
        ctx.fillStyle = ri % 2 === 1 ? "#f7f9f8" : "#ffffff";
        ctx.fillRect(bx, ry, boxW, rowH);
        ctx.strokeStyle = LINE;
        ctx.lineWidth = 1;
        ctx.strokeRect(bx, ry, boxW, rowH);

        var tx = bx, ty = ry + Math.round(rowH * 0.68);
        // Card pip
        ctx.fillStyle = isRed ? "#b3261e" : "#111111";
        ctx.font = "700 17px " + SANS;
        ctx.fillText(c.label, tx + 8, ty);
        tx += cols[0].w;

        // Person
        ctx.fillStyle = INK;
        ctx.font = "700 16px " + SANS;
        ctx.fillText(fitText(c.person, cols[1].w - 14), tx + 8, ty);
        tx += cols[1].w;

        // Action
        ctx.fillStyle = "#2b352f";
        ctx.font = "400 15.5px " + SANS;
        ctx.fillText(fitText(c.action, cols[2].w - 14), tx + 8, ty);
        tx += cols[2].w;

        // Object
        ctx.fillStyle = "#2b352f";
        ctx.font = "400 15.5px " + SANS;
        ctx.fillText(fitText(c.object, cols[3].w - 14), tx + 8, ty);
      });
    });

    // Footer
    ctx.fillStyle = MUTED;
    ctx.font = "400 17px " + SANS;
    ctx.fillText(window.location.host + window.location.pathname, PAD, H - 18);
    ctx.textAlign = "right";
    ctx.fillText("Learn 1 suit per day (13 cards) · Combine 3 cards per Memory Palace stop", W - PAD, H - 18);
    ctx.textAlign = "left";
    return cv;
  }

  var imgBtn = document.getElementById("rc-img-btn");
  if (imgBtn) {
    imgBtn.addEventListener("click", function () {
      var cv = buildCheatSheetCanvas();
      if (window.TRBSaveImg && window.TRBSaveImg.openPreview) {
        window.TRBSaveImg.openPreview([cv], "roman-history-52-card-pao-cheat-sheet.png");
      } else {
        var a = document.createElement("a");
        a.href = cv.toDataURL("image/png");
        a.download = "roman-history-52-card-pao-cheat-sheet.png";
        document.body.appendChild(a);
        a.click();
        setTimeout(function () { a.remove(); }, 500);
      }
    });
  }

  /* ================= TABS ================= */
  var tabBtns = app.querySelectorAll('[role="tab"]');
  var panels = app.querySelectorAll('[role="tabpanel"]');
  function switchTab(id) {
    tabBtns.forEach(function (b) {
      var on = b.dataset.tab === id;
      b.setAttribute("aria-selected", on ? "true" : "false");
    });
    panels.forEach(function (p) {
      p.hidden = p.id !== "panel-" + id;
    });
  }
  tabBtns.forEach(function (b) {
    b.addEventListener("click", function () { switchTab(b.dataset.tab); });
  });

  /* ================= TAB 1: 52-CARD EXPLORER ================= */
  var gridEl = document.getElementById("rc-card-grid");
  var searchEl = document.getElementById("rc-search");
  var countEl = document.getElementById("rc-count");
  var flipAllBtn = document.getElementById("rc-flip-all");
  var quizToggleBtn = document.getElementById("rc-quiz-toggle");
  var suitFilterBtns = app.querySelectorAll("[data-suit-filter]");
  var curSuit = "all";
  var allFlipped = false;

  function renderExplorer() {
    var q = (searchEl ? searchEl.value : "").trim().toLowerCase();
    var list = CARDS.filter(function (c) {
      if (curSuit !== "all" && c.suit !== curSuit) return false;
      if (!q) return true;
      var hay = (c.label + " " + c.code + " " + c.person + " " + c.dates + " " + c.action + " " + c.object + " " + c.hook).toLowerCase();
      return hay.indexOf(q) !== -1;
    });
    countEl.textContent = "Showing " + list.length + " of 52 cards. Click any card to flip between its playing-card face and full PAO breakdown.";
    gridEl.innerHTML = list.map(function (c) {
      return '<button type="button" class="rc-pcard is-' + c.color + (allFlipped ? " is-flipped" : "") + '" data-code="' + c.code + '">' +
        '<div class="rc-pcard-front">' +
          '<div class="rc-pcard-top"><span class="rc-pip">' + esc(c.label) + '</span><span class="rc-ico" aria-hidden="true">' + c.icon + '</span></div>' +
          '<div class="rc-person">' + esc(c.person) + '</div>' +
          '<div class="rc-dates">' + esc(c.dates) + '</div>' +
          '<div class="rc-pao-mini">' +
            '<div><span class="rc-tag rc-tag-a">A</span>' + esc(c.action) + '</div>' +
            '<div><span class="rc-tag rc-tag-o">O</span>' + esc(c.object) + '</div>' +
          '</div>' +
        '</div>' +
        '<div class="rc-pcard-back">' +
          '<div class="rc-pcard-top"><span class="rc-pip">' + esc(c.label) + '</span><span class="rc-ico" aria-hidden="true">' + c.icon + '</span></div>' +
          '<div><span class="rc-tag rc-tag-p">P</span><strong>' + esc(c.person) + '</strong> (' + esc(c.dates) + ')</div>' +
          '<div><span class="rc-tag rc-tag-a">A</span>' + esc(c.action) + '</div>' +
          '<div><span class="rc-tag rc-tag-o">O</span>' + esc(c.object) + '</div>' +
          '<div class="rc-hook">' + esc(c.hook) + '</div>' +
          '<div class="rc-flip-hint">Click to flip back</div>' +
        '</div>' +
      '</button>';
    }).join("");
  }

  gridEl.addEventListener("click", function (e) {
    var card = e.target.closest(".rc-pcard");
    if (card) card.classList.toggle("is-flipped");
  });

  suitFilterBtns.forEach(function (btn) {
    btn.addEventListener("click", function () {
      curSuit = btn.dataset.suitFilter;
      suitFilterBtns.forEach(function (b) { b.classList.toggle("is-on", b === btn); });
      renderExplorer();
    });
  });

  app.querySelectorAll("[data-era-jump]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      curSuit = btn.dataset.eraJump;
      suitFilterBtns.forEach(function (b) { b.classList.toggle("is-on", b.dataset.suitFilter === curSuit); });
      switchTab("explorer");
      renderExplorer();
    });
  });

  if (searchEl) searchEl.addEventListener("input", renderExplorer);
  if (flipAllBtn) {
    flipAllBtn.addEventListener("click", function () {
      allFlipped = !allFlipped;
      flipAllBtn.textContent = allFlipped ? "Unflip all" : "Flip all";
      gridEl.querySelectorAll(".rc-pcard").forEach(function (el) { el.classList.toggle("is-flipped", allFlipped); });
    });
  }
  if (quizToggleBtn) {
    quizToggleBtn.addEventListener("click", function () {
      var on = !gridEl.classList.contains("rc-quiz-mode");
      gridEl.classList.toggle("rc-quiz-mode", on);
      quizToggleBtn.setAttribute("aria-pressed", on ? "true" : "false");
      quizToggleBtn.classList.toggle("is-on", on);
      if (on) {
        allFlipped = false;
        flipAllBtn.textContent = "Flip all";
        gridEl.querySelectorAll(".rc-pcard").forEach(function (el) { el.classList.remove("is-flipped"); });
      }
    });
  }
  renderExplorer();

  /* ================= TAB 2: 3-CARD PAO LAB ================= */
  var labP = document.getElementById("rc-lab-p");
  var labA = document.getElementById("rc-lab-a");
  var labO = document.getElementById("rc-lab-o");
  var labStage = document.getElementById("rc-lab-stage");
  var labScene = document.getElementById("rc-lab-scene");
  var labDealBtn = document.getElementById("rc-lab-deal");
  var labHideBtn = document.getElementById("rc-lab-hide");
  var labHidden = false;

  var optHtml = CARDS.map(function (c) {
    return '<option value="' + c.code + '">' + esc(c.label + " — " + c.person) + '</option>';
  }).join("");
  labP.innerHTML = optHtml;
  labA.innerHTML = optHtml;
  labO.innerHTML = optHtml;
  labP.value = "KC";
  labA.value = "7H";
  labO.value = "10S";

  function renderSlotCard(code, role, roleLabel, roleClass, valText, hide) {
    var c = BY_CODE[code];
    return '<div class="rc-slot ' + roleClass + ' is-' + c.color + (hide ? " is-hidden" : "") + '">' +
      '<div class="rc-pcard-top rc-slot-cardhead"><span class="rc-pip">' + esc(c.label) + '</span><span class="rc-ico" aria-hidden="true">' + c.icon + '</span></div>' +
      '<div class="rc-slot-role">' + roleLabel + '</div>' +
      '<div class="rc-slot-val">' + esc(valText) + '</div>' +
      '<div class="rc-slot-sub">' + esc(c.person) + ' (' + esc(c.dates) + ')</div>' +
    '</div>';
  }

  function renderLab() {
    var c1 = BY_CODE[labP.value], c2 = BY_CODE[labA.value], c3 = BY_CODE[labO.value];
    labStage.innerHTML = '<div class="rc-trio">' +
      renderSlotCard(c1.code, "p", "Card 1 · Person", "rc-slot-p", c1.person, labHidden) +
      renderSlotCard(c2.code, "a", "Card 2 · Action", "rc-slot-a", c2.action, labHidden) +
      renderSlotCard(c3.code, "o", "Card 3 · Object", "rc-slot-o", c3.object, labHidden) +
    '</div>';
    labScene.innerHTML = '<div class="rc-dialogue-kicker">' + (labHidden ? "Decode Quiz — Name all 3 cards from this scene" : "Combined PAO Picture") + '</div>' +
      '<div>' + autoScene([c1.code, c2.code, c3.code]) + '</div>';
  }

  [labP, labA, labO].forEach(function (sel) { sel.addEventListener("change", renderLab); });
  labDealBtn.addEventListener("click", function () {
    var pick = shuffle(CARDS).slice(0, 3);
    labP.value = pick[0].code;
    labA.value = pick[1].code;
    labO.value = pick[2].code;
    renderLab();
  });
  labHideBtn.addEventListener("click", function () {
    labHidden = !labHidden;
    labHideBtn.setAttribute("aria-pressed", labHidden ? "true" : "false");
    labHideBtn.classList.toggle("is-on", labHidden);
    labHideBtn.textContent = labHidden ? "👁️ Reveal cards" : "🙈 Hide cards (decode quiz)";
    renderLab();
  });
  renderLab();

  /* ================= TAB 3: FULL 52-CARD WALKTHROUGH ================= */
  var walkCuratedBtn = document.getElementById("rc-walk-curated");
  var walkShuffleBtn = document.getElementById("rc-walk-shuffle");
  var walkPalaceSel = document.getElementById("rc-walk-palace");
  var walkViewBtn = document.getElementById("rc-walk-view-toggle");
  var walkQuizBtn = document.getElementById("rc-walk-quiz");
  var walkPrevBtn = document.getElementById("rc-walk-prev");
  var walkNextBtn = document.getElementById("rc-walk-next");
  var walkPosEl = document.getElementById("rc-walk-pos");
  var walkDotsEl = document.getElementById("rc-walk-dots");
  var walkStageEl = document.getElementById("rc-walk-stage");
  var walkStepUi = document.getElementById("rc-walk-step-ui");
  var walkAllUi = document.getElementById("rc-walk-all-ui");

  var walkDeck = CURATED.slice();
  var walkIdx = 0;
  var walkShowAll = false;
  var walkHideCards = false;

  function buildRandomWalkthrough() {
    var shuf = shuffle(CARDS.map(function (c) { return c.code; }));
    var stops = [];
    for (var i = 0; i < 17; i++) {
      var trio = shuf.slice(i * 3, i * 3 + 3);
      stops.push({ stop: i + 1, cards: trio, scene: null });
    }
    stops.push({ stop: 18, cards: [shuf[51]], scene: null });
    return stops;
  }

  function renderWalkthrough() {
    var palace = PALACES[walkPalaceSel.value] || PALACES.home;
    walkStepUi.hidden = walkShowAll;
    walkAllUi.hidden = !walkShowAll;

    if (!walkShowAll) {
      var item = walkDeck[walkIdx];
      var loc = palace[walkIdx] || { stop: walkIdx + 1, name: "Stop " + (walkIdx + 1), cue: "" };
      walkPosEl.textContent = "Stop " + (walkIdx + 1) + " of 18 (Cards " + (walkIdx * 3 + 1) + (item.cards.length === 3 ? "–" + (walkIdx * 3 + 3) : " · Final") + ")";
      walkPrevBtn.disabled = walkIdx === 0;
      walkNextBtn.disabled = walkIdx === 17;

      walkDotsEl.innerHTML = walkDeck.map(function (_, i) {
        return '<button type="button" class="rc-dot' + (i === walkIdx ? " is-cur" : "") + '" data-wstop="' + i + '">' + (i + 1) + '</button>';
      }).join("");

      var cardsHtml = "";
      if (item.cards.length === 3) {
        var c1 = BY_CODE[item.cards[0]], c2 = BY_CODE[item.cards[1]], c3 = BY_CODE[item.cards[2]];
        cardsHtml = '<div class="rc-trio">' +
          renderSlotCard(c1.code, "p", "Card " + (walkIdx * 3 + 1) + " · Person", "rc-slot-p", c1.person, walkHideCards) +
          renderSlotCard(c2.code, "a", "Card " + (walkIdx * 3 + 2) + " · Action", "rc-slot-a", c2.action, walkHideCards) +
          renderSlotCard(c3.code, "o", "Card " + (walkIdx * 3 + 3) + " · Object", "rc-slot-o", c3.object, walkHideCards) +
        '</div>';
      } else {
        var cSolo = BY_CODE[item.cards[0]];
        cardsHtml = '<div class="rc-trio is-solo">' +
          renderSlotCard(cSolo.code, "p", "Card 52 · Solo Final Card", "rc-slot-p", cSolo.person + " — " + cSolo.action + " (" + cSolo.object + ")", walkHideCards) +
        '</div>';
      }

      var sceneHtml = item.scene ? esc(item.scene) : autoScene(item.cards);
      walkStageEl.innerHTML =
        '<div class="rc-stop-banner"><h3>Stop ' + loc.stop + ': ' + esc(loc.name) + '</h3><span>' + esc(loc.cue) + '</span></div>' +
        cardsHtml +
        '<div class="rc-dialogue"><div class="rc-dialogue-kicker">Picture this at ' + esc(loc.name) + '</div><div>' + sceneHtml + '</div></div>';
    } else {
      walkAllUi.innerHTML = walkDeck.map(function (item, idx) {
        var loc = palace[idx] || { stop: idx + 1, name: "Stop " + (idx + 1), cue: "" };
        var chips = walkHideCards
          ? '<span class="mc-small">Cards hidden for recall</span>'
          : item.cards.map(function (code) {
              var c = BY_CODE[code];
              return '<span class="rc-chip is-' + c.color + '">' + esc(c.label) + ' ' + esc(c.person) + '</span>';
            }).join("");
        var sceneHtml = item.scene ? esc(item.scene) : autoScene(item.cards);
        return '<div class="rc-all-stop">' +
          '<strong>Stop ' + loc.stop + ': ' + esc(loc.name) + '</strong> <span class="mc-small">(' + esc(loc.cue) + ')</span>' +
          '<div class="rc-mini-chips">' + chips + '</div>' +
          '<div>' + sceneHtml + '</div>' +
        '</div>';
      }).join("");
    }
  }

  walkDotsEl.addEventListener("click", function (e) {
    var b = e.target.closest("[data-wstop]");
    if (!b) return;
    walkIdx = parseInt(b.dataset.wstop, 10);
    renderWalkthrough();
  });
  walkPrevBtn.addEventListener("click", function () { if (walkIdx > 0) { walkIdx--; renderWalkthrough(); } });
  walkNextBtn.addEventListener("click", function () { if (walkIdx < 17) { walkIdx++; renderWalkthrough(); } });
  walkPalaceSel.addEventListener("change", renderWalkthrough);
  walkCuratedBtn.addEventListener("click", function () {
    walkDeck = CURATED.slice();
    walkIdx = 0;
    walkCuratedBtn.classList.add("is-on");
    renderWalkthrough();
  });
  walkShuffleBtn.addEventListener("click", function () {
    walkDeck = buildRandomWalkthrough();
    walkIdx = 0;
    walkCuratedBtn.classList.remove("is-on");
    renderWalkthrough();
  });
  walkViewBtn.addEventListener("click", function () {
    walkShowAll = !walkShowAll;
    walkViewBtn.setAttribute("aria-pressed", walkShowAll ? "true" : "false");
    walkViewBtn.classList.toggle("is-on", walkShowAll);
    walkViewBtn.textContent = walkShowAll ? "🃏 Step-by-step view" : "📋 Show all 18 stops at once";
    renderWalkthrough();
  });
  walkQuizBtn.addEventListener("click", function () {
    walkHideCards = !walkHideCards;
    walkQuizBtn.setAttribute("aria-pressed", walkHideCards ? "true" : "false");
    walkQuizBtn.classList.toggle("is-on", walkHideCards);
    walkQuizBtn.textContent = walkHideCards ? "👁️ Show cards" : "🙈 Hide cards (recall test)";
    renderWalkthrough();
  });
  renderWalkthrough();

  /* ================= TAB 4: SUIT-BY-SUIT FLASHCARD DRILL ================= */
  var drillScopeSel = document.getElementById("rc-drill-scope");
  var drillDirSel = document.getElementById("rc-drill-dir");
  var drillOrderSel = document.getElementById("rc-drill-order");
  var drillStartBtn = document.getElementById("rc-drill-start");
  var drillClearBtn = document.getElementById("rc-drill-clear-misses");
  var drillStatsEl = document.getElementById("rc-drill-stats");
  var drillProgEl = document.getElementById("rc-drill-prog");
  var drillStageEl = document.getElementById("rc-drill-stage");
  var missedOptEl = document.getElementById("rc-missed-opt");

  var drillQueue = [];
  var drillPos = 0;
  var drillRight = 0;
  var drillRevealed = false;

  function getMissed() { return loadState().missed || []; }
  function setMissed(list) {
    var uniq = [];
    list.forEach(function (x) { if (uniq.indexOf(x) === -1) uniq.push(x); });
    saveState({ missed: uniq });
    if (missedOptEl) missedOptEl.textContent = String(uniq.length);
  }
  setMissed(getMissed());

  function startDrill() {
    var scope = drillScopeSel.value;
    var pool;
    if (scope === "all") pool = CARDS.slice();
    else if (scope === "missed") {
      var m = getMissed();
      pool = CARDS.filter(function (c) { return m.indexOf(c.code) !== -1; });
    } else {
      pool = CARDS.filter(function (c) { return c.suit === scope; });
    }
    if (!pool.length) {
      drillStatsEl.textContent = "No missed cards saved yet—great job! Pick a suit to start drilling.";
      drillProgEl.style.width = "0%";
      drillStageEl.innerHTML = "";
      return;
    }
    drillQueue = drillOrderSel.value === "random" ? shuffle(pool) : pool;
    drillPos = 0;
    drillRight = 0;
    drillRevealed = false;
    renderDrillCard();
  }

  function renderDrillCard() {
    var total = drillQueue.length;
    if (drillPos >= total) {
      drillStatsEl.textContent = "Round complete! " + drillRight + " / " + total + " right. Saved misses: " + getMissed().length + ".";
      drillProgEl.style.width = "100%";
      drillStageEl.innerHTML = '<div class="rc-drill-card"><div class="rc-drill-big">🎉 ' + drillRight + ' / ' + total + '</div><p>Run it again or switch to the next suit.</p><div class="rc-drill-btns"><button type="button" class="mc-btn mc-primary" id="rc-drill-again">Drill again</button></div></div>';
      var again = document.getElementById("rc-drill-again");
      if (again) again.addEventListener("click", startDrill);
      return;
    }
    var c = drillQueue[drillPos];
    var dir = drillDirSel.value;
    drillStatsEl.textContent = "Card " + (drillPos + 1) + " of " + total + " · Score: " + drillRight + " · Saved misses: " + getMissed().length;
    drillProgEl.style.width = Math.round((drillPos / total) * 100) + "%";

    var frontHtml = dir === "card2pao"
      ? '<div class="rc-drill-big is-' + c.color + '">' + esc(c.label) + '</div><p class="mc-small">Name the Roman Person, Action, and Object.</p>'
      : '<div class="rc-drill-big">' + c.icon + '</div><div class="rc-person">' + esc(c.person) + '</div><p class="mc-small">Object: ' + esc(c.object) + ' · Action: ' + esc(c.action) + '</p><p class="mc-small">Which playing card is this?</p>';

    var ansHtml = drillRevealed
      ? '<div class="rc-drill-ans">' +
          '<div><strong>Card:</strong> <span class="rc-chip is-' + c.color + '">' + esc(c.label) + '</span></div>' +
          '<div><span class="rc-tag rc-tag-p">P</span><strong>' + esc(c.person) + '</strong> (' + esc(c.dates) + ')</div>' +
          '<div><span class="rc-tag rc-tag-a">A</span>' + esc(c.action) + '</div>' +
          '<div><span class="rc-tag rc-tag-o">O</span>' + esc(c.object) + ' ' + c.icon + '</div>' +
          '<div class="rc-hook">' + esc(c.hook) + '</div>' +
        '</div>' +
        '<div class="rc-drill-btns">' +
          '<button type="button" class="mc-btn mc-primary" id="rc-grade-ok">✓ Got it (1)</button>' +
          '<button type="button" class="mc-btn" id="rc-grade-no">✗ Missed — review again (2)</button>' +
        '</div>'
      : '<div class="rc-drill-btns"><button type="button" class="mc-btn mc-primary" id="rc-drill-reveal">Reveal Answer (Space)</button></div>';

    drillStageEl.innerHTML = '<div class="rc-drill-card">' + frontHtml + ansHtml + '</div>';

    var revBtn = document.getElementById("rc-drill-reveal");
    if (revBtn) revBtn.addEventListener("click", function () { drillRevealed = true; renderDrillCard(); });
    var okBtn = document.getElementById("rc-grade-ok");
    if (okBtn) okBtn.addEventListener("click", function () { gradeDrill(true); });
    var noBtn = document.getElementById("rc-grade-no");
    if (noBtn) noBtn.addEventListener("click", function () { gradeDrill(false); });
  }

  function gradeDrill(ok) {
    var c = drillQueue[drillPos];
    var m = getMissed();
    if (ok) {
      drillRight++;
      setMissed(m.filter(function (x) { return x !== c.code; }));
    } else {
      m.push(c.code);
      setMissed(m);
    }
    drillPos++;
    drillRevealed = false;
    renderDrillCard();
  }

  drillStartBtn.addEventListener("click", startDrill);
  drillClearBtn.addEventListener("click", function () { setMissed([]); drillStatsEl.textContent = "Cleared all saved misses."; });
  document.addEventListener("keydown", function (e) {
    var panel = document.getElementById("panel-drill");
    if (!panel || panel.hidden || !drillQueue.length || drillPos >= drillQueue.length) return;
    if (e.target && (e.target.tagName === "INPUT" || e.target.tagName === "SELECT")) return;
    if (e.code === "Space" && !drillRevealed) { e.preventDefault(); drillRevealed = true; renderDrillCard(); }
    else if (e.key === "1" && drillRevealed) { gradeDrill(true); }
    else if (e.key === "2" && drillRevealed) { gradeDrill(false); }
  });
  startDrill();

  /* ================= TAB 5: SHUFFLED DECK RECALL TRAINER ================= */
  var trainNSel = document.getElementById("rc-train-n");
  var trainPalaceSel = document.getElementById("rc-train-palace");
  var trainHintsCb = document.getElementById("rc-train-hints");
  var trainBeginBtn = document.getElementById("rc-train-begin");
  var trainStageEl = document.getElementById("rc-train-stage");
  var trainBestsEl = document.getElementById("rc-train-bests");

  var tState = null;
  var tTimer = null;

  function renderBests() {
    var b = loadState().bests || {};
    var parts = [];
    ["12", "24", "52"].forEach(function (k) {
      if (b[k]) parts.push(k + " cards: " + b[k].score + "/" + k + " (" + fmtTime(b[k].sec) + ")");
    });
    trainBestsEl.textContent = parts.length ? "Personal bests · " + parts.join(" · ") : "";
  }
  renderBests();

  function stopTimer() { if (tTimer) { clearInterval(tTimer); tTimer = null; } }

  function beginTraining() {
    stopTimer();
    var n = parseInt(trainNSel.value, 10);
    var deck = shuffle(CARDS.map(function (c) { return c.code; })).slice(0, n);
    var groups = [];
    for (var i = 0; i < deck.length; i += 3) groups.push(deck.slice(i, i + 3));
    tState = {
      n: n,
      palaceKey: trainPalaceSel.value,
      hints: trainHintsCb.checked,
      deck: deck,
      groups: groups,
      stopIdx: 0,
      phase: "encode",
      startMs: Date.now(),
      elapsedSec: 0,
      answers: new Array(n).fill(null),
      activeSlot: 0
    };
    tTimer = setInterval(function () {
      if (!tState || tState.phase !== "encode") return;
      tState.elapsedSec = Math.floor((Date.now() - tState.startMs) / 1000);
      var clk = document.getElementById("rc-t-clock");
      if (clk) clk.textContent = fmtTime(tState.elapsedSec);
    }, 500);
    renderTrainer();
  }

  function renderTrainer() {
    if (!tState) return;
    var palace = PALACES[tState.palaceKey] || PALACES.home;
    var totalStops = tState.groups.length;

    if (tState.phase === "encode") {
      var g = tState.groups[tState.stopIdx];
      var loc = palace[tState.stopIdx] || { stop: tState.stopIdx + 1, name: "Stop " + (tState.stopIdx + 1), cue: "" };
      var cardsHtml = "";
      if (g.length === 3) {
        var c1 = BY_CODE[g[0]], c2 = BY_CODE[g[1]], c3 = BY_CODE[g[2]];
        cardsHtml = '<div class="rc-trio">' +
          renderSlotCard(c1.code, "p", "Person", "rc-slot-p", tState.hints ? c1.person : "—", false) +
          renderSlotCard(c2.code, "a", "Action", "rc-slot-a", tState.hints ? c2.action : "—", false) +
          renderSlotCard(c3.code, "o", "Object", "rc-slot-o", tState.hints ? c3.object : "—", false) +
        '</div>';
      } else {
        var cs = BY_CODE[g[0]];
        cardsHtml = '<div class="rc-trio is-solo">' +
          renderSlotCard(cs.code, "p", "Final Solo Card", "rc-slot-p", tState.hints ? (cs.person + " — " + cs.action) : "—", false) +
        '</div>';
      }
      var hintBox = tState.hints
        ? '<div class="rc-dialogue"><div class="rc-dialogue-kicker">Encode at ' + esc(loc.name) + '</div><div>' + autoScene(g) + '</div></div>'
        : "";
      trainStageEl.innerHTML =
        '<div class="rc-stop-banner"><h3>Encode · Stop ' + (tState.stopIdx + 1) + ' of ' + totalStops + ': ' + esc(loc.name) + '</h3><span class="mc-clock" id="rc-t-clock">' + fmtTime(tState.elapsedSec) + '</span></div>' +
        cardsHtml + hintBox +
        '<div class="rc-walk-nav" style="margin-top:.8rem">' +
          '<button type="button" class="mc-btn" id="rc-t-prev"' + (tState.stopIdx === 0 ? " disabled" : "") + '>← Prev stop</button>' +
          (tState.stopIdx < totalStops - 1
            ? '<button type="button" class="mc-btn mc-primary" id="rc-t-next">Next stop →</button>'
            : '<button type="button" class="mc-btn mc-primary" id="rc-t-recall">Done encoding — Start Recall →</button>') +
        '</div>';

      var pb = document.getElementById("rc-t-prev");
      if (pb) pb.addEventListener("click", function () { tState.stopIdx--; renderTrainer(); });
      var nb = document.getElementById("rc-t-next");
      if (nb) nb.addEventListener("click", function () { tState.stopIdx++; renderTrainer(); });
      var rb = document.getElementById("rc-t-recall");
      if (rb) rb.addEventListener("click", function () {
        stopTimer();
        tState.elapsedSec = Math.floor((Date.now() - tState.startMs) / 1000);
        tState.phase = "recall";
        tState.activeSlot = 0;
        renderTrainer();
      });
    } else if (tState.phase === "recall") {
      var curStop = Math.floor(tState.activeSlot / 3);
      var loc2 = palace[curStop] || { stop: curStop + 1, name: "Stop " + (curStop + 1), cue: "" };
      var usedSet = {};
      tState.answers.forEach(function (a) { if (a) usedSet[a] = true; });
      var filled = tState.answers.filter(Boolean).length;

      var slotsHtml = '<div class="rc-recall-slots">' + tState.answers.map(function (ans, idx) {
        var st = Math.floor(idx / 3) + 1;
        var role = (idx === 51) ? "Solo" : (["P", "A", "O"][idx % 3]);
        var label = ans ? BY_CODE[ans].label : ("#" + (idx + 1) + " S" + st + "·" + role);
        return '<button type="button" class="rc-rslot' + (idx === tState.activeSlot ? " is-active" : "") + (ans ? " is-filled" : "") + '" data-rslot="' + idx + '">' + esc(label) + '</button>';
      }).join("") + '</div>';

      var suitOrder = ["clubs", "diamonds", "spades", "hearts"];
      var pickerHtml = '<div class="rc-picker-grid">' + suitOrder.map(function (sid) {
        var row = CARDS.filter(function (c) { return c.suit === sid; });
        return '<div class="rc-picker-row">' + row.map(function (c) {
          var isUsed = !!usedSet[c.code];
          var isSel = tState.answers[tState.activeSlot] === c.code;
          return '<button type="button" class="rc-pick-btn is-' + c.color + (isUsed && !isSel ? " is-used" : "") + (isSel ? " is-selected" : "") + '" data-pick="' + c.code + '">' + esc(c.label) + '</button>';
        }).join("") + '</div>';
      }).join("") + '</div>';

      trainStageEl.innerHTML =
        '<div class="rc-stop-banner"><h3>Recall (' + filled + '/' + tState.n + ') · Stop ' + loc2.stop + ': ' + esc(loc2.name) + '</h3><span>Encoded in ' + fmtTime(tState.elapsedSec) + '</span></div>' +
        '<p class="mc-small">Click any card below to fill the highlighted slot (or click a slot to change it).</p>' +
        slotsHtml + pickerHtml +
        '<div class="mc-row" style="margin-top:.8rem">' +
          '<button type="button" class="mc-btn mc-primary" id="rc-t-check">✓ Check My Recall</button>' +
          '<button type="button" class="mc-btn" id="rc-t-clear">Clear active slot</button>' +
        '</div>';

      trainStageEl.querySelectorAll("[data-rslot]").forEach(function (b) {
        b.addEventListener("click", function () {
          tState.activeSlot = parseInt(b.dataset.rslot, 10);
          renderTrainer();
        });
      });
      trainStageEl.querySelectorAll("[data-pick]").forEach(function (b) {
        b.addEventListener("click", function () {
          var code = b.dataset.pick;
          // if already placed in another slot, swap/clear old slot
          var oldIdx = tState.answers.indexOf(code);
          if (oldIdx !== -1 && oldIdx !== tState.activeSlot) tState.answers[oldIdx] = null;
          tState.answers[tState.activeSlot] = code;
          // advance to next empty slot
          var next = tState.answers.indexOf(null, tState.activeSlot + 1);
          if (next === -1) next = tState.answers.indexOf(null);
          if (next !== -1) tState.activeSlot = next;
          renderTrainer();
        });
      });
      document.getElementById("rc-t-clear").addEventListener("click", function () {
        tState.answers[tState.activeSlot] = null;
        renderTrainer();
      });
      document.getElementById("rc-t-check").addEventListener("click", function () {
        tState.phase = "result";
        var score = 0;
        for (var i = 0; i < tState.n; i++) { if (tState.answers[i] === tState.deck[i]) score++; }
        var bests = loadState().bests || {};
        var prev = bests[String(tState.n)];
        if (!prev || score > prev.score || (score === prev.score && tState.elapsedSec < prev.sec)) {
          bests[String(tState.n)] = { score: score, sec: tState.elapsedSec };
          saveState({ bests: bests });
          renderBests();
        }
        renderTrainer();
      });
    } else if (tState.phase === "result") {
      var score = 0;
      for (var i = 0; i < tState.n; i++) { if (tState.answers[i] === tState.deck[i]) score++; }
      var rowsHtml = tState.groups.map(function (g, gi) {
        var loc = palace[gi] || { stop: gi + 1, name: "Stop " + (gi + 1) };
        var start = gi * 3;
        var allOk = true;
        var pieces = g.map(function (code, offset) {
          var ans = tState.answers[start + offset];
          var ok = ans === code;
          if (!ok) allOk = false;
          var c = BY_CODE[code];
          return ok
            ? '<span class="rc-chip is-' + c.color + '">✓ ' + esc(c.label) + '</span>'
            : '<span class="rc-chip is-' + c.color + '">✗ ' + esc(ans ? BY_CODE[ans].label : "—") + ' → ' + esc(c.label) + ' (' + esc(c.person) + ')</span>';
        }).join(" ");
        return '<li class="' + (allOk ? "is-ok" : "is-no") + '"><strong>Stop ' + loc.stop + ' (' + esc(loc.name) + '):</strong> ' + pieces + '</li>';
      }).join("");

      trainStageEl.innerHTML =
        '<div class="rc-stop-banner"><h3>Result: ' + score + ' / ' + tState.n + ' cards exact!</h3><span>Encoded in ' + fmtTime(tState.elapsedSec) + '</span></div>' +
        '<ul class="rc-score-list">' + rowsHtml + '</ul>' +
        '<div class="mc-row"><button type="button" class="mc-btn mc-primary" id="rc-t-retry">🔀 Deal a new shuffled deck</button></div>';
      document.getElementById("rc-t-retry").addEventListener("click", beginTraining);
    }
  }

  trainBeginBtn.addEventListener("click", beginTraining);
})();
