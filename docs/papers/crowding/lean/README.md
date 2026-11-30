# Lean check of "Crowding Out the Good"

Four files state and prove, in Lean 4 with Mathlib, parts of the paper.
Lean accepts a proof only if every step follows from the definitions, so these parts do not depend on anyone's arithmetic.

| File | What it proves | Theorems |
|---|---|---|
| `Crowding.lean` | The algebraic step on which each numbered result turns | 33 |
| `Dynamics.lean` | The gain rule (Theorem 6 (i)) from the equations of motion | 12 |
| `Stability.lean` | The stability rule for three equations (the Routh-Hurwitz test), and Propositions 9 and 13 as statements about roots | 23 |
| `Chase.lean` | On a chase both groups keep changing venue (Theorem 14 (iii)), from the equations of motion | 16 |

## `Crowding.lean`: the algebra

| Paper | Theorems |
|---|---|
| Proposition 1 (plateau) | `plateau_quality`, `plateau_crowd`, `plateau_locally_stable` |
| Propositions 2 and 3 (ringing, overshoot, ceiling) | `rings_iff`, `overshoot_rule`, `ceiling` |
| Proposition 4 (peak; quality dips when the overshoot exceeds 1/G) | `peak_amplitude_sq`, `equal_speeds_omega_sq`, `quality_at_peak`, `dip_iff` |
| Theorem 6 (gain rule) | `response_lipschitz`, `gain_rule_core`, `fixed_point_unique`, `plateau_fixed`, `gain_rule` |
| Propositions 5 and 7 (old news) | `no_crossing_below_one`, `secant_three`, `secant_four` |
| Proposition 9 (slow unwanted users) | `working_state_stable`, `working_state_stable'`, `slow_unwanted_unstable`, `safe_line_example` |
| Propositions 12 and 13 (the even mix) | `mix_charpoly`, `mix_charpoly_at`, `mix_real_root`, `mix_c0`, `c1_pos_imp_c2_pos`, `mix_stable_iff`, `gamma_mix_iff` |
| Theorem 14 (the chase), parts (i) and (iii) | `stable_direction`, `no_one_sided_cycle` |
| Proposition 16 (sharp switching) | `sharp_equal_speeds`, `sharp_monotone` |

## `Dynamics.lean`: the gain rule from the equations of motion

The crowd obeys `N' = b (d (R - u0)⁺ - N)`, quality is `Q = q0 - c N`, and reputation `R` is any fading-memory average of `Q`.

- `lag_upper`, `lag_lower`: a first-order lag follows its input. If `N' = b (u - N)` and `u` is eventually at most `M`, then `N` is eventually at most `M + ε`; and the mirror image.
- `FadingMemory Q R`: the definition used in the paper. Eventual bounds on `Q` pass to `R`, up to any margin.
- `FadingMemory.refl`, `.delay`, `.stage`, `.trans`: reputation equal to quality, news delayed by an amount that may vary within a bound, one smoothing stage `R' = a (Q - R)`, and any chain of these, are all fading-memory averages.
- `loop_contracts`: one trip round the loop. If the crowd is eventually within `D` of the plateau, it is eventually within `G D + η`.
- `gain_rule_dynamics`: **if `G = c d < 1`, then `N(t)` converges to `d (q0 - u0) / (1 + G)`**, for every fading-memory average and every solution.
- `gain_rule_direct`, `gain_rule_delay`, `gain_rule_smooth`, `gain_rule_two_stages`: the cases named in the paper, stated with their own equations (no lag; a fixed delay of any length, the equation of Proposition 5; the model of Section 4.1; two stages at any speeds).

A solution here is a function that satisfies the equation at every time after some starting time. Its values before that time (the history, which matters when news is delayed) are arbitrary. The proof needs neither `N ≥ 0` nor a bounded history. Existence of solutions is the standard theorem and is not proved in the file. The general weighted average over the past, `R(t) = ∫ Q(t - s) dμ(s)`, is not among the cases proved to be fading-memory averages.

## `Stability.lean`: the stability rule for three equations

For a real cubic `λ³ + c2 λ² + c1 λ + c0`:

- `routh_hurwitz_cubic`: **every complex root has negative real part if and only if `c2 > 0`, `c0 > 0` and `c0 < c2 c1`.** Both directions are proved from scratch (`cubic_roots_left`, `cubic_coeffs_of_roots_left`), with `cubic_real_root`, `cubic_factor` and `quad_root` as tools.
- `cubic_unstable_of_not`: if the test fails, some root has zero or positive real part.
- `cubic_pos_root_of_neg`: if `c0 < 0` there is a positive real root.
- `cubic_boundary_pair`: on the boundary `c0 = c2 c1` there is a pair `± i √c1` on the imaginary axis.
- `cubic_one_stable_two_unstable`: if `c0 > 0` and `c2 c1 < c0`, there is one negative real root and every other root has positive real part.
- `composition_charpoly`, `composition_partials`, `composition_cubic`: the characteristic polynomial of the composition channel, computed as a 3 by 3 determinant, is the cubic of Proposition 9.
- `composition_stable`, `composition_tipped`, `composition_slow_unwanted`: Proposition 9 as statements about the roots.
- `mix_charpoly_det`, `mix_constant_term`, `mix_stable_roots`, `mix_unstable_roots`: the same for the even mix (Proposition 13), including its second half.

## `Chase.lean`: both groups keep changing venue

The chase equations are `x' = bI (S (β (κ x - γ y)) - x)`, `z' = a (x - z)`, `y' = bF (T z - y)`. The results are proved for any strictly increasing `S` and `T` with `S 0 = T 0 = 0` that grow at most linearly, and then for the paper's `S = tanh`, `T = tanh(βF ·)`.

- `periodic_exists_min`, `deriv_zero_of_min`, `periodic_lag_ge`, `upcrossing`: tools. A continuous periodic function has a least value; the derivative vanishes there; a periodic lagged copy stays above any floor of its input; a function that goes from negative to positive crosses zero at a moment when its derivative is not negative.
- `zero_after_zero`, `rest_forever`: a periodic solution that touches the resting point is the resting point at all times.
- `insiders_cross`, `followers_cross`, `belief_negative`: the three steps of the paper's argument.
- `chase_both_change_venue`: **on every periodic solution other than the resting point, if no settled state exists, each of `x`, `z` and `y` takes both signs.**
- `tanh_strictMono`, `tanh_le_two_mul`, `abs_tanh_le`, `chase_both_change_venue_tanh`: the same for the paper's equations, with the condition `γ > Γ(m)` for all `0 < m < 1` written as `κ m - artanh m / β < γ tanh (βF m)`.

## What is not checked

- That solutions of the equations exist. (Standard, and in Mathlib for equations without delay, but not connected to these files.)
- That the roots of the characteristic polynomial decide the stability of the full equations near a resting point (the linearization theorem).
- That a periodic solution of the chase exists and attracts the others: parts (ii) and (iv) of Theorem 14 rest on theorems about three-dimensional systems by Katz, Giordano and Margaliot and by Zhu and Smith. As far as we know these are not in Mathlib.
- The other numbered results (for example the peak formula and the critical delay) beyond their algebra.
- Anything found by simulation: the regime map, the square-root law, the revival rule.

So three of the paper's results are now proved from the equations of motion (the gain rule, the three-equation stability rule, and the venue-changing step of the chase), and the rest is checked at the level of its algebra. This is not yet a formal proof of the whole paper.

## Running it

Lean 4.36.0 and Mathlib v4.36.0. From a Mathlib checkout (or any project that depends on Mathlib):

    lake env lean Crowding.lean
    lake env lean Dynamics.lean
    lake env lean Stability.lean
    lake env lean Chase.lean

Each prints nothing when every proof is accepted. All 84 theorems are accepted, with no `sorry`, and `#print axioms` reports only Lean's three standard axioms (`propext`, `Classical.choice`, `Quot.sound`) for each.
