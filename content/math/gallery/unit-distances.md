---
title: "Unit distances"
summary: "How many pairs among n points can be exactly one unit apart? A grid with a cleverly chosen unit does far better than you'd guess, and in 2026 an 80-year-old conjecture about the best possible answer turned out to be false."
emoji: "📏"
gtags: [geometry, numbers, famous-problems]
weight: 350
ladder_links:
  - { url: "/math/geometry/distance-midpoint/", why: "the distance formula" }
  - { url: "/math/number-theory/sums-of-two-squares/", why: "which numbers are a² + b², and in how many ways" }
  - { url: "/math/discrete-math/counterexamples/", why: "how one example can sink a conjecture" }
  - { url: "/math/discrete-math/big-o/", why: "comparing rates of growth like n and n^1.014" }
credits:
  - { name: "Our own picture", what: "drawn and counted in your browser by code written for this page; the counts use whole-number arithmetic and are exact" }
  - { name: "N. Alon, T. F. Bloom, W. T. Gowers, D. Litt, W. Sawin, A. Shankar, J. Tsimerman, V. Wang and M. M. Wood, Remarks on the disproof of the unit distance conjecture (arXiv 2605.20695, May 2026)", url: "https://arxiv.org/abs/2605.20695", what: "the earlier bounds, Erdős's conjecture, and a human-checked account of the 2026 counterexample" }
  - { name: "Will Sawin, An explicit lower bound for the unit distance problem (arXiv 2605.20579, May 2026)", url: "https://arxiv.org/abs/2605.20579", what: "the exponent 1.014, and the description of the construction" }
  - { name: "Quanta Magazine, Why the Legendary Erdős Problems Are Falling (3 August 2026)", url: "https://www.quantamagazine.org/why-the-legendary-erdos-problems-are-falling-to-ai-20260803/", what: "the date of the conjecture (1946) and of the announcement (20 May 2026)" }
---
## What you're seeing

Some points, with a green line joining every pair that is **exactly one unit apart**. The question is simple: with $n$ points to place anywhere in the plane, how many such pairs can you get?

- **In a row**, one unit apart, each point has two neighbors: $n - 1$ pairs.
- **In a square grid**, each point has four: about $2n$ pairs.
- **In a grid of triangles**, each has six: about $3n$ pairs.

Now try the trick that Paul Erdős found. Keep the square grid, but change what counts as "one unit". Set **One unit =** to $\sqrt{5}$ grid steps. A step of 1 across and 2 up has that length, and so does 2 across and 1 up, and all their mirror images: eight directions instead of four. With $\sqrt{25}$ there are twelve, with $\sqrt{65}$ sixteen, with $\sqrt{325}$ twenty-four. Tap a point to see its circle and every grid point that lands on it.

The readout gives the number of pairs $u$, the pairs per point, and the power of $n$ that $u$ equals.

## Why it works

**Circles through grid points.** A grid point at $(a, b)$ steps away is at distance $\sqrt{a^2 + b^2}$. So the number of grid points on a circle of radius $\sqrt{D}$ is the number of ways to write $D = a^2 + b^2$ with whole numbers $a$ and $b$, counting signs and order. Some numbers can be written this way in many ways. $65 = 1^2 + 8^2 = 4^2 + 7^2$, which with signs and swaps gives 16 points. Numbers built from several different primes of the form $4k + 1$ (such as $5$, $13$, $17$) are the rich ones: $1105 = 5 \cdot 13 \cdot 17$ gives 32.

**Why the grid has to be big.** A long unit only pays off when the grid is much wider than the unit, so that most points have their whole circle inside the grid. Slide **Size** up with $\sqrt{325}$ chosen and watch the pairs per point climb toward 12 (each of the 24 directions, counted once per pair).

**How far this goes.** Choosing better and better units as the grid grows, Erdős showed that $n$ points can have about $n^{1 + c/\log\log n}$ unit distances for some fixed $c > 0$. The extra power, $c/\log\log n$, shrinks toward zero as $n$ grows, but very slowly. So the count grows faster than any fixed multiple of $n$, yet slower than $n^{1.001}$ or any other fixed power above 1.

**The ceiling.** Two circles of the same radius meet in at most two points. That simple fact already caps the count at a multiple of $n^{3/2}$. The best proved cap is a multiple of $n^{4/3}$ (Spencer, Szemerédi and Trotter).

## Where it stands today

Erdős asked the question in 1946 and conjectured that grids are essentially best: that the true answer grows like $n^{1 + o(1)}$, which means no fixed power above 1 is ever reached.

**In May 2026 that conjecture was shown to be false.** There are arrangements of $n$ points, for $n$ as large as you like, with at least $n^{1 + \varepsilon}$ unit distances for a fixed $\varepsilon > 0$. The construction was found with computer help, and nine mathematicians then wrote out and checked a version by hand. Will Sawin then gave a definite number: more than $n^{1.014}$.

The new arrangements are a descendant of Erdős's grid. His grid is the whole numbers of the form $a + bi$. The new ones start from the "whole numbers" of much larger number systems, which form a grid in a space of many dimensions, and then cast a shadow of part of that grid onto the plane. The shadow is not a grid, and it has more unit distances than any grid can.

So the truth lies somewhere between $n^{1.014}$ and $n^{4/3} = n^{1.333\ldots}$. Where, no one knows.

## Try this

- Choose the square grid with one unit = 1 grid step and size 10. How many pairs? Can you find the formula for a $k \times k$ grid?
- Switch to $\sqrt{5}$ at size 10, then size 30. Why do the pairs per point go up as the grid grows?
- Which is better at size 6: the grid of triangles, or the square grid with $\sqrt{5}$? At size 30?
- With $\sqrt{1105}$ the unit is about 33 steps long. What happens at size 20? At size 40? Why?
- Find a number below 100, other than 65, that is a sum of two squares in two different ways.
