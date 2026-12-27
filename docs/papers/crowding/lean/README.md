# Lean check of "Crowding Out the Good"

Eighteen files state and prove, in Lean 4 with Mathlib, parts of the paper.
Lean accepts a proof only if every step follows from the definitions, so these parts do not depend on anyone's arithmetic.

| File | What it proves | Theorems |
|---|---|---|
| `Crowding.lean` | The algebraic step on which each numbered result turns | 33 |
| `Plateau.lean` | Every path leads to the plateau (Proposition 1), and the ceiling of Proposition 3, from the equations of motion | 18 |
| `Overshoot.lean` | The overshoot rule (Proposition 3) and the peak (Proposition 4) from the equations of motion | 26 |
| `Dynamics.lean` | The gain rule (Theorem 6 (i)) from the equations of motion | 12 |
| `Stability.lean` | The stability rules for two and three equations (Routh-Hurwitz), and Propositions 2, 7 (three and four stages), 8, 9 and 13 | 34 |
| `Stages.lean` | Hands as well as age (Proposition 7) for any number of stages, as a statement about roots | 6 |
| `Delay.lean` | Old news (Proposition 5) at the level of the characteristic equation, in full | 7 |
| `Chase.lean` | On a chase both groups keep changing venue (Theorem 14 (iii)), from the equations of motion; the venue-time equation of Proposition 16, and that its cycle exists and is the only one | 25 |
| `ChaseConditions.lean` | A beginning on the outside theorems behind the chase: their conditions checked for the chase equations, uniqueness of solutions, the six octants that solutions never leave, the order of moves, the paper's own step in Theorem 14 (ii), and what is taken from outside stated exactly | 61 |
| `Theorem14.lean` | Theorem 14 (ii) and (iii) assembled from the two files above, given the one outside statement; and that statement's conditions, checked | 4 |
| `Existence.lean` | Solutions exist for all time: for any Lipschitz right-hand side, and so for the headcount and chase equations; for any number of stages of reputation; for the composition equations; and for the equation with delayed reputation, from every continuous history | 28 |
| `Linearization.lean` | The linearization theorem for three equations: the linear part decides whether a resting point of the equations is stable, except on the borderlines | 21 |
| `Instability.lean` | The even mix of the chase is stable or unstable as Proposition 13 says, for the equations themselves | 14 |
| `Stages3.lean` | Two stages of reputation (Proposition 7 with three lags): the plateau is stable below the line and unstable above it; with equal speeds the line is G = 8 | 8 |
| `Composition.lean` | The working channel of the composition model is stable or unstable as Proposition 9 says, for the equations themselves | 15 |
| `StagesN.lean` | Hands as well as age (Proposition 7) for any number of equal lags, for the equations themselves: stable if g cos(π/n) < 1, unstable if it is above 1 | 13 |
| `Advice.lean` | Section 7: many people doing the opposite of the news (Proposition 18), and good news marks a bad time (Proposition 17), from the equations of motion | 11 |
| `Upgrades.lean` | Sixth- and seventh-version upgrades: first peak strictly highest, Hopf onset period bounds, supercritical Hopf first Lyapunov coefficient, settled-state stability, hump-shaped quality, K-venue Potts chase, zero-pressure revival race, and the Möbius golden-ratio bridge | 22 |

That is 358 theorems, 346 of them distinct: a dozen tools (`lag_upper`, `barbalat` and the like) are repeated so that the first nine files can each be checked alone. The last nine import others.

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

## `Plateau.lean`: every path leads to the plateau

The headcount model with smooth reputation is `R' = a (q0 - c N - R)`, `N' = b (d (R - u0)⁺ - N)`.

- `plateau_global`: **every solution converges to the plateau `R* = u0 + (q0 - u0)/(1 + G)`, `N* = d (q0 - u0)/(1 + G)`, for all positive `a`, `b`, `c`, `d` and from every start.** This is Proposition 1 in full. The proof uses no Poincaré-Bendixson theorem.
- How: with `r = R - R*`, `n = N - N*` and `φ(r) = d (r + ρ)⁺ - d ρ`, the function `V = 2 b Φ(r) + a c n²` (`Φ` the integral of `φ`) has `V' = -2 a b φ(r) r - 2 a b c n² ≤ 0`. `deviations_tend_to_zero` turns that into convergence with Barbalat's lemma, used twice.
- Tools: `hasDerivAt_sq_pos_part` (the square of the positive part is differentiable), `phi_zero`, `abs_phi_sub_le`, `abs_phi_le`, `phi_mul_self_nonneg`, `Phi_nonneg`, `hasDerivAt_Phi_comp`, and copies of `lag_upper`, `lag_lower`, `lag_stays_le`, `lag_stays_ge`, `change_le_of_deriv_le`, `abs_change_le`, `barbalat`.
- `ceiling_dynamics`, `ceiling_eq`: a crowd that starts between `0` and `d (q0 - u0) = (1 + G) N*`, with reputation at most `q0`, never exceeds that ceiling.

## `Overshoot.lean`: the overshoot rule and the peak

A fresh start is `N(0) = 0`, `R(0) = q0`.

- `overshoot_iff`: **from a fresh start the crowd rises above its long-run level `N*` at some time if and only if `(a - b)² < 4 a b G` (the approach rings) or `a < b (1 + 2 G)`.** This is the first part of Proposition 3, in full. (`overshoot_rule` in `Crowding.lean` shows that the condition is the same as "rings, or `b > a`".)
- How: with `r = R - R*`, `n = N - N*`, the equations are linear as long as `n ≤ 0`, because reputation then stays above its long-run level (`r_nonneg`, `n_linear`). With real roots `λ₂ ≤ λ₁`, the quantity `w = n' - λ₂ n` obeys `w' = λ₁ w` and keeps its sign, so `n e^{-λ₂ t}` rises without bound (`real_overshoot`) or never reaches zero (`real_no_overshoot`). With complex roots, `p sin ωt - m ω cos ωt` is constant (`m = n e^{σt}`, `p = m'`), which makes `n` positive by time `π/ω` (`complex_overshoot`).
- `overshoot_iff_deviations`: the same rule in the variables `r`, `n`.
- `first_peak_formula`: **let `t` be the first moment at which the crowd stops growing. Then the crowd is above `N*` and equals `N* (1 + √(G b / a) e^{-σ t})` with `σ = (a + b) / 2`.** This is the peak formula of Proposition 4, for ringing and non-ringing approaches alike.
- How: `regime_before_first_peak` shows that the equations are linear up to that moment. In the linear regime the energy `p² + (a b (1 + G) - σ²) m²` is constant (`m = n e^{σt}`, `p = m'`), and at a moment when the crowd is momentarily constant `p = σ m`, which gives `(N - N*)² = N*² (G b / a) e^{-(a+b) t}` (`peak_sq_deviations`, `peak_sq`, `peak_value`, `first_peak_value`). `first_peak_above` shows that the crowd is above `N*` there: if it were below, its growth rate would be rising through zero at that moment, which it cannot do after being positive.
- `first_peak_time`: **if the approach rings, that first moment is `t = θ / ω`**, with `ω = √(a b (1 + G) - σ²)` and `θ = arccos ((b - a) / (2 √(a b G)))`, an angle strictly between `0` and `π` whose tangent is `2ω / (b - a)`. How: in the linear regime two quantities are constant, `p sin ωt - m ω cos ωt` and `p cos ωt + m ω sin ωt`; solving them gives the growth rate as a positive multiple of `sin (θ - ωt)` (`growth_rate_ringing`, `angle_identity`, `first_peak_time_deviations`).
- `equal_speeds_peak`: with `a = b` the first peak comes at `π / (2 a √G)` and is `N* (1 + √G e^{-π/(2√G)})`, the closed form displayed in the paper.
- `first_peak_time_no_ring`: **if the approach does not ring, `(a - b)² > 4 a b G`, a first peak can exist only when `a + 2ν < b`, and then it is at `t = artanh (2ν / (b - a)) / ν`**, with `ν = √(σ² - a b (1 + G))`. How: the same two constants with `sinh` and `cosh` in place of `sin` and `cos` give the growth rate as a positive multiple of `ν cosh νt - (b - a)/2 · sinh νt` (`growth_rate_no_ring`, `peak_time_no_ring_deviations`).
- `first_peak_time_border`: on the borderline `(a - b)² = 4 a b G` a first peak can exist only when `a < b`, and it is at `t = 2 / (b - a)`, the limit of the formula above as `ν` goes to zero (`growth_rate_border`, `peak_time_border_deviations`). So the time of the peak is proved in every case.

## `Dynamics.lean`: the gain rule from the equations of motion

The crowd obeys `N' = b (d (R - u0)⁺ - N)`, quality is `Q = q0 - c N`, and reputation `R` is any fading-memory average of `Q`.

- `lag_upper`, `lag_lower`: a first-order lag follows its input. If `N' = b (u - N)` and `u` is eventually at most `M`, then `N` is eventually at most `M + ε`; and the mirror image.
- `FadingMemory Q R`: the paper's definition, with its two halves taken separately. An eventual upper bound on `Q` passes to `R`, up to any margin, and so does an eventual lower bound.
- `FadingMemory.refl`, `.delay`, `.stage`, `.trans`: reputation equal to quality, news delayed by an amount that may vary within a bound, one smoothing stage `R' = a (Q - R)`, and any chain of these, are all fading-memory averages.
- `loop_contracts`: one trip round the loop. If the crowd is eventually within `D` of the plateau, it is eventually within `G D + η`.
- `gain_rule_dynamics`: **if `G = c d < 1`, then `N(t)` converges to `d (q0 - u0) / (1 + G)`**, for every fading-memory average and every solution.
- `gain_rule_direct`, `gain_rule_delay`, `gain_rule_smooth`, `gain_rule_two_stages`: the cases named in the paper, stated with their own equations (no lag; a fixed delay of any length, the equation of Proposition 5; the model of Section 4.1; two stages at any speeds).

A solution here is a function that satisfies the equation at every time after some starting time. Its values before that time (the history, which matters when news is delayed) are arbitrary. The proof needs neither `N ≥ 0` nor a bounded history. Existence of solutions is the standard theorem and is not proved in the file. The general weighted average over the past, `R(t) = ∫ Q(t - s) dμ(s)`, is not among the cases proved to be fading-memory averages.

## `Stability.lean`: the stability rules for two and three equations

For a real cubic `λ³ + c2 λ² + c1 λ + c0`:

- `routh_hurwitz_cubic`: **every complex root has negative real part if and only if `c2 > 0`, `c0 > 0` and `c0 < c2 c1`.** Both directions are proved from scratch (`cubic_roots_left`, `cubic_coeffs_of_roots_left`), with `cubic_real_root`, `cubic_factor` and `quad_root` as tools.
- `cubic_unstable_of_not`: if the test fails, some root has zero or positive real part.
- `cubic_pos_root_of_neg`: if `c0 < 0` there is a positive real root.
- `cubic_boundary_pair`: on the boundary `c0 = c2 c1` there is a pair `± i √c1` on the imaginary axis.
- `cubic_one_stable_two_unstable`: if `c0 > 0` and the test fails strictly (`c2 ≤ 0`, or `c2 c1 < c0`), there is one negative real root, every other root has positive real part, and such a root exists.
- `composition_rest_iff`, `working_state_exists_iff`: Proposition 8. At rest, trust equals quality exactly when `m R² = F (1 - R)`; and if `h(R) = F(R)(1 - R)/R²` is continuous, vanishes at `R = 1` and has its largest value `m*` on `(0, 1)` at some point, then a working state exists for `m > 0` if and only if `m ≤ m*`. (That the largest value is attained is a hypothesis here.)
- `composition_charpoly`, `composition_partials`, `composition_cubic`: the characteristic polynomial of the composition channel, computed as a 3 by 3 determinant, is the cubic of Proposition 9.
- `composition_stable`, `composition_tipped`, `composition_slow_unwanted`, `composition_fast_unwanted`: Proposition 9 as statements about the roots, including both halves of its part (ii): unstable when unwanted users are slow enough, stable when they are fast enough.
- `mix_charpoly_det`, `mix_constant_term`, `mix_stable_roots`, `mix_unstable_roots`: the same for the even mix (Proposition 13), including its second half under the paper's exact condition (`A ≥ a bF / (a + bF)`, or `γ > γ_mix`).
- `three_stages_poly`, `three_stages_stable_iff`, `four_stages_stable_iff`: Proposition 7 for three and four equal stages. The roots of `(λ + b)ⁿ + G bⁿ` all have negative real part if and only if `G < 8` (n = 3) or `G < 4` (n = 4).
- `quad_roots_left_iff`, `quad_nonreal_iff`, `plateau_charpoly`, `plateau_roots_left`, `plateau_rings_iff`: the same test for two equations, and Proposition 2: at the plateau the roots are not real exactly when `(a - b)² < 4 a b G`.

## `Stages.lean`: any number of stages

With `n` equal first-order lags in the loop the characteristic polynomial is `(λ + b)ⁿ + G bⁿ`. Write `G = gⁿ` with `g > 0`.

- `stages_stable_iff`: **every root has negative real part if and only if `g cos(π / n) < 1`**, that is, `G < secⁿ(π / n)` when `n ≥ 3`. This is Proposition 7 for every `n`, at the level of roots.
- `stages_root`, `stages_root_re`: the root nearest the right half-plane, `b g e^{iπ/n} - b`, and its real part.
- `re_le_of_pow_eq`: any `w` with `wⁿ = -(g b)ⁿ` has real part at most `g b cos(π / n)`.
- `stages_one_two_always_stable`: with one or two stages no gain destabilizes the plateau.
- `stages_unstable_of_gain_gt_one`: **for every `G > 1` there is a number of stages for which some root has zero or positive real part.** Together with `delay_roots_left` and `gain_rule_dynamics` this is the sharpness of the gain threshold: below one nothing destabilizes the plateau, above one enough hands always do.

## `Delay.lean`: old news, at the level of the characteristic equation

With news late by a fixed delay `τ`, deviations from the plateau grow or die like `e^{λ t}` where `λ + b + b G e^{-λ τ} = 0`.

- `delay_roots_left`: **if `G < 1`, every root has negative real part, for every delay `τ ≥ 0`.**
- `critical_delay_root`: if `G > 1`, then at the delay `τc = arccos(-1/G) / (b √(G² - 1))` the number `i b √(G² - 1)` is a root. This is the critical delay and the frequency of Proposition 5.
- `critical_delay_pos`: that delay is positive.
- `delay_parts`, `delay_roots_left_below_critical`: **if `G > 1` and the delay is shorter than `τc`, every root still has negative real part.**
- `delay_of_parts`, `delay_unstable_above_critical`: **if `G > 1` and the delay is longer than `τc`, some root has positive real part.**

So Proposition 5 is proved in full as a statement about roots: below a gain of one no delay matters, and above it the critical delay is exactly `τc`.

## `Chase.lean`: both groups keep changing venue

The chase equations are `x' = bI (S (β (κ x - γ y)) - x)`, `z' = a (x - z)`, `y' = bF (T z - y)`. The results are proved for any strictly increasing `S` and `T` with `S 0 = T 0 = 0` that grow at most linearly, and then for the paper's `S = tanh`, `T = tanh(βF ·)`.

- `periodic_exists_min`, `deriv_zero_of_min`, `periodic_lag_ge`, `upcrossing`: tools. A continuous periodic function has a least value; the derivative vanishes there; a periodic lagged copy stays above any floor of its input; a function that goes from negative to positive crosses zero at a moment when its derivative is not negative.
- `zero_after_zero`, `rest_forever`: a periodic solution that touches the resting point is the resting point at all times.
- `insiders_cross`, `followers_cross`, `belief_negative`: the three steps of the paper's argument.
- `chase_both_change_venue`: **on every periodic solution other than the resting point, if no settled state exists, each of `x`, `z` and `y` takes both signs.**
- `sharp_venue_time`, `sharp_venue_time_unique`: for Proposition 16 with equal speeds, `T = (2 / r) artanh √(κ/γ)` is the one positive solution of `tanh²(r T / 2) = κ/γ`.
- `sharp_half_period`, `sharp_venue_equation`: **the general equation of Proposition 16, from the equations of a half-period.** Over a half-period `[0, T]` in which insiders stay in one venue, belief obeys `z' = a (1 - z)` and starts at minus its final value; followers drift one way before belief crosses zero and the other way after, starting at `-θ` and ending at `θ`. Then `θ = 1 - 2 e^{-bT} / (1 + e^{-bT}) · (2 / (1 + e^{-aT}))^{b/a}`. How: `(z - 1) e^{at}`, `(y + 1) e^{bt}` and `(y - 1) e^{bt}` are constant on their intervals (`const_of_deriv_zero_Icc`). `sharp_insiders_stay` shows that the followers' share stays below `θ` until the end of the half-period, so insiders have no reason to move earlier.
- `sharp_cycle_exists`: **the symmetric cycle of Proposition 16 exists.** For every `0 < θ < 1` and all positive speeds there are a half-period `T`, a moment `0 < t₁ < T`, a belief `z` and a followers' share `y` with all the properties above: `z' = a (1 - z)`, `z(T) = -z(0)`, `z` negative before `t₁` and positive after; `y' = b (-1 - y)` before `t₁` and `y' = b (1 - y)` after, `y(0) = -θ`, `y < θ` before `T` and `y(T) = θ`. How: the functions are written down explicitly, and the intermediate value theorem gives the `T` at which the followers arrive at `θ`.
- `sharp_rhs_strictAnti`, `sharp_half_period_unique`: **and it is the only one.** The right side of the venue-time equation is strictly decreasing in `T` (its logarithm has a negative derivative), so two half-periods of this kind with the same `θ` and the same speeds have the same length `T` and the same crossing time `t₁`.
- `tanh_strictMono`, `tanh_le_two_mul`, `abs_tanh_le`, `chase_both_change_venue_tanh`: the same for the paper's equations, with the condition `γ > Γ(m)` for all `0 < m < 1` written as `κ m - artanh m / β < γ tanh (βF m)`.

## `ChaseConditions.lean`: a beginning on the outside theorems

Parts (ii) and (iv) of Theorem 14 rest on two published theorems about three-dimensional systems. This file does not prove those theorems. It does four things.

1. It proves, for the chase equations, the conditions those theorems ask for:
   - `hasDerivAt_tanh`, `fx_dx`, `fx_dy`, `fz_dx`, `fy_dz`, `sign_pattern`: the partial derivatives and the sign pattern of the Jacobian (strongly 2-cooperative in the order `(x, z, y)`; competitive after `z ↦ -z`);
   - `contDiff_tanh`, `contDiff_field`, `analyticAt_tanh`, `analyticAt_field`: the equations are smooth, and analytic;
   - `rest_iff`, `settled_iff_Gamma`, `no_settled_pos`, `rest_unique`, `origin_rest`: the resting points, the formula `γ = Γ(x)` for settled states (Proposition 12), and that the even mix is the only resting point when `γ > Γ(m)` for all `0 < m < 1`;
   - `tanh_lipschitz`, `zero_of_abs_deriv_le`, `solution_unique`, `rest_isSolution`, `rest_not_reached`: two solutions that agree at one moment agree at every moment, so the resting point is not reached in finite time;
   - `IsSolution.neg`: the mirror image of a solution is a solution;
   - `box_invariant`, `eventually_inside_box`: the box `[-1, 1]³` is invariant, and every solution ends up strictly inside it;
   - `jacobian_at_origin`, `det_at_origin`, `det_at_origin_neg`: the Jacobian at the even mix, and that its determinant is negative exactly when `γ > γ0`.
   - `belief_stays_pos`, `followers_stay_neg`, `insiders_stay_neg`, `never_enters_Oplus`, `never_enters_Ominus`, `six_octants_invariant` (with the tools `tanh_nonpos`, `tanh_nonneg`, `pos_on_left_interval`): **the six octants are never left.** Split space into eight octants by the signs of `(x, z, y)`. A solution that is outside both `O⁺ = {x ≥ 0, z ≤ 0, y ≥ 0}` and its mirror image `O⁻` at one moment is outside both ever after. This is the first step of the published theorem, proved here directly for the chase equations.
   (That the even mix is unstable, with one negative root and two in the right half-plane, is `mix_unstable_roots` in `Stability.lean`.)
2. It proves the order of moves (`insiders_move_first`, `belief_moves_second`, `followers_move_last`, their three mirror images, and the tools `belief_stays_neg`, `followers_stay_pos`, `insiders_stay_pos`, `first_exit`, `nonneg_of_pos_before`): while `x`, `z` and `y` are all positive, the first to reach zero is `x`; with `x < 0` and `z, y > 0` it is `z`; with `x, z < 0` and `y > 0` it is `y`. So a lap of the chase always runs the same way round: insiders, then the followers' belief, then the followers.
3. It proves the paper's own step in part (ii), `trapped_tends_to_rest`: a solution in the box for which insiders and the followers' belief are never strictly on the same side (`x z ≤ 0` at all times) tends to the resting point. Tools: `lag_upper`, `lag_lower`, `lag_tendsto_zero`, `lag_stays_le`, `lag_stays_ge`, `change_le_of_deriv_le`, `abs_change_le`, and `barbalat` (if a function converges and its derivative changes at a bounded rate, the derivative tends to zero).
4. It states exactly what is taken from outside, as a definition `OutsideTheorem` (a solution in the box that at some moment has `x z > 0` approaches a cycle), and proves `chase_dichotomy`: **given that statement, every solution in the box either tends to the resting point or approaches a cycle.** `OutsideTheorem` is a definition, not a theorem. Nothing here proves it.

## `Theorem14.lean`: parts (ii) and (iii) assembled

- `cycle_changes_venue`: on every cycle, each of `x`, `z` and `y` takes both signs.
- `chase_theorem`: **given `OutsideTheorem`, and `γ > Γ(m)` for all `0 < m < 1`, every solution of the chase equations, from any start, either tends to the resting point or approaches a cycle on which insiders, the followers' belief and the followers each take both signs.** The outside theorem is a hypothesis of this statement, not an axiom.
- `OutsideConditions`: what the two published theorems ask of a system, written out for the chase equations. For the theorem of Katz, Giordano and Margaliot: smoothness, the sign pattern at every point, the invariant box, a single resting point, a negative determinant there, and a root with positive real part. For the theorem of Zhu and Smith, as it is quoted by Boros and Hofbauer: the same sign pattern (read with `z` replaced by `-z`), analyticity, and that every solution ends up in a bounded set. The list also includes the six-octant fact, which neither theorem asks for; the first proves it, and it is listed because it is proved here directly. One condition of the second theorem, that the pattern is irreducible, is not written as a separate item: it holds because the three entries in the sign pattern are never zero.
- `outside_conditions`: **the chase equations meet every item on this list** under the assumptions of Theorem 14.
- `chase_theorem_checked`: the same conclusion as `chase_theorem`, now assuming only the implication "if a system meets the conditions, then the conclusion holds". That implication is the published theorem itself.

## `Existence.lean`: solutions exist for all time

- `global_solution`: **if the right-hand side of `x' = v(x)` is Lipschitz, there is a solution through every point, defined for all real times.** Mathlib has the local theorem (Picard-Lindelöf). For a Lipschitz right-hand side with constant `K` the local solution lasts at least `1/(K+1)` from every start (`local_solution`), so a solution on `(-T, T)` can always be continued by a fixed amount at both ends (`extend_solution`, using uniqueness, `eqOn_of_solutions`, to see that the pieces agree where they overlap), and the solutions on larger and larger windows agree and fit together.
- `chase_solution_exists`, `chase_isSolution_exists`: **the chase equations have a solution for all time from every start**, for all values of the parameters.
- `headcount_solution_exists`, `direct_solution_exists`, `two_stage_solution_exists`: **so do the headcount equations**, and the two other versions used for the gain rule (no lag in reputation, and two stages of it).
- `stages_solution_exists`: **so do the equations with any number of stages of reputation**, with any speeds.
- `composition_solution_exists`: **the composition equations have a solution for all later time** from every start with `0 ≤ R ≤ 1`, `H > 0` and `L ≥ 0`, for any Lipschitz `F` with values in `[0, 1]`, any pressure `m ≥ 0` and all positive speeds; along it `H + L` stays positive. The right-hand side is not Lipschitz near `H + L = 0`, so the quotient is first made safe (`Qm`, `compField_lipschitz`): `H` is kept in a bounded range and the denominator is kept above a level `σ`. A solution of the safe equations stays where they agree with the true ones up to a time that grows as `σ` shrinks (`comp_region`), and the solutions for smaller and smaller `σ` agree where they overlap.
- `delay_solution_exists`, `delay_solution_exists_general`: **so does the equation with delayed reputation (Proposition 5), from every continuous history of the crowd up to time zero**, for every delay `τ > 0`. How: the method of steps (`delaySeq`). Each step solves `x' = b (G(previous step at t - τ) - x)` by the explicit formula with an integral; each step agrees with the one before up to time `nτ` (`delaySeq_succ_eq`), so the steps define one function.

## `Linearization.lean`: from the linear part to the equations, for three equations

The stability results of the paper are statements about the roots of the linear part at a resting point. The textbooks' linearization theorem turns them into statements about the equations. That theorem is not in Mathlib. This file proves it for systems whose linear part `J` satisfies a cubic equation, which covers every model of three equations. Let `X' = J X + g(X)` in any inner product space, with `g` of second order near the resting point (`‖g(X)‖ ≤ C‖X‖²` for `‖X‖ ≤ r`), and `J³ + c₂J² + c₁J + c₀ = 0`.

- `stable_of_cubic`: **if the Routh-Hurwitz test holds (`c₂ > 0`, `c₀ > 0`, `c₂c₁ > c₀`), every solution that starts near the resting point tends to it at an exponential rate**: `‖X(t)‖² ≤ A ‖X(0)‖² e^{-μt}`.
- `unstable_of_cubic`: **if `c₀ > 0` and the test fails strictly (`c₂ ≤ 0` or `c₂c₁ < c₀`), there is an `ε > 0` such that arbitrarily close to the resting point there are starting points from which every solution gets farther than `ε` away.**
- `unstable_of_cubic_neg`: **the same if `c₀ < 0`.**
- So for three equations the linear part decides, except on the borderlines `c₀ = 0` and `c₂c₁ = c₀`. The two unstable statements ask for a vector that no quadratic in `J` sends to zero, which only excludes degenerate linear parts.
- How: the cubic has a real root `l`, so `(J - l)(J² - τJ + Δ) = 0`. With `p = (J - l)X`, `u = Jp - hp` and `S = (J² - τJ + Δ)X`, a combination of `|u|² + α|p|²` and `|S|²` decays or grows at a fixed rate while the solution is in a small ball. The sign pattern is `+ +` when everything contracts (`stable_of_split`), `+ -` with one contracting direction and a repelling plane (`unstable_of_split`), and `- +` when the direction of `l > 0` expands fastest (`unstable_of_saddle`). A triple root is treated separately (`stable_of_triple`). A resting point from which every direction expands is treated by running time backwards and using the stable case (`repelling_of_cubic`), which is why the stable theorems are proved up to any horizon (`stable_of_cubic_on`). `decay_trap` shows that a solution that starts small enough never leaves the ball.

## `Instability.lean`: the even mix of the chase, for the equations themselves

- `abs_tanh_sub_le_sq`: `|tanh u - u| ≤ u²`, which makes the part of the chase equations beyond the linear part second order (`chaseRem_bound`). `chaseJac_cubic`: the Jacobian at the even mix satisfies its characteristic equation.
- `chase_rest_unstable`, `chase_solutions_leave`, `chase_even_mix_unstable`: **under the conditions of Proposition 13 (`γ > γ0`, and either `A ≥ a bF / (a + bF)` or `γ > γ_mix`), arbitrarily close to the even mix there are solutions that get farther than a fixed `ε` from it.** The solutions exist by `Existence.lean`.
- `chase_rest_stable`, `chase_even_mix_stable`: **if `A < a bF / (a + bF)` and `γ0 < γ < γ_mix`, every solution that starts near the even mix tends to it at an exponential rate.**
- `chase_even_mix_unstable_below`: **if `γ < γ0` the even mix is unstable too.** So Proposition 13 holds for the equations themselves in every case except the borderlines `γ = γ0` and `γ = γ_mix`.

## `Composition.lean`: the working channel (Proposition 9), for the equations themselves

The statements are in deviations `(ρ, η, λ) = (R - R*, H - H*, L - L*)` from a resting point with trust `R* > 0`. About `F` they assume only a second-order expansion at `R*`, `|F(R* + s) - F(R*) - F' s| ≤ C_F s²` for small `s`, which every twice continuously differentiable `F` has. `P = (1 - R*) R* F' / F(R*)` as in the paper.

- `quotient_remainder`, `compRem_bound`: the quotient `H / (H + L)` differs from its linear part by at most a constant times the square of the deviation. `compJac_cubic`, `rest_relations`, `comp_cubic_apply`: the linear part satisfies the cubic of Proposition 9.
- `composition_rest_stable`, `composition_stable_all_speeds`: **if `P ≤ 1`, every solution that starts near the working channel tends to it at an exponential rate, at all speeds** (part (i)); more generally whenever the Routh-Hurwitz test holds.
- `composition_unstable`, `composition_slow_unwanted_unstable`: **if `1 < P < 2 - R*` and the unwanted users are slow, `bL (a (2 - R*) + bH) ≤ a bH (P - 1)`, the working channel is unstable although the tipping point has not been reached** (part (ii)).
- `composition_fast_unwanted_stable`: **if `P < 2 - R*` and the unwanted users are fast, `bL (a + bH) ≥ a bH`, the working channel is stable** (the other half of part (ii)).
- `composition_tipped_unstable`: **if `P > 2 - R*` it is unstable at all speeds** (part (iii)).

## `StagesN.lean`: hands as well as age (Proposition 7) for any number of lags

With `k + 2` equal lags (`k + 1` stages of reputation and the crowd), gain `G = c d = g^{k+2}`, and `y` the deviations from the plateau.

- `stages_stable`: **if `g cos(π / (k + 2)) < 1`, every solution that starts near the plateau tends to it at an exponential rate**: `|y_l(t)| ≤ A (∑_j |y_j(0)|) e^{-μt}` for every coordinate.
- `stages_unstable`: **if `g cos(π / (k + 2)) > 1`, arbitrarily close to the plateau there are starting points from which every solution gets at least `ρ` away in some coordinate**, where `ρ` is the distance of the plateau's reputation above the alternative.
- How: for each root `ω` of `ω^{k+2} = -G`, the combination `∑ ω^j y_j` (with the last coordinate divided by `d`) obeys `η' = b (ω - 1) η` while the equations are linear (`mode_hasDerivAt`), so its size is exactly `e^{b (Re ω - 1) t}` times its starting size (`mode_norm`). One root with `Re ω > 1` gives instability. For stability every root has `Re ω ≤ g cos(π / (k + 2))` (`re_le_of_pow_eq` in `Stages.lean`), the coordinates are recovered from the `k + 2` modes by a finite Fourier inversion (`fourier_inv`), and `trap` shows that a solution that starts small enough stays where the equations are linear.
- This is Proposition 7 as a statement about solutions, for every number of lags. It needs no general linearization theorem, because the modes can be written down.

## `Stages3.lean`: two stages of reputation (Proposition 7 with three lags)

With reputation passing through two stages, `R₁' = a₁(q0 - cN - R₁)`, `R₂' = a₂(R₁ - R₂)`, `N' = b(d(R₂ - u0)⁺ - N)`, the equations are exactly linear near the plateau, so the theorems above apply with no remainder. The statements are in deviations from the plateau.

- `two_stage_stable`, `two_stage_unstable`: **the plateau is stable if `a₁a₂b(1 + G) < (a₁ + a₂ + b)(a₁a₂ + a₁b + a₂b)` and unstable if the inequality is reversed.**
- `two_stage_equal_speeds_stable`, `two_stage_equal_speeds_unstable`: **with equal speeds the line is `G = 8`**, the second case of Proposition 7.

### What a full formal proof of Theorem 14 would still need

As far as we know none of the following is in Mathlib, which is why this is a project of many sessions and not of one night.

- **The curve W** of part (i): the stable manifold theorem at a resting point with one negative and two positive directions.
- **Part (ii):** Theorem 1 of Katz, Giordano and Margaliot (2024). Behind it stand the theory of k-cooperative systems (how the number of sign changes of a vector behaves along the linearized flow), the Poincaré-Bendixson theorem for strongly 2-cooperative systems (Weiss and Margaliot, building on Sanchez), and behind that the classical Poincaré-Bendixson theorem in the plane, which itself rests on the Jordan curve theorem.
- **Part (iv):** the theorem of Zhu and Smith (1994) on three-dimensional competitive systems, which uses Hirsch's theory of competitive systems and, for "finitely many cycles", analyticity.

## What is not checked

- A linearization theorem beyond three equations in general, and the borderline cases. What still rests on the textbooks' theorem is the old-news rule as a statement about the delay equation when the gain is above 1 (below 1 it is proved, as part of the gain rule); the paper makes no stability claim about the settled states of the chase beyond simulation.
- The two outside theorems behind parts (ii) and (iv) of Theorem 14, and the stable manifold theorem behind part (i). See the list above.
- Anything found by simulation: the regime map, the square-root law, the revival rule.

So the paper's results proved from the equations of motion are: solutions exist, every path leads to the plateau, the overshoot rule, the height and time of the peak, the ceiling, the gain rule, the stability or instability of the even mix of the chase and of the working channel of the composition model, the stability line for any number of equal lags, the venue-changing step of the chase, and the cycle for sharp switching with its venue time. Beyond those, the stability tests for two and three equations are proved with the paper's propositions as statements about roots, the stages rule is proved for every number of stages, old news is settled at the level of its characteristic equation (stable for every delay when the gain is below one; above one, stable below the critical delay and unstable above it), the conditions of the outside theorems are checked, and the rest is checked at the level of its algebra. This is not yet a formal proof of the whole paper.

## Running it

This folder is a Lake project pinned to Lean 4.36.0 and Mathlib v4.36.0 (`lean-toolchain`, `lakefile.toml`, `lake-manifest.json`). With Lean installed (through `elan`):

    lake exe cache get
    lake build

## `Upgrades.lean`: sixth- and seventh-version results (22 theorems)

- **First peak strictly highest (`lyapunov_at_peak`, `first_peak_strictly_highest`)**: via the Lyapunov function $V = 2 b \Phi(r) + a c n^2$, any later local maximum of $N$ has strictly smaller height than the first peak.
- **Fate 2 Hopf onset period bounds (`arccos_neg_inv_gt_half_pi`, `arccos_neg_inv_lt_pi`, `hopf_period_bounds`)**: for $G > 1$, the critical period $T_c = 2\pi / (b\sqrt{G^2 - 1})$ satisfies $2\tau_c < T_c < 4\tau_c$.
- **Supercritical Hopf bifurcation (`hopf_N1_neg`, `hopf_first_lyapunov_neg`)**: the first Lyapunov coefficient at the even-mix Hopf boundary is strictly negative for all positive parameters.
- **Settled-state stability (`settled_charpoly_expand`, `settled_prefold_unstable`, `settled_speed_independent_stable`)**: exact characteristic polynomial expansion, pre-fold Routh–Hurwitz Hopf boundary, and speed-independent stability when $D > 0$ and $\alpha \le 1$.
- **Hump-shaped quality with network effects (`hump_roots_satisfy_quad`, `hump_freestanding`, `hump_critical_mass_pos`, `hump_effective_gain`, `hump_jacobian_dets`, `hump_delay_independent_iff`)**: equilibrium roots, critical mass $N_-$ vs. plateau $N_+$, effective crowding gain $G_{\mathrm{eff}}$, saddle vs. stable Jacobian determinants, and the delay-independent stability criterion $G_{\mathrm{eff}} < 1$.
- **K-venue Potts chase (`potts_charpoly_expand`, `potts_stable_iff`)**: Routh–Hurwitz stability threshold for the $\mathbb{Z}/K\mathbb{Z}$ Fourier modes of the symmetric $K$-venue chase.
- **Zero-pressure revival race (`revival_gap_geom`, `revival_eventually_neg`)**: discrete-time geometric gap formula showing $R(t)$ turns negative in finite time whenever $b_L < a$.
- **Möbius continued-fraction bridge (`mobius_fixed_point_iff`, `mobius_golden_unique`)**: uniqueness of the positive golden-ratio fixed point of $x \mapsto 1/(1 + x)$.

The first command fetches Mathlib already compiled; the second checks all eighteen files. It reports success and no errors when every proof is accepted.

The first nine files in the table also stand alone. From any project that depends on Mathlib v4.36.0:

    lake env lean Plateau.lean

prints nothing when every proof in that file is accepted. The last nine files in the table import other files, so they need the project.

All 358 theorems are accepted, with no `sorry`, and `#print axioms` reports only Lean's three standard axioms (`propext`, `Classical.choice`, `Quot.sound`) for each.
