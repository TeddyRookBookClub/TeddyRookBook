# Lean check of "Crowding Out the Good"

Six files state and prove, in Lean 4 with Mathlib, parts of the paper.
Lean accepts a proof only if every step follows from the definitions, so these parts do not depend on anyone's arithmetic.

| File | What it proves | Theorems |
|---|---|---|
| `Crowding.lean` | The algebraic step on which each numbered result turns | 33 |
| `Dynamics.lean` | The gain rule (Theorem 6 (i)) from the equations of motion | 12 |
| `Stability.lean` | The stability rule for three equations (the Routh-Hurwitz test), and Propositions 7 (three stages), 9 and 13 as statements about roots | 25 |
| `Chase.lean` | On a chase both groups keep changing venue (Theorem 14 (iii)), from the equations of motion | 16 |
| `Delay.lean` | Old news (Proposition 5) at the level of the characteristic equation | 3 |
| `ChaseConditions.lean` | A beginning on the outside theorems behind the chase: their conditions checked for the chase equations, the paper's own step in Theorem 14 (ii), and what is taken from outside stated exactly | 31 |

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

## `Delay.lean`: old news, at the level of the characteristic equation

With news late by a fixed delay `τ`, deviations from the plateau grow or die like `e^{λ t}` where `λ + b + b G e^{-λ τ} = 0`.

- `delay_roots_left`: **if `G < 1`, every root has negative real part, for every delay `τ ≥ 0`.**
- `critical_delay_root`: if `G > 1`, then at the delay `τc = arccos(-1/G) / (b √(G² - 1))` the number `i b √(G² - 1)` is a root. This is the critical delay and the frequency of Proposition 5.
- `critical_delay_pos`: that delay is positive.

Not proved: that for `G > 1` the plateau is stable below `τc` and unstable above it.

## `ChaseConditions.lean`: a beginning on the outside theorems

Parts (ii) and (iv) of Theorem 14 rest on two published theorems about three-dimensional systems. This file does not prove those theorems. It does three things.

1. It proves, for the chase equations, the conditions those theorems ask for:
   - `hasDerivAt_tanh`, `fx_dx`, `fx_dy`, `fz_dx`, `fy_dz`, `sign_pattern`: the partial derivatives and the sign pattern of the Jacobian (strongly 2-cooperative in the order `(x, z, y)`; competitive after `z ↦ -z`);
   - `rest_iff`, `no_settled_pos`, `rest_unique`, `origin_rest`: the resting points, and that the even mix is the only one when `γ > Γ(m)` for all `0 < m < 1`;
   - `IsSolution.neg`: the mirror image of a solution is a solution;
   - `box_invariant`, `eventually_inside_box`: the box `[-1, 1]³` is invariant, and every solution ends up strictly inside it;
   - `jacobian_at_origin`, `det_at_origin`, `det_at_origin_neg`: the Jacobian at the even mix, and that its determinant is negative exactly when `γ > γ0`.
   (That the even mix is unstable, with one negative root and two in the right half-plane, is `mix_unstable_roots` in `Stability.lean`.)
2. It proves the paper's own step in part (ii), `trapped_tends_to_rest`: a solution in the box for which insiders and the followers' belief are never strictly on the same side (`x z ≤ 0` at all times) tends to the resting point. Tools: `lag_upper`, `lag_lower`, `lag_tendsto_zero`, `lag_stays_le`, `lag_stays_ge`, `change_le_of_deriv_le`, `abs_change_le`, and `barbalat` (if a function converges and its derivative changes at a bounded rate, the derivative tends to zero).
3. It states exactly what is taken from outside, as a definition `OutsideTheorem` (a solution in the box that at some moment has `x z > 0` approaches a cycle), and proves `chase_dichotomy`: **given that statement, every solution in the box either tends to the resting point or approaches a cycle.** `OutsideTheorem` is a definition, not a theorem. Nothing here proves it.

### What a full formal proof of Theorem 14 would still need

As far as we know none of the following is in Mathlib, which is why this is a project of many sessions and not of one night.

- **A flow.** Solutions of the chase equations exist for all time and are unique. Mathlib has the local existence theorem and Gronwall's inequality; they would have to be connected to these equations and extended to all time. (`rest_forever` in `Chase.lean` is the one case of uniqueness proved so far.)
- **The curve W** of part (i): the stable manifold theorem at a resting point with one negative and two positive directions.
- **Part (ii):** Theorem 1 of Katz, Giordano and Margaliot (2024). Behind it stand the theory of k-cooperative systems (how the number of sign changes of a vector behaves along the linearized flow), the Poincaré-Bendixson theorem for strongly 2-cooperative systems (Weiss and Margaliot, building on Sanchez), and behind that the classical Poincaré-Bendixson theorem in the plane, which itself rests on the Jordan curve theorem.
- **Part (iv):** the theorem of Zhu and Smith (1994) on three-dimensional competitive systems, which uses Hirsch's theory of competitive systems and, for "finitely many cycles", analyticity.
- **The linearization theorem**, to pass from the roots computed in `Stability.lean` to the behaviour of the full equations near a resting point.

## `Chase.lean`: both groups keep changing venue

The chase equations are `x' = bI (S (β (κ x - γ y)) - x)`, `z' = a (x - z)`, `y' = bF (T z - y)`. The results are proved for any strictly increasing `S` and `T` with `S 0 = T 0 = 0` that grow at most linearly, and then for the paper's `S = tanh`, `T = tanh(βF ·)`.

- `periodic_exists_min`, `deriv_zero_of_min`, `periodic_lag_ge`, `upcrossing`: tools. A continuous periodic function has a least value; the derivative vanishes there; a periodic lagged copy stays above any floor of its input; a function that goes from negative to positive crosses zero at a moment when its derivative is not negative.
- `zero_after_zero`, `rest_forever`: a periodic solution that touches the resting point is the resting point at all times.
- `insiders_cross`, `followers_cross`, `belief_negative`: the three steps of the paper's argument.
- `chase_both_change_venue`: **on every periodic solution other than the resting point, if no settled state exists, each of `x`, `z` and `y` takes both signs.**
- `tanh_strictMono`, `tanh_le_two_mul`, `abs_tanh_le`, `chase_both_change_venue_tanh`: the same for the paper's equations, with the condition `γ > Γ(m)` for all `0 < m < 1` written as `κ m - artanh m / β < γ tanh (βF m)`.

## What is not checked

- That solutions of the equations exist.
- That the roots of the characteristic polynomial decide the stability of the full equations near a resting point (the linearization theorem).
- The two outside theorems behind parts (ii) and (iv) of Theorem 14, and the stable manifold theorem behind part (i). See the list above.
- The other numbered results (for example the peak formula) beyond their algebra.
- Anything found by simulation: the regime map, the square-root law, the revival rule.

So three of the paper's results are proved from the equations of motion (the gain rule, the three-equation stability rule, and the venue-changing step of the chase), two more are proved at the level of their characteristic equations (old news with a delay, and three stages), the conditions of the outside theorems are checked, and the rest is checked at the level of its algebra. This is not yet a formal proof of the whole paper.

## Running it

Lean 4.36.0 and Mathlib v4.36.0. From a Mathlib checkout (or any project that depends on Mathlib):

    lake env lean Crowding.lean
    lake env lean Dynamics.lean
    lake env lean Stability.lean
    lake env lean Chase.lean
    lake env lean Delay.lean
    lake env lean ChaseConditions.lean

Each prints nothing when every proof is accepted. All 120 theorems are accepted, with no `sorry`, and `#print axioms` reports only Lean's three standard axioms (`propext`, `Classical.choice`, `Quot.sound`) for each.
