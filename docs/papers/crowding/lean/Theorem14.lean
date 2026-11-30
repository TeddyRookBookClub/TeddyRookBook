/-
Crowding Out the Good: Theorem 14 (ii) and (iii) assembled.

This file joins `Chase.lean` (on a cycle both groups keep changing venue) to `ChaseConditions.lean` (every
solution ends up in the box; the trapped case; the statement taken from outside). The result,
`chase_theorem`: given the outside theorem, every solution of the chase equations, from any start, either
tends to the resting point or approaches a cycle on which insiders, the followers' belief and the followers
each take both signs.

`OutsideTheorem` is the one unproved ingredient. It is a hypothesis of the theorem, not an axiom.

Unlike the other files this one imports its neighbours, so it is checked with the project in this folder:
    lake build
-/
import Chase
import ChaseConditions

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

end Crowding
