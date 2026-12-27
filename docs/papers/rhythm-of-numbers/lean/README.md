# Lean check of "The Rhythm of Numbers": the fractions of e

Three files state and prove in Lean 4 with Mathlib the results of the paper about the fractions of e
(Section 16.2, "e modulo a prime", and Section 17.4, "Question 1: the number e, completed"), and Euler's theorem
that those fractions belong to e.
Lean accepts a proof only if every step follows from the definitions, so these results do not depend on anyone's
arithmetic.

The terms are those of Euler's expansion e = [2; 1, 2, 1, 1, 4, 1, 1, 6, …], and p_n/q_n are the fractions built
from them by the usual rule (q_0 = q_1 = 1, p_0 = 2, p_1 = 3, and each next number is the term times the last
number plus the one before). Everything is proved from that rule alone.

## `EConvergents.lean`: the fractions (82 theorems)

| Paper | Theorems | What is proved |
|---|---|---|
| The closed forms (Chapter 17; taken in the paper from Hermite and Cohn) | `q_closed_paper`, `p_closed_paper` (also `q_closed`, `q_closed_two`, `p_closed`, `p_closed_two`) | All six formulas, for every n, from the rule. The tools are three identities between the sums: `pascal_sum`, `A_succ` and `B_succ` |
| Theorem (forced divisors) | `dvd_q_a`, `dvd_q_b`, `dvd_q_c`, `dvd_p` | m divides q_{3m-3} and q_{3m-1} for every m ≥ 1, q_{3m-7} for m ≥ 3, and p_{3m-4} for m ≥ 2 |
| Theorem (forced divisors), the consequences | `q_prime_only`, `p_prime_only` | A bottom number can be prime only at step 2 or at steps one more than a multiple of 3. A top number at a step two more than a multiple of 3 is prime only at step 2 |
| Proposition (the sign flip) | `q_flip`, `p_flip` | Modulo any prime ℓ, q_{n+3ℓ} ≡ -q_n and p_{n+3ℓ} ≡ p_n |
| Proposition of Chapter 16 (the period divides 6ℓ) | `q_period`, `p_period` | 6ℓ is a period of the bottom numbers and 3ℓ of the top numbers, modulo any prime ℓ |
| Proposition (the sign flip), exact periods | `q_period_iff`, `p_period_iff`, `q_period_two_iff`, `p_period_two_iff` | For an odd prime ℓ, T is a period of the bottom numbers exactly when 6ℓ divides T, and of the top numbers exactly when 3ℓ divides T. For ℓ = 2 both periods are exactly 6 |
| Theorem (the Period Conjecture of Schalm) | `schalm_period_odd`, `schalm_period_even` (from `q_shift`, `p_shift`, `q_period_iff_odd`) | For every M, q_{n+3M} ≡ (-1)^M q_n and p_{n+3M} ≡ p_n modulo M. So for every odd M > 1 the period of the bottom numbers modulo M is exactly 6M, and for every even M it divides 3M. Stated for Schalm's sequence `Q` (ours with a 0 in front), with "the period" meaning the least positive period (`IsLeastPeriod`) |

The Period Conjecture is from the appendix by K. Schalm to J. Sondow, "Which partial sums of the Taylor series
for e are convergents to e?" (arXiv:0709.0671; Contemp. Math. 517, 2010), where it is checked numerically for
M ≤ 1000. Earlier work: C. Elsner, "On arithmetic properties of the convergents of Euler's number", Colloq.
Math. 79 (1999), has congruences for every third convergent from which the forced divisors follow for odd m,
and shows that those convergents repeat modulo an odd s after 2s of his steps (6s of ours).

The proofs of the closed forms are not the paper's: the paper cites them, and here they are proved by induction
from the rule. The proof that 6ℓ is a period goes through the sign flip, not through the trace argument of
Chapter 16.

## `EulerE.lean`: the fractions belong to e (30 theorems)

| Statement | Theorems | What is proved |
|---|---|---|
| Euler's theorem, as a limit | `tendsto_e`, `e_close` | p_n/q_n tends to e, and the distance from e to p_n/q_n is at most e / ((n/3)! q_n) |
| Euler's theorem, for Mathlib's own definition of the continued fraction of a real number (`GenContFract.of`) | `e_head`, `e_terms` | The whole-number part of e is 2 and the terms after it are 1, 2, 1, 1, 4, 1, 1, 6, … |
| The fractions are the convergents of e | `e_nums_dens`, `e_convs` | p_n and q_n are the top and bottom numbers of that continued fraction |

The proof is by Hermite's integrals, as in H. Cohn, "A short proof of the simple continued fraction expansion of
e" (2006). With J(a, b) = ∫₀¹ x^a (x-1)^b e^x dx, the errors q_n e - p_n are J/n! up to sign (`err_closed`,
`err_closed_two`), by one integration by parts (`J_parts`). The integrals are at most e in size (`J_bound`) and
have a known sign (`J_sign`), so the errors tend to 0 and alternate in sign, and that fixes every term.

## `EPalindrome.lean`: palindromes and forced coprimality (25 theorems)

| Paper | Theorems | What is proved |
|---|---|---|
| Proposition (`prop:th-palindrome`, denominator palindrome) | `q_three_step`, `q_palindrome_boundary`, `q_palindrome`, `q_zero_pair` | The 3-step recurrence $Q_{k+1} = (4k+6)Q_k + Q_{k-1}$, the palindrome $q_{3(M-3-k)+1} \equiv q_{3k+1} \pmod M$ for every odd $M \ge 3$, and symmetric pairing of zeros |
| Proposition (`prop:th-palindrome`, coprimality) | `q_not_dvd_two`, `q_not_dvd_three`, `q_not_dvd_five`, `q_coprime_30` | $\gcd(q_{3k+1}(e), 30) = 1$ for every $k \ge 0$ |
| Proposition (`prop:th-num-palindrome`, numerator palindromes) | `p_three_step`, `p_block_step`, `p_palindrome_pair`, `p_zero_palindrome`, `p_one_palindrome` | $p_{3(M-3-k)+1} \equiv p_{3k+1} \pmod M$ for all $M \ge 3$ and $p_{3(M-2-k)} \equiv p_{3k} \pmod M$ for all $M \ge 2$ (both even and odd $M$) |
| Proposition (`prop:th-num-palindrome`, forced divisors & coprimality) | `p_dvd_two`, `p_dvd_three`, `p_one_not_dvd_two`, `p_one_not_dvd_five`, `p_one_not_dvd_seven`, `p_one_not_dvd_eleven`, `p_one_coprime_770`, `p_zero_not_dvd_three`, `p_zero_not_dvd_five`, `p_zero_not_dvd_seven`, `p_zero_coprime_105` | $2 \mid p_{6j}(e)$, $3 \mid p_{9j+1}(e)$, $\gcd(p_{3k+1}(e), 770) = 1$, and $\gcd(p_{3k}(e), 105) = 1$ for all $j, k \ge 0$ |
| Proposition (`prop:th-num-palindrome`, prime residue classes) | `p_prime_mod_18` | For $n \ge 10$, if $p_n(e)$ is prime then $n \bmod 18 \in \{3, 4, 7, 9, 13, 15, 16\}$ (eliminating 11 of 18 residue classes; formalizing this caught an earlier draft that omitted 9 and 15, since $p_{27}(e)$ is prime) |

## What is not checked

The rest of the paper. In particular nothing about pi, the correlation matrix, the counts of primes, or anything found by computation.

## Running it

This folder is a Lake project pinned to Lean 4.36.0 and Mathlib v4.36.0 (`lean-toolchain`, `lakefile.toml`,
`lake-manifest.json`). With Lean installed (through `elan`):

    lake exe cache get
    lake build

The first command fetches Mathlib already compiled; the second checks all three files. `EConvergents.lean` also stands alone: from any
project that depends on Mathlib v4.36.0, `lake env lean EConvergents.lean` prints nothing when every proof is
accepted. `EulerE.lean` and `EPalindrome.lean` import `EConvergents`, so they need the project.

All 137 theorems are accepted, with no `sorry`, and `#print axioms` reports only Lean's three standard axioms
(`propext`, `Classical.choice`, `Quot.sound`).
