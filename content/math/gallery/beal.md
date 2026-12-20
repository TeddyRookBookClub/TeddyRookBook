---
title: "Beal's conjecture"
summary: "Add two powers and get a third, with every exponent 3 or more. Each time, the three numbers share a prime factor. A banker guessed in 1993 that this never fails. A computer-checked proof was posted in December 2026."
emoji: "🧮"
gtags: [numbers, famous-problems]
weight: 410
ladder_links:
  - { url: "/math/grade-6/whole-number-exponents/", why: "what a power is" }
  - { url: "/math/grade-6/gcf-lcm/", why: "factors that two numbers share" }
  - { url: "/math/number-theory/unique-factorization/", why: "every number is a product of primes in one way" }
  - { url: "/math/number-theory/pythagorean-triples/", why: "the same question with squares, where solutions are plentiful" }
  - { url: "/math/number-theory/pell-equation/", why: "another equation in whole numbers" }
  - { url: "/math/gallery/still-unsolved/", why: "more questions about whole numbers" }
credits:
  - { name: "Our own picture", what: "drawn in your browser by code written for this page; every dot is found by trying each pair of powers" }
  - { name: "Beal conjecture (Grokipedia)", url: "https://grokipedia.com/page/Beal_conjecture", what: "the statement, its history, the prize and the earlier computer searches" }
  - { name: "Fermat's Last Theorem (Grokipedia)", url: "https://grokipedia.com/page/Fermat%27s_Last_Theorem", what: "Fermat's note of 1637 and the proof by Andrew Wiles, published in 1995" }
  - { name: "“Beal's conjecture and primes of order three” (preprint of 14 December 2026, openai/math collection)", url: "https://github.com/openai/math", what: "the claimed proof and its computer-checkable files" }
  - { name: "Andrew Sutherland, “Beal's conjecture and Fermat's Last Theorem: verification status” (MIT, updated 15 December 2026)", url: "https://math.mit.edu/~drew/beal/", what: "the independent checks of the Lean files, and what those checks do and do not show" }
---
## What you're seeing

A **power** is a number multiplied by itself several times: $2^5 = 32$, $6^3 = 216$. The page lists every power up to a limit, using exponents of 3 or more, and puts them in order along both edges of the square.

Then it tries every pair. Wherever two powers **add up to another power**, it draws a dot. Tap a dot to read its equation.

Every dot has a color. **Gold** means the three numbers share a prime factor. **Blue** means they share none.

With Beal's rule, exponents 3 and up, every dot is gold. **Beal's conjecture** says a blue dot can never appear, however far the search goes. Now switch **Exponents allowed** to "2 and up", so that squares count. Blue dots appear at once.

## Why it works

**Gold dots are easy to make.** Start with any sum that works when a square is allowed, such as

$$1 + 2^3 = 3^2 .$$

Multiply both sides by $3^3$. On the left, $3^3 \cdot 1 = 3^3$ and $3^3 \cdot 2^3 = 6^3$. On the right, $3^3 \cdot 3^2 = 3^5$. So

$$3^3 + 6^3 = 3^5, \qquad 27 + 216 = 243 .$$

All three exponents are now 3 or more, and all three numbers are multiples of 3, because we multiplied 3 in. The same trick gives $7^3 + 7^4 = 14^3$ (from $1 + 7 = 2^3$) and the long gold diagonal $2^n + 2^n = 2^{n+1}$.

**The question is whether that is the only way.** Beal's conjecture says yes: if $A^x + B^y = C^z$ with whole numbers and every exponent greater than 2, then $A$, $B$ and $C$ have a common prime factor. A blue dot would be a solution that was not built by multiplying something in.

**Why squares are different.** With squares allowed, solutions with no shared factor are common. $3^2 + 4^2 = 5^2$ is one, and there are infinitely many like it. A few use only one square, such as $2^5 + 7^2 = 3^4$, which is $32 + 49 = 81$. That is why the rule says "greater than 2".

**Fermat's Last Theorem is a special case.** Pierre de Fermat wrote in a margin in 1637 that $a^n + b^n = c^n$ has no solution in positive whole numbers when $n$ is 3 or more. If there were one, dividing out any factor shared by all three numbers would leave a solution with no shared factor: a blue dot. So Beal's conjecture, if true, contains Fermat's theorem. Andrew Wiles proved Fermat's theorem in work published in 1995.

## Where it stands today

Andrew Beal, a banker in Dallas who studies numbers for pleasure, came to the statement in 1993 while testing sums of powers by computer. In 1997 he offered a prize for a proof or a counterexample. It began at 5,000 dollars and is now **one million dollars**, held by the American Mathematical Society. Computer searches found no blue dot. Peter Norvig's programs, for example, tried bases up to 250,000 with exponents up to 7.

**In December 2026 a proof was posted.** A 45-page preprint dated 14 December 2026 claims the conjecture, and it came with a second proof written in Lean, a language in which a program checks every logical step. The work was done with computer help. On 15 December, Andrew Sutherland of MIT reported that the Lean files passed every independent check he ran, and that they prove Fermat's Last Theorem as a short consequence.

Three cautions belong with that. The Lean proof is a different argument from the one in the written paper. The checks show that the proof matches the statement as it is written in Lean; Sutherland notes that whether it matches the paper is a separate question. And no journal has refereed any of it. The prize rules ask for publication in a refereed journal and then a two-year wait, so the prize has not been awarded.

## Try this

- With **3 and up**, raise **Numbers up to**. The number of powers grows fast. How fast does the number of gold dots grow? Does a blue one ever appear?
- Tap the dots along the diagonal. Most are powers of 2. Why does adding a power of 2 to itself always give another power of 2? At 100,000,000 one dot on the diagonal is not a power of 2. Which?
- Switch to **2 and up** and find $2^5 + 7^2 = 3^4$ in the list of blue ones. Check it by hand.
- Take $1 + 2^3 = 3^2$ and multiply both sides by $3^9$ instead of $3^3$. What equation do you get? Are all three exponents still 3 or more?
- Make your own gold dot. Start from $1 + 26 = 27 = 3^3$ and multiply both sides by $26^3$. (You should reach $26^3 + 26^4 = 78^3$.)
