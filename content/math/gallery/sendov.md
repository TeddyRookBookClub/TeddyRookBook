---
title: "Sendov's conjecture"
summary: "Put the roots of a polynomial anywhere inside a circle of radius 1. Every root then has a flat spot of the polynomial within distance 1. Guessed in 1958; proved, with a computer-checked proof, in 2026."
emoji: "🎯"
gtags: [geometry, famous-problems]
weight: 370
ladder_links:
  - { url: "/math/complex-analysis/modulus-conjugate/", why: "distance between complex numbers" }
  - { url: "/math/complex-analysis/complex-derivative/", why: "the derivative of a function of a complex number" }
  - { url: "/math/algebra-2/end-behavior/", why: "polynomials and their graphs" }
  - { url: "/math/complex-analysis/rouche/", why: "counting roots inside a circle" }
  - { url: "/math/gallery/julia-sets/", why: "more pictures from polynomials of a complex number" }
credits:
  - { name: "Our own picture", what: "drawn in your browser by code written for this page; the critical points are found numerically from the derivative" }
  - { name: "Sendov Conjecture (Wolfram MathWorld, read December 2026)", url: "https://mathworld.wolfram.com/SendovConjecture.html", what: "the statement, its history, and the earlier partial results" }
  - { name: "Gauss–Lucas theorem (Grokipedia)", url: "https://grokipedia.com/page/Gauss%E2%80%93Lucas_theorem", what: "the theorem about the hull of the roots, and its history" }
  - { name: "Lech Mazur, Sendov's conjecture: Lean formalization (ProofAtlas, public version of 5 August 2026)", url: "https://www.proofatlas.ai/formalizations/sendov-conjecture/", what: "the 2026 proof and its computer-checked form, with the limits its author states" }
  - { name: "Terence Tao and others, a second Lean formalization of the proof", url: "https://github.com/teorth/sendov", what: "the exact statement proved, and a shorter computer-checked version" }
---
## What you're seeing

The big circle is the **unit disk**: every point within distance 1 of the center. The green dots are the **roots** of a polynomial, the places where it equals zero. You choose them: drag any green dot, anywhere in the disk.

The gold diamonds are the polynomial's **critical points**: the places where its derivative is zero. For a polynomial of degree $n$ there are $n - 1$ of them, and they move when the roots move.

One root is ringed in red, with a dashed circle of radius 1 around it. **Sendov's conjecture** says that circle always contains at least one gold diamond. The red line shows the nearest one. The readout also gives the worst case over all the roots. However you drag, it never goes above 1.

## Why it works

**Roots and critical points on a line.** For a polynomial with real roots, drawn as an ordinary graph, the curve crosses the axis at each root, and between two neighboring roots it must turn around. A turning point is a critical point. This is Rolle's theorem: between two roots there is a place where the slope is zero. Press **Roots in a line** to see the diamonds sit between the dots.

**In the plane: the hull.** When the roots are complex numbers, spread over the plane, "between" needs a new meaning. Stretch a rubber band around all the roots. The shape it makes is their **convex hull** (shaded). The **Gauss–Lucas theorem** says every critical point lies inside it. Gauss knew this by 1830, and Édouard Lucas proved it in 1879.

One way to see why: imagine each root pushing on a test particle with a force that points away from the root and fades with distance. A critical point is a place where all the pushes cancel. Outside the rubber band every root pushes you further out, so nothing can cancel there.

**Sendov's question.** Gauss–Lucas says where the critical points are as a group. Sendov asked about each root separately: if all the roots are in the unit disk, is there a critical point within 1 of **every** root? A root on the rim, with all the others far away on the other side, seems to be in danger of being left alone.

**The case that just makes it.** Press **Roots evenly on the rim**. The polynomial is $z^n - 1$, its derivative is $n z^{n-1}$, and every critical point is at the center. Each root is exactly 1 away. So the number 1 in the conjecture cannot be made smaller.

## Where it stands today

Blagovest Sendov proposed the statement in 1958. For more than sixty years it was proved only in pieces: for polynomials of degree up to 8, and, by Terence Tao in 2022, for all polynomials of sufficiently high degree, with nothing known for the degrees in between.

**In August 2026 Lech Mazur posted a proof for every degree**, worked out with computer help, together with a version written in Lean, a language in which a program checks each logical step. Tao published his own account of the argument a week later, and a second, shorter Lean version followed. The argument reduces the question to a small number of inequalities and settles those with exact computer arithmetic.

The Lean files certify the statement as it is written in Lean. Their author notes that they are not a line-by-line copy of the written paper, and the paper itself has not yet appeared in a refereed journal.

## Try this

- Press **Roots evenly on the rim**, then drag one root slowly toward the center. What happens to the distance for the others?
- Put two roots at the same spot. Where does a diamond go? (A doubled root is its own critical point.)
- With degree 3, put one root at the far right of the rim and the other two together at the far left. Is the right-hand root still within 1 of a diamond? How close to 1 can you push it?
- Turn on the hull and drag a root outside the others. Do the diamonds ever leave the shaded shape?
- Set the degree to 2. Where is the single critical point, always?
