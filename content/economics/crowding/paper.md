---
title: "Crowding Out the Good: the paper"
linkTitle: "The paper"
description: "A working paper by Teddy Rook: a classification of how good things are spoiled by their own popularity, with four small models, the proofs of the thresholds between them, and simulations. Free PDF, 30 pages."
type: crowding
# The PDF is static/pdfs/Crowding-Out-the-Good-paper.pdf; its TeX source and the Python scripts behind every number are in
# docs/papers/crowding/ (see its README). When the PDF is rebuilt, update pdf_size (pages and size, as `pdfinfo` reports them).
pdf: "/pdfs/Crowding-Out-the-Good-paper.pdf"
pdf_size: "30 pages, 0.4 MB"
paper_title: "Crowding Out the Good: Toward a Unified Theory of Self-Defeating Popularity"
year: 2026
version: "Working paper, first version 2026-11-29, fourth version 2026-11-30"
revisions:
  - { date: "2026-11-30, fourth version", text: "The computer check now goes beyond algebra. These results are proved in Lean from the equations of motion: that solutions exist for all time, that every path leads to the plateau (with a new, shorter proof that replaces the one in earlier versions), the overshoot rule, the height and time of the peak, the gain rule, that the even mix of the chase is stable or unstable as Proposition 13 says, and the working channel of the composition model as Proposition 9 says, the stability line for two stages of reputation (G = 8 with equal speeds), the step that on a chase both groups keep changing venue, and the cycle and venue time for sharp switching. The stability tests for two and three linked equations are proved from scratch, in both directions, and so are the two rules about old news (the critical delay, and the number of hands), as statements about whether small disturbances grow or die away. For the claim that the chase is a true cycle, Lean has checked the conditions that the two outside theorems ask of our equations, and that the claim follows from the first of them. Appendix B lists what is proved and what is not. There are now 291 machine-checked theorems." }
  - { date: "2026-11-30, third version", text: "A second search of the research literature, claim by claim, found close earlier work, above all a 1993 model by Kiminori Matsuyama with the same three outcomes as our chase. Section 6 now marks each claim as known, anticipated, or with no earlier version found. The proof that the chase is a true cycle was rebuilt on a 2024 theorem whose conditions we checked in full, with a new short argument for the step that both groups keep changing venue, and it now also shows that some cycle attracts everything near it. The algebra behind the main results has been checked by computer in Lean (Appendix B)." }
  - { date: "2026-11-30", text: "Added: every path leads to the plateau; an exact formula for the peak of the boom; the gain rule for any kind of old news; what slow unwanted users do to the tipping level; the rule for revival at zero pressure; and a full treatment of the chase, with a theorem that it is a true cycle, a third outcome (the even mix) when followers are very fast, and formulas for how long a venue lasts. Corrected: the first version said strong aversion always produces a chase. It does not when followers copy almost at once." }
abstract:
  - "Good things attract crowds, and crowds spoil them. Lounges fill, fast lanes slow, unknown callers become suspect, and each new social platform is abandoned by the people who made it attractive. Each of these has a formal model in its own field: congestion games, cobweb cycles, the market for lemons, fashion cycles."
  - "This paper proposes a classification that says which fate a good thing meets. Two questions decide it. Does the crowd do its damage through its **size** or through its **make-up**? And is there a modifier: stale information in the first case, a substitute venue in the second? The four answers give four fates: a plateau barely better than the alternative, a permanent cycle, an irreversible collapse, and an endless chase."
  - "We set out a small model for each, prove the thresholds that separate them, and check every number by simulation. Several results may be new and are listed with the checks they still need. If the feedback gain is below one, the crowd settles under every information structure, however old or second-hand the news; above one, some delay always produces a cycle. The peak of a boom has a closed form. In the chase, the speed of the followers decides between three outcomes: slow followers are outrun and the chase never ends, and followers who copy almost at once erase the difference between venues. We prove that the chase is a true cycle and give the time spent in each venue in closed form for sharp switching."
  - "The model is a first sketch. It is deterministic, it is not fitted to data, and it has not been peer reviewed."
contents:
  - { num: 1, title: "Introduction", text: "The four fates and the two questions that sort them." }
  - { num: 2, title: "A catalogue of examples", text: "Forty cases in five groups, from fast lanes to warning colors." }
  - { num: 3, title: "Related work", text: "What transport science, ecology, operations research, physics and finance have already shown, and the gap." }
  - { num: 4, title: "The model", text: "Sixteen numbered results, with proofs: the plateau and the size of the boom, the gain rule for old news, the stages rule, the tipping point and what slow spammers do to it, and the three outcomes of the chase." }
  - { num: 5, title: "Simulations", text: "Six figures: one for each fate, a map of the chase model's three regimes, and how long a venue lasts." }
  - { num: 6, title: "What may be new, and how to test it", text: "Eight claims, each marked as known, anticipated or with no earlier version found; seven predictions; and the limits." }
  - { num: "A", title: "Reproducing the numbers", text: "The scripts and what they check." }
  - { num: "B", title: "What a computer has checked", text: "291 theorems proved in Lean: existence of solutions and nine other results from the equations of motion, a linearization theorem for three equations, the stability tests, the conditions of the outside theorems, the algebra of the rest, and what is still not covered." }
credits:
  - { name: "The paper’s own bibliography", what: "all 66 works it cites are listed at the end of the PDF, and on the main page under “What others have shown”" }
---
