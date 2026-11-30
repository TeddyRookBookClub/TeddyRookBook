# Lean check of "Crowding Out the Good"

`Crowding.lean` states and proves, in Lean 4 with Mathlib, the algebraic step on which each numbered result of the paper turns.
Lean accepts a proof only if every step follows from the definitions, so these steps do not depend on anyone's arithmetic.

## What is checked

| Paper | In `Crowding.lean` |
|---|---|
| Proposition 1 (plateau) | `plateau_quality`, `plateau_crowd`, `plateau_locally_stable` |
| Propositions 2 and 3 (ringing, overshoot, ceiling) | `rings_iff`, `overshoot_rule`, `ceiling` |
| Proposition 4 (peak; quality dips when the overshoot exceeds 1/G) | `peak_amplitude_sq`, `equal_speeds_omega_sq`, `quality_at_peak`, `dip_iff` |
| Theorem 6 (gain rule) | `response_lipschitz`, `gain_rule_core`, `fixed_point_unique`, `plateau_fixed`, `gain_rule` |
| Propositions 5 and 7 (old news) | `no_crossing_below_one`, `secant_three`, `secant_four` |
| Proposition 9 (slow unwanted users) | `working_state_stable`, `working_state_stable'`, `slow_unwanted_unstable`, `safe_line_example` |
| Propositions 12 and 13 (the even mix) | `mix_charpoly`, `mix_charpoly_at`, `mix_real_root` (a real eigenvalue below both follower rates, by the intermediate value theorem), `mix_c0`, `c1_pos_imp_c2_pos`, `mix_stable_iff`, `gamma_mix_iff` |
| Theorem 14 (the chase), parts (i) and (iii) | `stable_direction`, `no_one_sided_cycle` |
| Proposition 16 (sharp switching) | `sharp_equal_speeds`, `sharp_monotone` |

## What is not checked

The file works with real numbers, not with differential equations. It does not formalize:

- that solutions exist, stay bounded, or have the upper and lower limits the gain rule starts from;
- the Routh-Hurwitz criterion (it checks that the paper's inequalities are the criterion's inequalities, not the criterion);
- the theorems on three-dimensional systems behind Theorem 14 (ii) and (iv), by Katz, Giordano and Margaliot and by Zhu and Smith. As far as we know these are not in Mathlib, and formalizing them would be a research project of its own;
- anything found by simulation: the regime map, the square-root law, the revival rule.

So this is a check of the algebra, not a formal proof of the paper.

## Running it

Lean 4.36.0 and Mathlib v4.36.0. From a Mathlib checkout (or any project that depends on Mathlib):

    lake env lean Crowding.lean

It prints nothing when every proof is accepted. All 33 theorems are accepted, with no `sorry`, and `#print axioms` reports only Lean's three standard axioms (`propext`, `Classical.choice`, `Quot.sound`) for each.
