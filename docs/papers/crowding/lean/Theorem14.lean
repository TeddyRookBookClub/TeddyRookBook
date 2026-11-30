/-
Crowding Out the Good: Theorem 14 (ii) and (iii) assembled.

This file joins `Chase.lean` (on a cycle both groups keep changing venue) to `ChaseConditions.lean` (every
solution ends up in the box; the trapped case; the statement taken from outside). The result,
`chase_theorem`: given the outside theorem, every solution of the chase equations, from any start, either
tends to the resting point or approaches a cycle on which insiders, the followers' belief and the followers
each take both signs.

`OutsideTheorem` is the one unproved ingredient. It is a hypothesis of the theorem, not an axiom.

The last part of the file ties that hypothesis down. `OutsideConditions` lists what the published theorem asks
of a system; `outside_conditions` proves that the chase equations meet every item on the list under the
paper's assumptions; and `chase_theorem_checked` then needs only the implication "if the conditions hold, the
conclusion holds", which is the published theorem itself.

Unlike the other files this one imports its neighbours, so it is checked with the project in this folder:
    lake build
-/
import Chase
import ChaseConditions
import Stability

open Filter Topology

namespace Crowding

open Conditions

variable {a bI bF β βF κ γ T0 : ℝ} {x z y : ℝ → ℝ}

/-- **On every cycle both groups keep changing venue.** -/
theorem cycle_changes_venue (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β) (hβF : 0 < βF)
    (hκ : 0 < κ) (hγ : 0 < γ)
    (hΓ : ∀ m, 0 < m → m < 1 → κ * m - Real.artanh m / β < γ * Real.tanh (βF * m))
    {P : ℝ} {p q r : ℝ → ℝ} (hc : IsCycle a bI bF β βF κ γ P p q r) :
    ((∃ t, p t < 0) ∧ ∃ t, 0 < p t) ∧ ((∃ t, q t < 0) ∧ ∃ t, 0 < q t) ∧
      ((∃ t, r t < 0) ∧ ∃ t, 0 < r t) := by
  obtain ⟨hP, hsol, pp, pq, pr, hnot⟩ := hc
  exact chase_both_change_venue_tanh ha hbI hbF hβ hβF hκ hγ hP
    (fun t => (hsol (t - 1)).hx t (by linarith)) (fun t => (hsol (t - 1)).hz t (by linarith))
    (fun t => (hsol (t - 1)).hy t (by linarith)) pp pq pr hΓ hnot

/-- **Theorem 14 (ii) and (iii), given the outside theorem.** Suppose no settled state exists (`γ > Γ(m)` for
all `0 < m < 1`). Then every solution of the chase equations, from any start, either tends to the resting
point or approaches a cycle; and on that cycle insiders, the followers' belief and the followers each take
both signs. -/
theorem chase_theorem (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β) (hβF : 0 < βF)
    (hκ : 0 < κ) (hγ : 0 < γ)
    (hΓ : ∀ m, 0 < m → m < 1 → κ * m - Real.artanh m / β < γ * Real.tanh (βF * m))
    (hout : OutsideTheorem a bI bF β βF κ γ)
    (h : IsSolution a bI bF β βF κ γ T0 x z y) :
    (Tendsto x atTop (𝓝 0) ∧ Tendsto z atTop (𝓝 0) ∧ Tendsto y atTop (𝓝 0)) ∨
      ∃ P p q r, IsCycle a bI bF β βF κ γ P p q r ∧
        (∀ ε > 0, ∀ᶠ t in atTop, ∃ s, |x t - p s| < ε ∧ |z t - q s| < ε ∧ |y t - r s| < ε) ∧
        ((∃ t, p t < 0) ∧ ∃ t, 0 < p t) ∧ ((∃ t, q t < 0) ∧ ∃ t, 0 < q t) ∧
          ((∃ t, r t < 0) ∧ ∃ t, 0 < r t) := by
  -- from some time on the solution is in the box
  obtain ⟨c, hc1, hev⟩ := eventually_inside_box ha hbI hbF hβ hβF hκ hγ h
  obtain ⟨T1, hT1⟩ := eventually_atTop.mp hev
  have hT0 : T0 ≤ max T0 T1 := le_max_left _ _
  have hT1' : T1 ≤ max T0 T1 := le_max_right _ _
  have hsol : IsSolution a bI bF β βF κ γ (max T0 T1) x z y :=
    ⟨fun t ht => h.hx t (lt_of_le_of_lt hT0 ht), fun t ht => h.hz t (lt_of_le_of_lt hT0 ht),
      fun t ht => h.hy t (lt_of_le_of_lt hT0 ht)⟩
  have hbox : ∀ t, max T0 T1 < t → |x t| ≤ 1 ∧ |z t| ≤ 1 ∧ |y t| ≤ 1 := fun t ht => by
    obtain ⟨h1, h2, h3⟩ := hT1 t (le_of_lt (lt_of_le_of_lt hT1' ht))
    exact ⟨by linarith, by linarith, by linarith⟩
  rcases chase_dichotomy ha hbI hbF hβF hout hsol hbox with h0 | ⟨P, p, q, r, hcyc, happ⟩
  · exact Or.inl h0
  · exact Or.inr ⟨P, p, q, r, hcyc, happ, cycle_changes_venue ha hbI hbF hβ hβF hκ hγ hΓ hcyc⟩

/-! ## The outside theorem with its conditions -/

/-- What the two outside theorems ask of a three-dimensional system, written out for the chase equations:
the theorem of Katz, Giordano and Margaliot (smoothness, the sign pattern, an invariant box, one resting point,
a negative determinant there, instability) and that of Zhu and Smith (the same sign pattern read with `z`
replaced by `-z`, analyticity, and that solutions end up in a bounded set). The six-octant fact is not asked
by either theorem; the first one proves it, and it is listed because it is proved here directly. -/
structure OutsideConditions (a bI bF β βF κ γ : ℝ) : Prop where
  /-- The equations are smooth (twice continuously differentiable is what is asked). -/
  smooth : ContDiff ℝ 2 (fun p : ℝ × ℝ × ℝ =>
    (fx bI β κ γ p.1 p.2.2, fz a p.1 p.2.1, fy bF βF p.2.1 p.2.2))
  /-- The equations are analytic (asked by the second outside theorem, of Zhu and Smith). -/
  analytic : ∀ p : ℝ × ℝ × ℝ, AnalyticAt ℝ (fun p : ℝ × ℝ × ℝ =>
    (fx bI β κ γ p.1 p.2.2, fz a p.1 p.2.1, fy bF βF p.2.1 p.2.2)) p
  /-- Every solution ends up strictly inside the box (also asked by the second theorem). -/
  dissipative : ∀ (T0 : ℝ) (x z y : ℝ → ℝ), IsSolution a bI bF β βF κ γ T0 x z y →
    ∃ c, c < 1 ∧ ∀ᶠ t in atTop, |x t| ≤ c ∧ |z t| ≤ c ∧ |y t| ≤ c
  /-- The sign pattern of the Jacobian, at every point. -/
  sign : ∀ x z y : ℝ, -(bI * β * γ * (1 - Real.tanh (β * (κ * x - γ * y)) ^ 2)) < 0 ∧ 0 < a ∧
    0 < bF * βF * (1 - Real.tanh (βF * z) ^ 2)
  /-- A solution outside both `O⁺` and `O⁻` at one moment is outside both ever after. -/
  octants : ∀ (T0 : ℝ) (x z y : ℝ → ℝ), IsSolution a bI bF β βF κ γ T0 x z y → ∀ t0, T0 < t0 →
    ¬(0 ≤ x t0 ∧ z t0 ≤ 0 ∧ 0 ≤ y t0) → ¬(x t0 ≤ 0 ∧ 0 ≤ z t0 ∧ y t0 ≤ 0) →
    ∀ t, t0 ≤ t → ¬(0 ≤ x t ∧ z t ≤ 0 ∧ 0 ≤ y t) ∧ ¬(x t ≤ 0 ∧ 0 ≤ z t ∧ y t ≤ 0)
  /-- The box is invariant. -/
  box : ∀ (T0 : ℝ) (x z y : ℝ → ℝ), IsSolution a bI bF β βF κ γ T0 x z y → ∀ t0, T0 < t0 →
    |x t0| ≤ 1 → |z t0| ≤ 1 → |y t0| ≤ 1 → ∀ t, t0 ≤ t → |x t| ≤ 1 ∧ |z t| ≤ 1 ∧ |y t| ≤ 1
  /-- The even mix is the only resting point. -/
  rest : ∀ x z y : ℝ, fx bI β κ γ x y = 0 ∧ fz a x z = 0 ∧ fy bF βF z y = 0 → x = 0 ∧ z = 0 ∧ y = 0
  /-- The determinant of the Jacobian at the even mix is negative. -/
  det : Matrix.det !![bI * (β * κ - 1), 0, -(bI * β * γ); a, -a, 0; 0, bF * βF, -bF] < 0
  /-- The even mix is unstable: the characteristic polynomial there has a root with positive real part. -/
  unstable : ∃ w : ℂ, cubicC (a + bF - bI * (β * κ - 1)) (a * bF - bI * (β * κ - 1) * (a + bF))
    (a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF) w = 0 ∧ 0 < w.re

/-- **The chase equations meet every condition**, under the assumptions of Theorem 14: no settled state
(`γ > Γ(m)` for all `0 < m < 1`), `γ > γ0`, and an unstable even mix in the sense of Proposition 13 (with
`A = bI (βκ - 1)`: either `A ≥ a bF / (a + bF)`, or `γ > γ_mix`). -/
theorem outside_conditions (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β) (hβF : 0 < βF)
    (hκ : 0 < κ) (hγ : 0 < γ)
    (hΓ : ∀ m, 0 < m → m < 1 → κ * m - Real.artanh m / β < γ * Real.tanh (βF * m))
    (hγ0 : (β * κ - 1) / (β * βF) < γ)
    (hmix : a * bF ≤ bI * (β * κ - 1) * (a + bF) ∨
      (a + bF - bI * (β * κ - 1)) * (a * bF - bI * (β * κ - 1) * (a + bF))
        < a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF) :
    OutsideConditions a bI bF β βF κ γ where
  smooth := contDiff_field a bI bF β βF κ γ
  analytic := analyticAt_field a bI bF β βF κ γ
  dissipative := fun _ _ _ _ h => eventually_inside_box ha hbI hbF hβ hβF hκ hγ h
  sign := fun x z y => sign_pattern ha hbI hbF hβ hβF hγ κ x z y
  octants := fun _ _ _ _ h _ ht0 hp hm =>
    six_octants_invariant ha hbI hbF hβ hβF hκ hγ h ht0 hp hm
  box := fun _ _ _ _ h _ ht0 hx hz hy => box_invariant ha hbI hbF h ht0 hx hz hy
  rest := fun _ _ _ h => rest_unique ha hbI hbF hβ hγ hΓ h
  det := (det_at_origin_neg ha hbI hbF hβ hβF).mpr hγ0
  unstable := by
    have h0 : 0 < a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF := by
      rw [mix_constant_term hβ hβF]
      have : 0 < γ - (β * κ - 1) / (β * βF) := by linarith
      positivity
    obtain ⟨_, _, _, _, hw⟩ := mix_unstable_roots h0 hmix
    exact hw

/-- **Theorem 14 (ii) and (iii), with the conditions of the outside theorem checked.** The only thing assumed
is the published theorem itself, in the form "if a system meets the conditions, then a solution in the box
that at some moment has `x z > 0` approaches a cycle". -/
theorem chase_theorem_checked (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β) (hβF : 0 < βF)
    (hκ : 0 < κ) (hγ : 0 < γ)
    (hΓ : ∀ m, 0 < m → m < 1 → κ * m - Real.artanh m / β < γ * Real.tanh (βF * m))
    (hγ0 : (β * κ - 1) / (β * βF) < γ)
    (hmix : a * bF ≤ bI * (β * κ - 1) * (a + bF) ∨
      (a + bF - bI * (β * κ - 1)) * (a * bF - bI * (β * κ - 1) * (a + bF))
        < a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF)
    (hpublished : OutsideConditions a bI bF β βF κ γ → OutsideTheorem a bI bF β βF κ γ)
    (h : IsSolution a bI bF β βF κ γ T0 x z y) :
    (Tendsto x atTop (𝓝 0) ∧ Tendsto z atTop (𝓝 0) ∧ Tendsto y atTop (𝓝 0)) ∨
      ∃ P p q r, IsCycle a bI bF β βF κ γ P p q r ∧
        (∀ ε > 0, ∀ᶠ t in atTop, ∃ s, |x t - p s| < ε ∧ |z t - q s| < ε ∧ |y t - r s| < ε) ∧
        ((∃ t, p t < 0) ∧ ∃ t, 0 < p t) ∧ ((∃ t, q t < 0) ∧ ∃ t, 0 < q t) ∧
          ((∃ t, r t < 0) ∧ ∃ t, 0 < r t) :=
  chase_theorem ha hbI hbF hβ hβF hκ hγ hΓ
    (hpublished (outside_conditions ha hbI hbF hβ hβF hκ hγ hΓ hγ0 hmix)) h

end Crowding
