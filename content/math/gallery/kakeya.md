---
title: "The Kakeya needle"
summary: "Turn a needle all the way around inside as small a region as you can. The surprising answer, that the area can be as small as you like, leads to a question about dimension that was settled in three dimensions in 2025 and earned a Fields Medal in 2026."
emoji: "🪡"
gtags: [geometry, famous-problems, unsolved]
weight: 400
ladder_links:
  - { url: "/math/geometry/sector-area/", why: "the area of a circle and its slices" }
  - { url: "/math/precalculus/polar-coordinates/", why: "curves traced by turning, like the deltoid" }
  - { url: "/math/gallery/koch-sierpinski/", why: "shapes whose dimension is not a whole number" }
  - { url: "/math/gallery/space-filling-curves/", why: "another place where area and dimension surprise" }
  - { url: "/math/gallery/buffons-needle/", why: "a different needle problem" }
credits:
  - { name: "Our own picture", what: "drawn in your browser by code written for this page. The area of the slid triangles is measured by counting pixels, so it is approximate. We checked by computer that the needle in the deltoid has length 1, touches the curve at both ends and never leaves it" }
  - { name: "Kakeya set (Grokipedia)", url: "https://grokipedia.com/page/Kakeya_set", what: "the needle problem, the deltoid, Pál's and Besicovitch's results, the conjecture and the two-dimensional case" }
  - { name: "Quanta Magazine, ‘Once in a Century’ Proof Settles Math’s Kakeya Conjecture (14 March 2025)", url: "https://www.quantamagazine.org/once-in-a-century-proof-settles-maths-kakeya-conjecture-20250314/", what: "the proof in three dimensions by Hong Wang and Joshua Zahl" }
  - { name: "Hong Wang and Joshua Zahl, the paper (arXiv 2502.17655, 2025)", url: "https://arxiv.org/abs/2502.17655", what: "the paper" }
  - { name: "Local smoothing for the Euclidean wave equation (preprint of October 2026 in the openai/math collection)", url: "https://github.com/openai/math/blob/main/history.md", what: "the unconfirmed claim that would settle every dimension" }
  - { name: "Simons Foundation, 2026 Fields Medals Awarded to Four of World’s Top Mathematicians (23 July 2026)", url: "https://www.simonsfoundation.org/2026/07/23/2026-fields-medals-awarded-to-four-of-worlds-top-mathematicians/", what: "Hong Wang's Fields Medal and what it was awarded for" }
---
## What you're seeing

A red needle of length 1, turning. The puzzle, set by Sōichi Kakeya in 1917: what is the smallest area in which the needle can be turned all the way around, so that it ends up pointing the opposite way?

- **A disk.** Spin the needle about its middle. It sweeps out a disk 1 wide, with area $\pi/4 \approx 0.785$.
- **The deltoid.** A curved triangle with three sharp points. The needle slides and turns at once, always just fitting. Its area is $\pi/8 \approx 0.393$, exactly half the disk.
- **Cut a triangle and slide the pieces.** This is the first step of a much stranger answer. Move the sliders and watch the measured area.

## Why it works

**The deltoid.** Roll a small circle around the inside of a circle three times as big, and follow one point on its rim: that point draws the deltoid. It has a remarkable property. Draw the tangent line at any point of the curve, and the piece of it inside the deltoid always has the same length. So a needle of that length can slide around, tangent to the curve all the way, while its two ends ride along the curve. In half a trip it has turned end for end. Turn on **Show where the needle has been** to see every position at once.

Kakeya suggested the deltoid in 1917. If the region has to be convex, with no dents, the best is an equilateral triangle of height 1, with area $\sqrt{3}/3 \approx 0.577$ (Pál, 1921). The deltoid beats it by having dents.

**Cutting and sliding.** Start with a triangle of height 1. A needle standing in it with one end at the top corner can swing through all the directions between the two sides. Cut the triangle into thin triangles, all sharing that top corner. Each thin triangle holds the needle's directions for one narrow range of angles. Now slide the thin triangles sideways so that they overlap. Nothing has been thrown away: every direction the needle had is still available, in one of the pieces. But the overlapping pieces cover less area. With 8 pieces, a good slide brings the area from 0.5 down to about 0.21.

**Besicovitch's answer.** One slide is only the beginning. Besicovitch showed, in work completed in 1928, that by cutting finer and sliding again and again the area can be made **as small as you like**: smaller than 0.1, smaller than 0.001, smaller than any number you name. A needle can be turned around in less area than a full stop.

## Where it stands today

So area was the wrong way to measure these sets. A set that contains a needle in every direction is now called a **Kakeya set**, and it can have area zero. The right question turned out to be about **dimension**, the same idea that gives the Koch snowflake a dimension between 1 and 2.

**The Kakeya conjecture:** a Kakeya set may have no area (or, in space, no volume), but it must be as full-dimensional as the space it lives in. In the plane its dimension must be 2; in three-dimensional space, 3; and so on.

- In the plane this was proved by Davies in 1971.
- In three dimensions it resisted for decades. **In February 2025 Hong Wang and Joshua Zahl posted a proof.** It builds on earlier partial results, including a 1995 bound of 2.5 by Wolff.
- In July 2026 Hong Wang received a **Fields Medal**, with the three-dimensional Kakeya problem named among the work it was awarded for.
- In four dimensions and above the conjecture is still open. A computer-checkable proof of a stronger statement that would settle every dimension was posted in October 2026; no one outside the group that posted it has confirmed it.

Kakeya sets also turn up in the mathematics of waves, which is one reason the question matters beyond needles: the same Fields Medal citation names a result on how waves spread.

## Try this

- Watch the deltoid. Where is the needle's midpoint? What path does it follow?
- In the cut-and-slide picture, set 2 pieces and slide slowly from 0% to 100%. Where is the area smallest? Why does it grow again?
- Try 4, 8, 16 and 32 pieces, each at its best slide. Does the area keep falling? By how much each time?
- The disk has area $\pi/4$ and the deltoid $\pi/8$. Estimate the area of the best cut-and-slide figure you can make, as a fraction of the disk.
- In the cut-and-slide picture the needle only swings through the angles of one triangle, about 53°. How many such triangles would a full half-turn need?
