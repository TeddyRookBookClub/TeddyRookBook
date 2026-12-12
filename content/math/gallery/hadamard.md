---
title: "Hadamard matrices"
summary: "Fill a square grid with two colors so that any two rows agree in exactly half their places. It seems to be possible whenever the size is a multiple of 4. Size 668 held out for twenty years, until 2026."
emoji: "🏁"
gtags: [numbers, famous-problems, unsolved]
weight: 380
ladder_links:
  - { url: "/math/linear-algebra/orthogonality/", why: "rows at right angles: a dot product of zero" }
  - { url: "/math/linear-algebra/orthogonal-matrices/", why: "matrices whose rows are all at right angles" }
  - { url: "/math/linear-algebra/determinant-geometry/", why: "the determinant as a volume, which these matrices make as big as possible" }
  - { url: "/math/number-theory/quadratic-residues/", why: "squares modulo a prime, the heart of Paley's recipe" }
  - { url: "/math/number-theory/euler-criterion/", why: "why −1 is not a square modulo a prime that is 3 more than a multiple of 4" }
credits:
  - { name: "Our own picture", what: "the matrices are built in your browser by code written for this page, and every one is checked there, row against row" }
  - { name: "Hadamard matrix (Grokipedia)", url: "https://grokipedia.com/page/Hadamard_matrix", what: "the definition, Sylvester's and Paley's constructions, and the uses" }
  - { name: "R. Egan, I. Kotsireas, S. London and P. Ó Catháin, Recent progress in the construction of Hadamard matrices (arXiv 2610.27175, October 2026)", url: "https://arxiv.org/abs/2610.27175", what: "why the size must be 1, 2 or a multiple of 4; the twelve sizes settled in August 2026 and their independent verification; the sizes still open" }
---
## What you're seeing

A square grid in two colors. Read green as $+1$ and pale as $-1$. The grid is a **Hadamard matrix**: pick any two rows, and they agree in exactly half their places and disagree in the other half. Tap two rows to compare them.

Choose a **Size**. The page builds the grid on the spot, by one of two old recipes, and then checks every pair of rows.

## Why it works

**Rows at right angles.** Multiply two rows place by place and add up. Where they agree you get $+1$, where they differ $-1$. "Agree in exactly half" means the total is zero, and a total of zero is what it means for two lists of numbers to be at right angles. So a Hadamard matrix is $n$ arrows in $n$-dimensional space, all the same length, each at right angles to all the others, using only the numbers $+1$ and $-1$.

**Why the size must be 1, 2 or a multiple of 4.** Flip columns so that the first row is all $+1$. The second row must then be half $+1$ and half $-1$, so $n$ is even. The third row must split evenly against the first row and against the second, and that forces each half to split in half again. So $n$ is a multiple of 4.

**Sylvester's doubling (1867).** From a Hadamard matrix $H$, build a bigger one by putting four copies in a square and flipping the last:

$$\begin{bmatrix} H & H \\ H & -H \end{bmatrix}.$$

Starting from the $1 \times 1$ grid this gives sizes $2, 4, 8, 16, \ldots$

**Paley's recipe (1933).** Take a prime $p$ that leaves remainder 3 when divided by 4, such as 3, 7, 11 or 19. Number the rows and columns $0$ to $p - 1$, and color square $(i, j)$ by whether $i - j$ is a perfect square in arithmetic modulo $p$. Add one extra row and column, and you have a Hadamard matrix of size $p + 1$. The even split between rows comes from a fact of number theory: exactly half of the nonzero remainders modulo $p$ are squares.

**Putting them together.** Doubling a Paley matrix gives more sizes. The note under the picture lists the multiples of 4 up to 256 that these two recipes miss. Mathematicians have other recipes, and between them every one of those gaps has been filled.

## Where it stands today

**The Hadamard conjecture** says a Hadamard matrix exists for every size that is a multiple of 4. No one has proved it. It is checked one size at a time, by actually building a matrix.

Each new size is hard, because there is no general recipe, and the number of grids to search is beyond any computer: a size-668 grid can be colored in more than $10^{130{,}000}$ ways. For a time the smallest unknown size was 428, until Kharaghani and Tayfeh-Rezaie built one. After that, **668 was the smallest unknown size for about twenty years.**

On 12 August 2026 Alpöge, Voinov and Reynolds-Haertle announced matrices, found with computer help, for all twelve sizes below 2000 that were still missing: 668, 716, 892, 1132, 1244, 1388, 1436, 1676, 1772, 1916, 1948 and 1964. Four specialists checked them independently and published the verification. A Hadamard matrix is easy to check once you have it, in just the way this page checks its own.

So every multiple of 4 below 2000 now has its matrix. According to the same paper, the smallest size still open is 2396, and 85 sizes up to 10,000 are open. The conjecture itself, for all sizes at once, is as unproved as ever.

**What they are for.** Rows that differ in half their places are easy to tell apart even when some places are damaged. The Mariner 9 spacecraft used a code built from a Hadamard matrix to send its pictures of Mars home in 1971.

## Try this

- Choose size 4 and check by hand that every pair of rows agrees in exactly 2 places.
- Size 8 can be made two ways: by doubling three times, or by Paley's recipe with the prime 7. This page uses one of them. Could the two grids look different and both be right?
- Choose size 12 and find the diagonal stripes that Paley's recipe leaves.
- Why does the recipe need a prime? Try to imagine it with 9 or 15 in place of $p$.
- Look at the list of sizes these two recipes miss. Why can't a size like 90 or 94 exist at all, by any recipe?
