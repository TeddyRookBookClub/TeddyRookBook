---
title: "Crossing numbers"
summary: "Join every pair of n points. How few crossings can you get away with? A formula guessed in the 1950s was checked only up to 14 points, until a proof for every n was announced in 2026."
emoji: "🕸️"
gtags: [geometry, famous-problems]
weight: 360
ladder_links:
  - { url: "/math/discrete-math/special-graphs/", why: "the complete graph, every point joined to every other" }
  - { url: "/math/discrete-math/planar-graphs/", why: "graphs that can be drawn with no crossings at all" }
  - { url: "/math/discrete-math/binomial-identities/", why: "counting sets of four points" }
  - { url: "/math/gallery/konigsberg-bridges/", why: "where graph theory began" }
  - { url: "/math/gallery/four-color/", why: "another famous question about drawings in the plane" }
credits:
  - { name: "Our own picture", what: "drawn in your browser by code written for this page. The crossings are counted exactly from the order of the endpoints. We chose the rule for which lines go outside ourselves and checked by computer that it gives exactly Hill's number for every n from 5 to 40; it turned out to match, up to a turn of the circle, the 1964 construction of Blažek and Koman" }
  - { name: "J. Blažek and M. Koman, “A minimal problem concerning complete plane graphs” (1964), as described in B. Ábrego and others, arXiv 1309.3665", url: "https://arxiv.org/abs/1309.3665", what: "the earlier construction our outside rule matches: diagonals of positive slope inside, every other line outside" }
  - { name: "Harary–Hill Conjecture (Wolfram MathWorld, read December 2026)", url: "https://mathworld.wolfram.com/Harary-HillConjecture.html", what: "the formula, the values, and who checked which cases" }
  - { name: "The On-Line Encyclopedia of Integer Sequences, A000241", url: "https://oeis.org/A000241", what: "the crossing numbers of complete graphs and the history of the conjecture" }
  - { name: "Martin Balko, Proof of the Harary–Hill conjecture: an exposition (arXiv 2610.34444, October 2026)", url: "https://arxiv.org/abs/2610.34444", what: "the history, the kinds of drawing for which the formula was already proved, and an account of the 2026 proof" }
  - { name: "Gelasio Salazar, The proof of the Harary–Hill conjecture: a detailed exposition and an extension to rotation systems (arXiv 2611.03515, November 2026)", url: "https://arxiv.org/abs/2611.03515", what: "a second, independent write-up of the proof" }
  - { name: "Crossing number (graph theory) (Grokipedia)", url: "https://grokipedia.com/page/Crossing_number_(graph_theory)", what: "definitions and the known values" }
---
## What you're seeing

Some points on a circle, and a line joining **every** pair. Mathematicians call this the complete graph $K_n$. Red dots mark the places where two lines cross.

Start with **all inside**: every line straight, inside the circle. With 4 points there is one crossing, where the two diagonals meet. With 5 there are five. The count grows fast.

Now switch to **inside and outside**. The lines don't have to be straight; they are only forbidden to pass through a point. About half of them now loop around the outside (blue), and the crossings drop. With 5 points there is only one. With 8 there are 18 instead of 70.

The readout compares the drawing with **Hill's number** $Z(n)$. Tap a point to pick out its lines.

## Why it works

**All inside: one crossing for every four points.** Pick any four of the points. They make a four-sided shape, and its two diagonals cross once. Every crossing comes from exactly one set of four points, so the number of crossings is the number of ways to choose four points:

$$\binom{n}{4} = \frac{n(n-1)(n-2)(n-3)}{24}.$$

**Two sides.** Two lines on the same side of the circle cross exactly when their ends alternate around the circle. A line inside and a line outside never meet. So the game is to split the lines into two teams so that few alternating pairs end up on the same team. Number the points $0, 1, \ldots, n - 1$ around the circle. Our drawing sends the line from $i$ to $j$ inside when the remainder of $i + j$ on division by $n$ is less than $n/2$, and outside otherwise. Lines whose $i + j$ is the same are parallel chords, so a whole team of parallel lines can travel together.

**Hill's number.** In the late 1950s Anthony Hill found drawings with

$$Z(n) = \frac{1}{4}\left\lfloor\frac{n}{2}\right\rfloor\left\lfloor\frac{n-1}{2}\right\rfloor\left\lfloor\frac{n-2}{2}\right\rfloor\left\lfloor\frac{n-3}{2}\right\rfloor$$

crossings, where $\lfloor x \rfloor$ means round down. That gives $1, 3, 9, 18, 36, 60, 100, 150$ for $n = 5$ to $12$. For large $n$ it is close to $n^4/64$, about three eighths of the all-inside count.

**Why you can't reach zero.** Five points already force a crossing: the fewest possible for $K_5$ is 1.

## Where it stands today

Hill's drawings show that $Z(n)$ crossings are always enough. The conjecture, published by Guy in 1960 and by Frank Harary and Hill in 1963, is that you can never do better: the fewest possible crossings is exactly $Z(n)$, for every $n$, in every drawing, however the lines wind.

Proving that something can't be done is the hard direction. Guy proved it for $n \le 10$ in 1972. Computers pushed it to $n \le 12$ in 2007 and to $n \le 14$ in 2021. For special kinds of drawing, including the two-sided kind on this page, it was proved for every $n$. For drawings in general the best result was that you can't get below about 99% of $Z(n)$.

**In October 2026 a proof for every $n$ was announced**, found with computer help and accompanied by a computer-checkable version. It is short, and it uses algebra: from a drawing with too few crossings it builds a polynomial, and then shows that no such polynomial can exist. Two specialists have since written the argument out in full in their own words. It has not yet appeared in a refereed journal, and an independent audit of the computer-checked file has not been reported.

## Try this

- Set 6 points. Count the crossings in the all-inside drawing by eye, then check with $\binom{6}{4}$.
- Switch to two sides. Which pairs of blue lines cross? Check that their ends alternate around the circle.
- Work out $Z(7)$ from the formula, then set 7 points and compare.
- At 16 points, what fraction of the all-inside crossings does the two-sided drawing keep? Compare with three eighths.
- With 4 points, can you imagine a drawing with no crossings at all? (Send one diagonal around the outside.)
