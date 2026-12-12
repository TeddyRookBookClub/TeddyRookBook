---
title: "The map that can't be undone"
summary: "A polynomial map of space that stretches every tiny region by exactly the same amount, and still sends three different points to one place. In July 2026 it settled the Jacobian conjecture of 1939, in three dimensions, with the answer no."
emoji: "🔀"
gtags: [numbers, famous-problems]
weight: 390
ladder_links:
  - { url: "/math/calculus-3/partial-derivatives/", why: "the rates of change that fill the Jacobian matrix" }
  - { url: "/math/linear-algebra/determinant-geometry/", why: "a determinant as the factor by which volumes are scaled" }
  - { url: "/math/discrete-math/injective-surjective/", why: "one-to-one maps, and maps that are not" }
  - { url: "/math/discrete-math/bijections-inverses/", why: "when a map can be undone" }
  - { url: "/math/discrete-math/counterexamples/", why: "how one example settles a 'for all' claim" }
credits:
  - { name: "Our own picture and calculator", what: "written for this page; the calculator uses exact fractions, so the outputs and the determinant are exact, not rounded. We also checked the map with a computer algebra system: the determinant is −2 and the three points have the same image" }
  - { name: "Terence Tao, A digestion of the Jacobian conjecture counterexample (21 July 2026)", url: "https://terrytao.wordpress.com/2026/07/21/a-digestion-of-the-jacobian-conjecture-counterexample/", what: "the map itself, the three points, and the explanation of where it comes from" }
  - { name: "Jacobian conjecture (Grokipedia)", url: "https://grokipedia.com/page/Jacobian_conjecture", what: "the history: Keller in 1939, the announcement of 19 July 2026, and what is still open" }
  - { name: "Cairn Commons, Jacobian conjecture (status of 5 December 2026)", url: "https://cairn-commons.com/problems/jacobian-conjecture", what: "how the counterexample has been checked" }
---
## What you're seeing

A calculator for one particular map. It takes a point $(z_1, z_2, z_3)$ and returns another point:

$$F(z_1, z_2, z_3) = \begin{pmatrix} (1 + z_1 z_2)^3 z_3 + z_2^2 (1 + z_1 z_2)(4 + 3 z_1 z_2) \\ z_2 + 3 z_1 (1 + z_1 z_2)^2 z_3 + 3 z_1 z_2^2 (4 + 3 z_1 z_2) \\ 2 z_1 - 3 z_1^2 z_2 - z_1^3 z_3 \end{pmatrix}.$$

Each output is a polynomial in the three inputs: nothing but adding and multiplying. Type any numbers you like (fractions such as -3/2 are fine). The page works out the output exactly.

It also works out a second number, the **Jacobian determinant**, at your point. Try a few points, or press **A random point**. The determinant is always $-2$.

Now press **Point A**, **Point B** and **Point C**. Three different inputs. One output: $(-\tfrac14, 0, 0)$.

The graph shows the same thing as a journey. Walk in straight lines from A to B to C and back to A, and plot how far each of the three outputs is from $(-\tfrac14, 0, 0)$. All three curves come back to zero together at each of the three points.

## Why it works

**What the determinant measures.** Zoom in on any smooth map near a point and it looks like a simple stretch-and-turn, described by a small table of rates of change called the Jacobian matrix. The determinant of that table is the factor by which tiny volumes are scaled there. If it is zero, the map squashes space flat at that point. If it is never zero, the map never squashes anything: near every point it is one-to-one and can be undone.

**From "near every point" to "everywhere".** That local promise does not add up to a global one for maps in general. The map $(x, y) \mapsto (e^x \cos y, e^x \sin y)$ never squashes anything, yet it sends $(0, 0)$ and $(0, 2\pi)$ to the same place, because it wraps the plane around like a spiral staircase. But that map is not a polynomial. Polynomials are stiff; they can't wind forever.

**The conjecture.** In 1939 O. H. Keller asked whether stiffness is enough. If a polynomial map has a Jacobian determinant that is the same nonzero constant everywhere, must it be one-to-one, with an inverse that is also a polynomial map? For one variable the answer is yes, and easily: the derivative is a constant, so the map is a straight line $az + b$.

**The counterexample.** The map above is a polynomial map of degree 7 with determinant $-2$ everywhere, and it is not one-to-one. So in three variables the answer is no. Terence Tao's account explains where it comes from: it is a disguised form of multiplying a first-degree expression by a second-degree one to get a third-degree one. Several different pairs of factors can give the same product, and that is how different inputs reach the same output. Padding the map with extra variables that it leaves alone gives counterexamples in every dimension above three.

## Where it stands today

The counterexample was announced on 19 July 2026 by Levent Alpöge; it was found with computer help. Unlike a long proof, it is easy to check: the determinant is a calculation, and the three points can be substituted by hand. Within two weeks other mathematicians had published further examples and explanations.

**In two variables the conjecture is still open.** It is known there for all maps of degree up to about 100, and no counterexample has been found.

## Try this

- Press Point B, then change $z_3$ from 13/2 to 7. Does the output move? Does the determinant?
- Type $z_1 = 0$. The map becomes very simple. Work out by hand what it does to $(0, z_2, z_3)$, and check with the calculator.
- Find the output for $(1, 0, 0)$ and for $(2, 0, 0)$ by hand from the formula, then check.
- The one-variable map $z \mapsto z^2$ sends $2$ and $-2$ to the same place. Why is it not a counterexample to the one-variable conjecture? (What is its derivative at 0?)
- The spiral-staircase map $(e^x \cos y, e^x \sin y)$ has Jacobian determinant $e^{2x}$. Is that a constant?
