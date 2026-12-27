---
title: "Six new primes from pi, one now proved: all their digits"
linkTitle: "New primes from pi"
description: "The bottom numbers of pi's 25,332nd, 27,651st, 32,394th, 37,721st and 114,198th best fractions are primes of 13,017 to 58,720 digits, the 11th to 15th of their kind: the 13,017-digit 11th is proved prime (15 November 2026) and the other four are probable primes. The top number of the 42,037th is a probable prime of 21,667 digits, the 16th of its kind. All found by Teddy Rook in November–December 2026. All the digits, downloads, SHA-256 fingerprints and Python code to check them yourself."
layout: rhythm-prime
# The URL stays /connections/rhythm-of-numbers/new-prime/ (linked from the Rhythm of Numbers page and the paper).
# The digits come from static/connections/rhythm/q<n>.txt (checked against the recomputed numbers by
# docs/papers/rhythm-of-numbers/compute/c12_third_pi.py, c12_third_newprimes.py, c12_third_fourteenth.py and c12_third_fifty.py; p<n>.txt for a top number). Chapter 17 of the paper (Sections 17.5,
# 17.6 and 17.8) has the details. When a primality proof is finished: change that prime's status, status_text and
# status_note below (add proved: true and cert_url), the proof: paragraphs, and the paper's wording ("probable prime")
# in Chapter 17, Appendix D and the open-questions summaries. q25332 was proved on 2026-11-15 (updated: below).
added: "2026-11-10"
updated: "2026-12-27"
lede: "Pi’s best fractions are 22/7, 333/106, 355/113, and on and on, each one closer than the last. Only a few of their bottom numbers are prime. In November 2026 Teddy Rook found the 11th, far out at fraction number 25,332 (13,017 digits), then the 12th at 27,651 (14,190 digits), the 13th at 32,394 (16,695 digits) and the 14th at 37,721 (19,465 digits), plus a prime on top: the top number of fraction 42,037 (21,667 digits), the first new prime top number since fraction 8,750. On 15 November 2026 the 13,017-digit 11th was proved prime. After an empty stretch from fraction 50,001 to 100,000, the ongoing search past 100,000 turned up the 15th prime bottom number on 27 December 2026: fraction number 114,198, with 58,720 digits. As far as we can find, no one has reported any of them before. The 11th is proved prime; the other five have passed the standard tests and are probable primes."
primes:
  - idx: 25332
    nth: "25,332nd"
    label: "The eleventh"
    proved: true
    status: "proven prime"
    status_text: "It passed the standard tests for primes, run independently twice, and then it was proved prime. Teddy Rook’s computer worked for five and a half days, from 9 to 15 November 2026, to build a certificate of 899 steps that anyone can check. Three programs have accepted it, and the public database factordb verified it on 15 November 2026 and lists the number as a proven prime."
    status_note: "You may call this one a prime, with no “probable”."
    cert_url: "https://factordb.com/?id=1100000013644211386"
    cert_label: "See the number and its certificate at factordb"
    found_by: "Teddy Rook, November 2026"
    place: "The 11th prime denominator of pi; the 10th is at fraction number 6,925"
    sha256: "73f98bd668e4c94394d07e7846ca7643d6ecf617317850bcbff60ac260ad7974"
  - idx: 27651
    nth: "27,651st"
    label: "The twelfth"
    status: "probable prime, no proof started"
    status_text: "It passed the same tests, run independently twice. No proof has been started yet; one would take roughly 40% longer than the proof of the eleventh did, about 8 days on the same computer."
    found_by: "Teddy Rook, November 2026"
    place: "The 12th prime denominator of pi, only 2,319 fractions after the 11th"
    sha256: "4373b2822612a676bfbbeec29a0ea3e56aac31467a99903804990469e10b659d"
  - idx: 32394
    nth: "32,394th"
    label: "The thirteenth"
    status: "probable prime, no proof started"
    status_text: "It passed the same tests, run independently twice. No proof has been started yet; one would take roughly 2.7 times as long as the proof of the eleventh did, about 15 days."
    found_by: "Teddy Rook, November 2026"
    place: "The 13th prime denominator of pi, 4,743 fractions after the 12th"
    sha256: "08bfe3ab0ebbd69b1945ad957a2fbae729aaca5a3e26ef00a80c9650711eb4a6"
  - idx: 37721
    nth: "37,721st"
    label: "The fourteenth"
    status: "probable prime, no proof started"
    status_text: "It passed the same tests, run independently twice. No proof has been started yet; one would take roughly 5 times as long as the proof of the eleventh did, about 27 days."
    found_by: "Teddy Rook, November 2026"
    place: "The 14th prime denominator of pi, 5,327 fractions after the 13th"
    sha256: "e400a170de02c0578e23b9d3b2e2ca73f2345ba9a4232cfee009c148d15af77d"
  - idx: 42037
    kind: p
    nth: "42,037th"
    label: "A top number: the sixteenth numerator"
    status: "probable prime, no proof started"
    status_text: "This one is a top number (numerator), not a bottom number: the 42,037th fraction is p₄₂₀₃₇/q₄₂₀₃₇, and it is p₄₂₀₃₇ that passed the tests for primes, run independently twice. Its bottom number is not prime. No proof has been started; one would take roughly 8 times as long as the proof of the eleventh did, about 42 days."
    found_by: "Teddy Rook, November 2026"
    place: "The 16th prime numerator of pi; the 15th is at fraction number 8,750"
    sha256: "ca837a3355299394dacfb035d2b07ad092625da952405d18ef3a1b2389510098"
  - idx: 114198
    nth: "114,198th"
    label: "The fifteenth"
    status: "probable prime, no proof started"
    status_text: "Rebuilt independently from two certified computations of pi (MPFR 4.2.0 interval arithmetic at 410,000 bits and mpmath 1.3.0 at 122,000 decimal places, agreeing through fraction 114,278), q₁₁₄₁₉₈ has exactly 58,720 digits, has no prime divisor below 10⁷, passes 2^(q−1) ≡ 1 (mod q) and the strong Baillie–PSW test in GMP 6.2.1; its top number p₁₁₄₁₉₈ (58,721 digits) is composite. Modulo 12 it leaves remainder 5 (the note F). No proof has been started; one would take roughly 414 times as long as the proof of the eleventh (around 30 processor-years, or 6 years on the same six-core laptop)."
    found_by: "Teddy Rook, December 2026"
    place: "The 15th prime denominator of pi, 76,477 fractions after the 14th"
    sha256: "cd63698c8f0ab7e670167b33ecb8d3cce7610b0b001d414ce7519f805764363a"
where:
  - "Pi’s continued fraction, [3; 7, 15, 1, 292, 1, 1, …], gives a list of fractions that close in on pi, one per step. Their bottom numbers are called q₁, q₂, q₃, …, so q₁ = 7 (from 22/7) and q₃ = 113 (from 355/113). Each is made from the two before it: multiply the last one by the next term of the continued fraction and add the one before that."
  - "The [Rhythm of Numbers paper](/connections/rhythm-of-numbers/paper/) asked whether infinitely many of these bottom numbers are prime. Up to fraction number 20,000 there were ten, the last at number 6,925. The same question can be asked of the top numbers, p₁, p₂, p₃, …: up to fraction 20,000 there were fifteen prime ones, the last at number 8,750. Teddy Rook carried the search to fraction 50,000, top and bottom numbers, with his own programs and found that the bottom numbers q₂₅₃₃₂, q₂₇₆₅₁, q₃₂₃₉₄ and q₃₇₇₂₁ and the top number p₄₂₀₃₇ pass the tests for primes. To save time he first used a “rhythm sieve”: the rule that builds each bottom number, run with the remainders after division by every prime below ten million, which throws out about 19 candidates in 20 before any huge number is touched. You can hear a small version of it on the [Rhythm of Numbers page](/connections/rhythm-of-numbers/#sieve)."
  - "We rebuilt all five numbers from scratch, from two separate high-precision values of pi, and got the same digits. We also repeated the search ourselves, the bottom numbers to fraction 38,571 and the top numbers to fraction 42,037: these are the only new ones that pass there, and our search turned up the top number at 42,037 on its own. Beyond that, to fraction 50,000, the counts rest on his search. In December 2026 the search went on from fraction 50,001 to 100,000, top and bottom numbers, on his computer with a program of ours; the sieve left 5,721 numbers of 25,800 to 51,400 digits, and none passed. Continuing past 100,000 toward 250,000, the search found the 15th prime bottom number on 27 December 2026: q₁₁₄₁₉₈, with 58,720 digits. We independently rebuilt it from two certified computations of pi and confirmed it passes trial division to 10⁷, 2^(q−1) ≡ 1 (mod q), and the strong Baillie–PSW test. In each of the six fractions, the other number is not prime."
probable:
  - "Checking that a number this big is prime by trying every possible divisor would take longer than the age of the universe. Instead, there are quick tests that every prime passes and almost every non-prime fails. The strongest common one is the **Baillie–PSW test**. No one has ever found a non-prime that passes it, but no one has proved that none exists either. A number that passes is called a **probable prime**."
  - "The first five numbers passed the Baillie–PSW test and 25 more rounds of the Miller–Rabin test with random bases; the 58,720-digit fifteenth (q₁₁₄₁₉₈) has no prime factor below 10⁷ and passed 2^(q−1) ≡ 1 (mod q) and the strong Baillie–PSW test in GMP 6.2.1."
  - "A **proof** is a different kind of computation. The elliptic-curve method (ECPP) builds a chain of facts, a certificate, that shows the number is prime beyond any doubt; checking the certificate is much faster than making it. That computation is finished for the eleventh (the 13,017-digit bottom number at fraction 25,332), so for that number “probable prime” has become “prime”. The other five are still probable primes."
proof:
  - "A proof of this kind works like a ladder going down. To show the big number is prime, the method finds a special curve (an elliptic curve) whose arithmetic ties the big number to a smaller one: if the smaller number is prime, so is the big one. Then it does the same for the smaller number, and so on. For the 11th the ladder has **899 steps** and ends at 14,449,613,517,291,620,243, a number small enough to check by plain division."
  - "Building the ladder is the slow part. Teddy Rook ran the free program CM by Andreas Enge (version 0.4.4, the method called fastECPP) on a six-core laptop from 9 to 15 November 2026. It took about five and a half days, or 635 hours of processor time. Checking a finished ladder is far quicker, about 10 processor-hours."
  - "The certificate was checked three times on that computer: by CM when the run ended, by CM’s separate checking program, and by a different program, PARI/GP. All three accept it. A fourth program, written just for this and sharing no code with the others, redid the arithmetic for the 202 largest steps and found no error; it was stopped there on purpose, so the other 697 steps were not redone by it. He also confirmed that the number in the certificate is the bottom number of fraction 25,332, worked out again from pi."
  - "The certificate is public. The database [factordb](https://factordb.com/?id=1100000013644211386) holds it, verified it on 15 November 2026, and lists the number as “P”, a proven prime. The number in the certificate is the same 13,017-digit number printed above, and the file’s SHA-256 fingerprint begins 9580db71 and ends f099a4469."
check:
  - "You don’t have to take our word for it. This short Python program uses only the standard library. It works out pi with Machin’s formula from 1706, finds the continued fraction (keeping only terms that are certain), rebuilds the number, compares it with the downloaded file, prints its SHA-256 fingerprint, and runs the Miller–Rabin test. For the first five numbers everything but the last step takes from several seconds to a minute or two, and with gmpy2 installed the Baillie–PSW test finishes in under a minute; for the 58,720-digit q₁₁₄₁₉₈, gmpy2 is strongly recommended."
  - "Save the program and q25332.txt, q27651.txt, q32394.txt, q37721.txt, p42037.txt or q114198.txt in the same folder and run, for example, `python3 check_pi_prime.py 37721` for a bottom number or `python3 check_pi_prime.py 42037 p` for the top number. Python 3.8 or later is enough."
why:
  - "Six numbers, proved or not, cannot answer the question “are there infinitely many?”. What they can do is test the paper’s rule of thumb, which says a typical number should have about 2 ln 2 × ln n ≈ 1.39 ln n prime bottom numbers among its first n fractions. By fraction 50,000 that rule expects about 14.1 prime bottom numbers (95% of the time between 8 and 22) and 13.5 prime top numbers (between 7 and 21), and pi had 14 and 16. By fraction 114,198, with the 15th prime bottom number found, the rule expects 15.3 (95% range 8 to 23) and pi sits right at 15. That is ordinary: pi keeps looking like a typical number."
  - "The long wait from fraction 6,925 to 25,332 is ordinary too, the bunch of four after it is probably luck, and so is the long wait for a top number, from 8,750 to 42,037 (about 1 chance in 9). The bottom numbers grow by about 1 digit every 2 steps, and the bigger a number is, the rarer primes are. So the expected count grows only like a logarithm: roughly one more prime each time the fraction number doubles. Primes that arrive at random like this often come in clumps, with long gaps in between. After the empty stretch from 50,001 to 100,000 (which happens about one time in seven for both kinds together), the 15th prime bottom number arrived at fraction 114,198, ending a 76,477-step gap since fraction 37,721 (a gap of 1.54 in heuristic time, exceeded about 22% of the time). From fraction 114,198, the chance of a 16th prime bottom number is about 54% by fraction 200,000, 66% by 250,000, and 82% by 400,000."
further:
  - "**Searching further.** From fraction 50,001 to fraction 100,000 the numbers grow from about 25,800 to 51,400 digits. The rhythm sieve threw out about 94 in 100 of them, leaving 5,721 top and bottom numbers to test (~170 processor-hours on six cores), and none was prime. Continuing past 100,000 toward 250,000 turned up the 15th prime bottom number on 27 December 2026: q₁₁₄₁₉₈, with 58,720 digits."
  - "**What it means.** Reaching fraction 114,198 puts pi right back on the rule of thumb: 15 prime bottom numbers found against 15.3 expected. Continuing to fraction 250,000 gives about a 66% chance of a 16th prime bottom number."
  - "**Proving is the hard part.** The cost of an elliptic-curve proof grows with about the fourth power of the number of digits. A prime of 26,000 digits would take about 15 times as long as the eleventh, around 10,000 processor-hours (a few months on six cores). At 58,720 digits, q₁₁₄₁₉₈ would take about 414 times as long as the eleventh—around 30 processor-years (6 years on a six-core laptop). Proofs of that size have been done on clusters, and several of 50,000 to 65,000 digits are listed for 2026. The largest so far has 109,297 digits; it took two machines, with 64 and 96 cores, about two years."
  - "**Does any recent mathematics help?** Not much. We found no faster general method of proof, and the elliptic-curve method is still the practical one for a number with no special form. The new tests from 2026 that we found either work only for special forms that pi's fractions don't have, or are of theoretical interest and far slower. One practical gain: the first and longest phase of the proving program can be linked to gwnum, the arithmetic library behind the Mersenne-prime search, which the program’s author estimates is about 1.6 times faster than the usual one."
notes:
  - "Found by Teddy Rook (November–December 2026) with his own search programs; checked independently for The Rhythm of Numbers. The scripts are c12_third_pisearch.py, c12_third_sieve.py, c12_third_pi.py, c12_third_newprimes.py, c12_third_fourteenth.py and c12_third_fifty.py in the paper’s source, plus the independent MPFR/mpmath/GMP verification of q₁₁₄₁₉₈."
  - "Chapter 17 of [the paper](/connections/rhythm-of-numbers/paper/), “A third look at the open questions” (Sections 17.5, 17.6 and 17.8), has the method, the checks, the proof of the eleventh and the comparison with the rule of thumb, and Appendix D prints all the digits."
  - "The proof: A. Enge, “FastECPP over MPI” (2024), [arXiv:2404.05506](https://arxiv.org/abs/2404.05506), and his program [CM](https://www.multiprecision.org/cm/); the certificate is entry 1100000013644211386 at [factordb](https://factordb.com/?id=1100000013644211386). The independent checker is in the paper’s source (c12_ecpp_check)."
  - "The search from fraction 50,001 to 100,000: the program, its record and the statistics are in the paper's source (search100k/ and c12_third_hundred.py), and Section 17.8 of the paper. Going further: the timings are ours (gmpy2 2.3.2 with GMP 6.3.0, one strong probable-prime test to base 2, on a 2.3 GHz server core; numbers rebuilt from pi to fraction 100,000). The share left by the sieve is ζ(2)e^(−γ)/ln 10⁷ ≈ 5.7%, as in Section 17.6 of the paper. Records: the [Prime Pages list of elliptic-curve proofs](https://t5k.org/top20/page.php?id=27) and A. Enge, [Primality record with ECPP, 109,297 digits](https://enge.math.u-bordeaux.fr/blog/ecpp-109297.html), which also reports the gwnum speed-up. New tests of 2026: [arXiv:2604.18498](https://arxiv.org/abs/2604.18498) (numbers of the form Kp^ℓ − 1) and a [single-shift variant of the AKS test](https://www.mdpi.com/2073-431X/15/12/958)."
  - "Earlier terms: [OEIS A259490](https://oeis.org/A259490) lists the first ten prime bottom numbers of pi’s fractions and notes that the next is beyond its search limit. OEIS counts from 0, so its index is one more than ours: our fractions 25,332, 27,651, 32,394, 37,721 and 114,198 are its k = 25,333, 27,652, 32,395, 37,722 and 114,199. [OEIS A086785](https://oeis.org/A086785) lists fifteen prime top numbers; p₄₂₀₃₇ would be the sixteenth."
  - "The tests: R. Baillie and S. S. Wagstaff, “Lucas pseudoprimes,” *Mathematics of Computation* 35 (1980); A. O. L. Atkin and F. Morain, “Elliptic curves and primality proving,” *Mathematics of Computation* 61 (1993). Background: [Probable prime (Wikipedia)](https://en.wikipedia.org/wiki/Probable_prime) and [Baillie–PSW primality test (Wikipedia)](https://en.wikipedia.org/wiki/Baillie%E2%80%93PSW_primality_test)."
credits:
  - { name: "Teddy Rook", what: "found the six primes with his own search programs (November–December 2026) and proved the eleventh prime (15 November 2026)" }
  - { name: "Andreas Enge", what: "CM, the free program that built the certificate (fastECPP)" }
  - { name: "factordb.com", what: "the public record of the certificate" }
  - { name: "Our own code", what: "the independent checks, the page and the Python program; pi from Machin’s formula (1706) in the program, and from the mpmath and MPFR libraries in the paper’s scripts" }
---
