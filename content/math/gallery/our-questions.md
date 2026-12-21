---
title: "Questions of our own"
summary: "Most famous problems have many people working on them. These questions came out of building this site, and as far as we can tell nobody else is asking them. Each one comes with the evidence, what we searched, and what we could and could not prove."
emoji: "❓"
gtags: [numbers, unsolved]
weight: 420
ladder_links:
  - { url: "/math/gallery/beal/", why: "the picture Question 1 comes from" }
  - { url: "/math/gallery/crossing-numbers/", why: "the question that turned out not to be ours" }
  - { url: "/math/gallery/still-unsolved/", why: "famous open questions about whole numbers" }
  - { url: "/math/grade-6/whole-number-exponents/", why: "what a power is" }
  - { url: "/math/algebra-2/log-scales/", why: "the scale used on the chart" }
credits:
  - { name: "Our own work", what: "the questions, the counts, the chart and the short proof on this page are ours. We reviewed them ourselves on 20 December 2026; none of it has been reviewed by a specialist" }
  - { name: "Our own program", what: "the counts for Question 1 come from a program we wrote that tries every pair of powers up to ten quadrillion. Its first four counts match what the Beal's conjecture page finds in your browser" }
  - { name: "The Rhythm of Numbers", url: "/connections/rhythm-of-numbers/#oq-5", what: "the matrix and the computations behind Question 2" }
  - { name: "B. Ábrego, O. Aichholzer, S. Fernández-Merchant, P. Ramos and G. Salazar, “Shellable drawings and the cylindrical crossing number of Kₙ” (arXiv 1309.3665)", url: "https://arxiv.org/abs/1309.3665", what: "the description of the 1964 construction of Blažek and Koman, which our crossing rule turned out to match" }
---
## What you're seeing

The chart belongs to Question 1 below. On [the Beal's conjecture page](/math/gallery/beal/), a gold dot is a pair of powers, each with exponent 3 or more, that add up to another such power. The chart shows **how many gold dots there are up to a limit $N$**, for limits from ten thousand to ten quadrillion.

Both axes are logarithmic: each step along the bottom multiplies $N$ by 100, and each step up multiplies the count by 10. On such a chart a rule like "the count grows as a fixed power of $N$" shows up as a straight line. The dashed line has slope $\tfrac16$. Tap a column to read its numbers, and switch **Show** to divide every count by $N^{1/6}$.

## Question 1: how many gold dots are there?

Beal's conjecture asks a yes-or-no question: is there ever a blue dot? Nobody seems to ask the counting question about the gold ones. Write $G(N)$ for the number of pairs of powers, with exponents 3 or more, whose sum is again such a power and is at most $N$.

**The evidence.** Our program tried every pair up to $10^{16}$. We then recounted with two more programs, each written separately and each working a different way. All three agree at every limit they share: the second up to $10^{15}$, the third up to $10^{16}$.

| $N$ | $10^4$ | $10^6$ | $10^8$ | $10^{10}$ | $10^{12}$ | $10^{14}$ | $10^{16}$ |
|---|---|---|---|---|---|---|---|
| $G(N)$ | 13 | 25 | 48 | 101 | 198 | 416 | 858 |

Each time $N$ grows a hundredfold, the count roughly doubles. A hundredfold raised to the power $\tfrac16$ is about 2.15.

**What we proved: there are at least about $0.31\,N^{1/6}$.** Take any whole numbers $a$ and $b$, and let $m = a^3 + b^3$. Multiply $a^3 + b^3 = m$ through by $m^3$:

$$(am)^3 + (bm)^3 = m^4 .$$

That is a gold dot, and its largest number is $m^4$. Different pairs $a, b$ give different dots. So every pair with $a^3 + b^3 \le N^{1/4}$ counts, and there are at least $\tfrac12 M^2$ of those, where $M$ is $\sqrt[3]{N^{1/4}/2}$ rounded down. For large $N$ that is about $0.31\,N^{1/6}$. With $a = 1$, $b = 2$ the recipe gives $9^3 + 18^3 = 9^4$.

**A second family of the same size.** Take $c$ larger than $a$ and let $m = c^3 - a^3$. Then

$$(am)^3 + m^4 = (cm)^3 .$$

With $a = 1$, $c = 2$ this is $7^3 + 7^4 = 14^3$, one of the first dots on the Beal page. Up to $10^{12}$ this recipe makes 53 dots and the first makes 41.

**How much the two recipes explain.** Less than half. Up to $10^{12}$ there are 198 gold dots. The two recipes make 94 of them, and 38 more are a power added to itself that the recipes do not make. The other 66 come from close relatives. One relative uses a smaller multiplier: $3^3 + 13^3 = 2224 = 2^4 \times 139$, so multiplying through by $139^3$ is enough, and gives $417^3 + 1807^3 = 278^4$. Another starts from fourth powers: $1^4 + 2^4 = 17$ gives $17^4 + 34^4 = 17^5$.

**What we could not prove: that there are no more than that.** The only ceiling we can prove is crude. There are about $N^{1/3}$ powers up to $N$, so there are at most about $N^{2/3}$ pairs to try. Between $N^{1/6}$ and $N^{2/3}$ is a wide gap. The counts sit near the bottom of it: divided by $N^{1/6}$, they give 1.98 at $10^{12}$ and 1.85 at $10^{16}$. Leaving out the dots where a power is added to itself, the same ratio climbs from 1.53 to 1.67.

**The question.** Is $G(N)$ close to a constant times $N^{1/6}$ for large $N$? If so, what is the constant? An answer would say that almost every gold dot comes from recipes like these and their relatives.

**What we searched.** On 20 December 2026 we looked for earlier work. We found a hobbyist's tables of such counts, which a search summary says reach much further than ours under their own counting rules; we could not open that page. We found no formula and no growth rate stated anywhere. That is not proof that none exists.

## Question 2: a ratio that will not settle

This one comes from [the Rhythm of Numbers](/connections/rhythm-of-numbers/#oq-5). That page builds a matrix from the rhythms with periods 1 to $m$, and studies its eigenvalues, the numbers that say how much the matrix stretches things.

**The evidence.** One over the smallest eigenvalue is between 2.6 and 2.7 times the largest, at every size we computed, up to 30 million. For a close cousin, the gcd matrix, the ratio is about 2.57.

**What is proved.** The largest eigenvalue grows at a known rate, and the smallest shrinks at exactly the mirror rate. Both are on the Rhythm of Numbers page. Those rates leave the ratio free to drift slowly; the proofs do not pin it down.

**The question.** Does the ratio settle on a limit as $m$ grows? If it does, what number is it? We did not recognize 2.57 as any known constant.

## A question that turned out not to be ours

On [the crossing numbers page](/math/gallery/crossing-numbers/) we send a line around the outside of the circle when a simple rule about its two endpoints says so. We chose that rule ourselves, and our program found that it gives exactly Hill's number for every size from 5 to 40. We meant to ask here whether it does so for every size.

Before writing the question down we searched. The rule is not new. Up to a turn of the circle it is the construction that J. Blažek and M. Koman published in 1964: draw the points as a regular polygon, keep the diagonals of positive slope inside, and send every other line outside. It has long been known to give Hill's number for every size.

We have corrected the credit on that page. We leave the story here because it is the usual fate of a "new" question, and the reason the search comes before the claim.

## How we work on these

1. **State it exactly.** A question nobody can check is not a question yet.
2. **Test it by computer** as far as we can, and say how far.
3. **Search for it.** Someone has usually been there first.
4. **Try to prove something,** even a small part, and write down what failed.
5. **Say what kind of support each statement has:** proved, computed, or guessed.

## Try this

- In the first recipe take $a = 1$, $b = 3$. What is $m$? Write the gold dot and check it with a calculator.
- In the second recipe take $a = 2$, $c = 3$. What dot do you get? Is it on the Beal page's chart at 100,000,000?
- Switch the chart to **the counts divided by $N^{1/6}$**. One line falls and one rises. Where would you guess they are heading?
- A power added to itself is a gold dot whenever twice a power is a power, as in $2^5 + 2^5 = 2^6$. The first recipe with $a = b$ gives more: try $a = b = 3$.
- Can you find a recipe of your own? Start from $a^4 + b^4 = m$ and decide what to multiply by so that all three numbers become powers with exponents 3 or more.
