---
title: "New Lean-Checked Theorems"
linkTitle: "Lean-Checked Theorems"
description: "All 47 new theorems I formalized and machine-checked in Lean 4 (with Mathlib v4.36.0) across The Rhythm of Numbers and Crowding Out the Good, with zero sorry placeholders and standard axioms only."
layout: lean-proofs
eyebrow: "Lean 4.36.0 + Mathlib · Machine-Checked Proofs"
added: "2026-12-27"
lede: "I formalized and machine-checked 47 new theorems in Lean 4 across both of my papers—25 in *The Rhythm of Numbers* and 22 in *Crowding Out the Good*. Every proof compiles with zero `sorry` placeholders and depends only on Lean's three standard axioms."
stats:
  - { num: "47", label: "New theorems checked" }
  - { num: "0", label: "sorry placeholders" }
  - { num: "495", label: "Total across both papers" }
  - { num: "3", label: "Standard axioms only" }
short:
  - "**What Lean checks:** Lean 4 accepts a theorem only when every logical step reduces to the core kernel. None of these 47 statements depends on hand algebra, intuition, or floating-point checks."
  - "***The Rhythm of Numbers* (`EPalindrome.lean`, 25 new theorems):** proves the denominator palindrome for $q_{3k+1}(e)$, the two numerator palindromes for $p_{3k+1}(e)$ and $p_{3k}(e)$ modulo every integer $M$, the forced divisors $2 \\mid p_{6j}(e)$ and $3 \\mid p_{9j+1}(e)$, the coprimality laws $\\gcd(q_{3k+1}(e), 30) = 1$, $\\gcd(p_{3k+1}(e), 770) = 1$, and $\\gcd(p_{3k}(e), 105) = 1$, and the mod-18 filter on prime numerators of $e$. That brings the paper's Lean check to **137 theorems** across 3 files."
  - "***Crowding Out the Good* (`Upgrades.lean`, 22 new theorems):** proves that the first peak of a boom is strictly the highest, the exact Fate 2 Hopf period bounds $2\\tau_c < T_c < 4\\tau_c$, that the even-mix Hopf bifurcation is strictly supercritical, the asymmetric settled-state Hopf boundary and speed-independent stability region, the hump-shaped network-effect quality thresholds, the $K$-venue Potts chase stability rule, the discrete-time zero-pressure revival race, and the uniqueness of the golden-ratio fixed point of the Möbius map. That brings the paper's Lean check to **358 theorems** (346 distinct) across 18 files."
  - "**One real bug caught:** formalizing the mod-18 numerator filter in Lean caught an arithmetic slip in my own draft paper—Lean rejected my claim that 13 of 18 residue classes were eliminated, and checking why turned up an explicit prime counterexample, $p_{27}(e)$."
catch:
  heading: "What Lean caught in my own draft"
  paras:
    - "In my earlier draft of Proposition `prop:th-num-palindrome` in *The Rhythm of Numbers*, I wrote that combining $n \\not\\equiv 2 \\pmod 3$, $n \\not\\equiv 0 \\pmod 6$, and $n \\not\\equiv 1 \\pmod 9$ left only $n \\equiv 3, 4, 7, 13, 16 \\pmod{18}$ for prime numerators $p_n(e)$ ($n \\ge 10$)—eliminating 13 of the 18 residue classes."
    - "When I asked Lean 4's `omega` tactic to prove that statement, it refused. Looking at the counterexample goals immediately showed why: **$n \\equiv 9$ and $n \\equiv 15 \\pmod{18}$ are not eliminated** by those three conditions. Checking the actual numerators of $e$ confirmed it: **$p_{27}(e)$ is prime**, and $27 \\equiv 9 \\pmod{18}$. The true filter (`Rhythm.E.p_prime_mod_18`) leaves **7 of the 18 residue classes** ($3, 4, 7, 9, 13, 15, 16 \\pmod{18}$), eliminating 11 of 18. I corrected the paper's TeX source and updated the site."
papers:
  - id: "rhythm"
    title: "The Rhythm of Numbers"
    badge: "25 new theorems"
    file: "docs/papers/rhythm-of-numbers/lean/EPalindrome.lean"
    total: "137 theorems across 3 files"
    paper_url: "/connections/rhythm-of-numbers/paper/"
    paper_link_label: "Read the paper"
    intro:
      - "These 25 theorems build directly on `EConvergents.lean` (my earlier 82-theorem formalization of $e$'s convergents and Schalm's Period Conjecture) and prove both new palindrome propositions from Chapter 17 (`prop:th-palindrome` and `prop:th-num-palindrome`) from the recurrence alone."
    groups:
      - name: "Denominator 3-step recurrence and palindrome"
        ref: "Prop. 17.x (prop:th-palindrome)"
        theorems: ["q_three_step", "q_palindrome_boundary", "q_palindrome", "q_zero_pair"]
        summary: "Proves $Q_{k+1} = (4k + 6)Q_k + Q_{k-1}$ for $Q_k = q_{3k+1}(e)$, the palindrome $q_{3(M-3-k)+1}(e) \\equiv q_{3k+1}(e) \\pmod M$ for every odd $M \\ge 3$, and that zeros modulo an odd $M$ occur in symmetric pairs $\\{k, M - 3 - k\\}$."
      - name: "Denominator coprimality to 30"
        ref: "Prop. 17.x (prop:th-palindrome)"
        theorems: ["q_not_dvd_two", "q_not_dvd_three", "q_not_dvd_five", "q_coprime_30"]
        summary: "Proves that 2, 3, and 5 never divide any prime-eligible denominator $q_{3k+1}(e)$, so $\\gcd(q_{3k+1}(e), 30) = 1$ for every $k \\ge 0$."
      - name: "Numerator palindromes for every integer M"
        ref: "Prop. 17.x (prop:th-num-palindrome)"
        theorems: ["p_three_step", "p_block_step", "p_palindrome_pair", "p_zero_palindrome", "p_one_palindrome"]
        summary: "Proves both numerator palindromes—$p_{3(M-3-k)+1}(e) \\equiv p_{3k+1}(e) \\pmod M$ ($M \\ge 3$) and $p_{3(M-2-k)}(e) \\equiv p_{3k}(e) \\pmod M$ ($M \\ge 2$)—for every modulus $M$, even as well as odd."
      - name: "Forced numerator divisors and coprimality to 770 and 105"
        ref: "Prop. 17.x (prop:th-num-palindrome (i)–(ii))"
        theorems: ["p_dvd_two", "p_dvd_three", "p_one_not_dvd_two", "p_one_not_dvd_five", "p_one_not_dvd_seven", "p_one_not_dvd_eleven", "p_one_coprime_770", "p_zero_not_dvd_three", "p_zero_not_dvd_five", "p_zero_not_dvd_seven", "p_zero_coprime_105"]
        summary: "Proves $2 \\mid p_{6j}(e)$, $3 \\mid p_{9j+1}(e)$, $\\gcd(p_{3k+1}(e), 770) = 1$ ($770 = 2 \\cdot 5 \\cdot 7 \\cdot 11$), and $\\gcd(p_{3k}(e), 105) = 1$ ($105 = 3 \\cdot 5 \\cdot 7$) for all $j, k \\ge 0$."
      - name: "Prime numerator residue-class filter modulo 18"
        ref: "Prop. 17.x (prop:th-num-palindrome (iii))"
        theorems: ["p_prime_mod_18"]
        summary: "Proves that for every $n \\ge 10$, if $p_n(e)$ is prime then $n \\bmod 18 \\in \\{3, 4, 7, 9, 13, 15, 16\\}$—eliminating 11 of the 18 residue classes modulo 18 (the theorem where Lean caught my earlier draft's omission of 9 and 15)."

  - id: "crowding"
    title: "Crowding Out the Good"
    badge: "22 new theorems"
    file: "docs/papers/crowding/lean/Upgrades.lean"
    total: "358 theorems (346 distinct) across 18 files"
    paper_url: "/economics/crowding/paper/"
    paper_link_label: "Read the paper"
    intro:
      - "These 22 theorems formalize the new analytical results I added in the sixth and seventh versions of *Crowding Out the Good*, importing my earlier `Plateau.lean`, `Delay.lean`, and `Stability.lean` files."
    groups:
      - name: "First peak of a boom is strictly the highest"
        ref: "Corollary 5 (v6)"
        theorems: ["lyapunov_at_peak", "first_peak_strictly_highest"]
        summary: "Uses the Lyapunov function $V = 2b\\Phi(r) + acn^2$ from `Plateau.lean` to prove that at any peak ($N' = 0$) the potential reduces to $a c (N - N^*)^2$, so any later local maximum is strictly lower than the first peak."
      - name: "Fate 2 Hopf onset period bounds"
        ref: "Proposition 5 remark (v7)"
        theorems: ["arccos_neg_inv_gt_half_pi", "arccos_neg_inv_lt_pi", "hopf_period_bounds"]
        summary: "Proves that for every feedback gain $G > 1$, the critical period $T_c = 2\\pi / (b\\sqrt{G^2 - 1})$ at the Fate 2 delay-induced Hopf bifurcation satisfies $2\\tau_c < T_c < 4\\tau_c$."
      - name: "Supercritical Hopf bifurcation at the even mix"
        ref: "Proposition 14 (v6)"
        theorems: ["hopf_N1_neg", "hopf_first_lyapunov_neg"]
        summary: "Proves that the numerator $N_1$ and the full first Lyapunov coefficient $\\ell_1$ at the even-mix Hopf boundary are strictly negative for all positive parameters, confirming the bifurcation is always supercritical."
      - name: "Asymmetric settled-state stability and pre-fold window"
        ref: "Subsection 4.5 (v7)"
        theorems: ["settled_charpoly_expand", "settled_prefold_unstable", "settled_speed_independent_stable"]
        summary: "Expands the 3D characteristic polynomial at an asymmetric settled state, proves the exact Routh–Hurwitz Hopf boundary for the narrow pre-fold oscillation window, and proves speed-independent stability whenever $D > 0$ and $\\alpha \\le 1$."
      - name: "Hump-shaped quality with network effects"
        ref: "Subsection 4.6 (v7)"
        theorems: ["hump_roots_satisfy_quad", "hump_freestanding", "hump_critical_mass_pos", "hump_effective_gain", "hump_jacobian_dets", "hump_delay_independent_iff"]
        summary: "Proves the equilibrium quadratic, freestanding vs. critical-mass regimes ($N_- > 0$ vs. $N_+ > N_-$), the effective crowding gain $G_{\\mathrm{eff}}$, the opposite Jacobian determinant signs at $N_-$ (saddle) and $N_+$ (stable node/focus), and the delay-independent stability criterion $G_{\\mathrm{eff}} < 1$."
      - name: "K-venue softmax Potts chase"
        ref: "Subsection 4.6 (v7)"
        theorems: ["potts_charpoly_expand", "potts_stable_iff"]
        summary: "Expands the $\\mathbb{Z}/K\\mathbb{Z}$ Fourier-mode characteristic polynomial of the symmetric $K$-venue chase and proves its exact Routh–Hurwitz stability threshold."
      - name: "Zero-pressure revival race (discrete-time core)"
        ref: "Theorem 11 (v6)"
        theorems: ["revival_gap_geom", "revival_eventually_neg"]
        summary: "Proves the geometric gap recurrence showing that when unwanted users clear more slowly than reputation updates ($b_L < a$), the reputation trajectory turns negative in finite time."
      - name: "Möbius continued-fraction golden-ratio bridge"
        ref: "Remark 18 (v6)"
        theorems: ["mobius_fixed_point_iff", "mobius_golden_unique"]
        summary: "Proves that $x \\mapsto 1/(1 + x)$ has a unique positive fixed point—the golden-ratio conjugate $(\\sqrt{5} - 1)/2$—anchoring the contrast between non-cooperative continued-fraction fixed points and cooperative tipping."

not_checked:
  heading: "What is still not checked in Lean"
  intro:
    - "I want to keep the boundary between machine-checked theorems, paper proofs, and numerical evidence completely clear:"
  items:
    - "In *The Rhythm of Numbers*: nothing about $\\pi$ (including the six new primes I found, where $q_{25332}$ is proved prime by an ECPP certificate rather than Lean, and the other five are probable primes), and none of the analytic correlation-matrix theorems (moments, two-sided tails, or the KMS ratio)."
    - "In *Crowding Out the Good*: the continuous-time ODE version of the local-trap / zero-pressure revival theorem, the full nonlinear normal-form reduction behind the supercritical Hopf formula, the published outside theorems behind Theorem 14 (ii) and (iv), and all numerical simulations."

reproduce:
  heading: "Check them yourself"
  intro:
    - "Both Lean projects live in the repository alongside the paper sources and are pinned to **Lean 4.36.0** and **Mathlib v4.36.0** (`lean-toolchain`, `lakefile.toml`, `lake-manifest.json`). With `elan` installed:"
  commands: |
    # 1. The Rhythm of Numbers (137 theorems, including EPalindrome.lean)
    cd docs/papers/rhythm-of-numbers/lean
    lake exe cache get
    lake build

    # 2. Crowding Out the Good (358 theorems, including Upgrades.lean)
    cd docs/papers/crowding/lean
    lake exe cache get
    lake build
  axioms_note: "Both builds exit with code 0 and zero `sorry` warnings. Running `#print axioms` on the main theorems in `EPalindrome.lean` and `Upgrades.lean` reports only Lean's three standard axioms: `propext`, `Classical.choice`, and `Quot.sound`."

notes:
  - "This site is a one-person project. I write the papers, run the computations, and check the Lean proofs myself, and I list clearly what has been machine-checked and what has not."
  - "All 47 new theorems were formalized and verified on 27 December 2026 using `leanprover/lean4:v4.36.0` and Mathlib `v4.36.0`."
---
