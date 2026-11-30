---
title: "Crowding Out the Good: the paper"
linkTitle: "The paper"
description: "A working paper by Teddy Rook: a classification of how good things are spoiled by their own popularity, with four small models, the proofs of the thresholds between them, and simulations. Free PDF, 16 pages."
type: crowding
# The PDF is static/pdfs/Crowding-Out-the-Good-paper.pdf; its TeX source and the Python scripts behind every number are in
# docs/papers/crowding/ (see its README). When the PDF is rebuilt, update pdf_size (pages and size, as `pdfinfo` reports them).
pdf: "/pdfs/Crowding-Out-the-Good-paper.pdf"
pdf_size: "16 pages, 0.2 MB"
paper_title: "Crowding Out the Good: Toward a Unified Theory of Self-Defeating Popularity"
year: 2026
version: "Working paper, first version 2026-11-29"
abstract:
  - "Good things attract crowds, and crowds spoil them. Lounges fill, fast lanes slow, unknown callers become suspect, and each new social platform is abandoned by the people who made it attractive. Each of these has a formal model in its own field: congestion games, cobweb cycles, the market for lemons, fashion cycles."
  - "This paper proposes a classification that says which fate a good thing meets. Two questions decide it. Does the crowd do its damage through its **size** or through its **make-up**? And is there a modifier: stale information in the first case, a substitute venue in the second? The four answers give four fates: a plateau barely better than the alternative, a permanent cycle, an irreversible collapse, and an endless chase."
  - "We set out a small model for each, prove the thresholds that separate them, and check every number by simulation. Five results may be new and are listed with the checks they still need. Among them: old news alone never causes cycles, because the feedback gain must first exceed one; and news that passes through more hands destabilizes at a lower gain."
  - "The model is a first sketch. It is deterministic, it is not fitted to data, and it has not been peer reviewed."
contents:
  - { num: 1, title: "Introduction", text: "The four fates and the two questions that sort them." }
  - { num: 2, title: "A catalogue of examples", text: "Forty cases in five groups, from fast lanes to warning colors." }
  - { num: 3, title: "Related work", text: "What transport science, ecology, operations research, physics and finance have already shown, and the gap." }
  - { num: 4, title: "The model", text: "Six propositions and two observations: the plateau, ringing, the overshoot rule, the critical delay, the stages rule, the tipping point, the dead channel and the chase." }
  - { num: 5, title: "Simulations", text: "One figure for each fate." }
  - { num: 6, title: "What may be new, and how to test it", text: "Five claims, five predictions, and the limits." }
  - { num: "A", title: "Reproducing the numbers", text: "The scripts and what they check." }
credits:
  - { name: "The paper’s own bibliography", what: "all 40 works it cites are listed at the end of the PDF, and on the main page under “What others have shown”" }
---
