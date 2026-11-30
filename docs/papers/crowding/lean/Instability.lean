/-
Crowding Out the Good: the even mix of the chase is unstable, proved for the equations themselves.

Proposition 13 says when the linear part of the chase equations at the even mix has roots with positive real
part. The textbooks' linearization theorem then says the even mix is unstable. That theorem is not in Mathlib,
so this file proves the case needed directly.

`unstable_of_split` is the general statement. Let X' = J X + g(X) with g of second order. Suppose the linear part
satisfies (J - l)(J² - τJ + Δ) = 0 with l < 0, τ > 0, Δ > 0: one direction contracts at rate l, and on the
complementary plane the linear part has positive trace τ and positive determinant Δ. Then the resting point is
unstable. How: with p = (J - l)X, u = Jp - hp and S = (J² - τJ + Δ)X, the function
    V = |u|² + α|p|² - |S|²        (α = Δ - h(τ - h) > 0)
grows at least at the rate μV while the solution stays in a small ball, and it starts positive on the plane, so
the solution cannot stay in the ball.

`chase_rest_unstable` applies it to the chase: if c₀ > 0 and the stability test fails strictly, the even mix is
unstable. `chase_solutions_leave` adds that the solutions exist (from `Existence.lean`), and
`chase_even_mix_unstable` states the result under the conditions of Proposition 13.

Checked with Lean 4.36.0 and Mathlib v4.36.0:   lake build Instability
-/
import Mathlib.Analysis.InnerProductSpace.Calculus
import Mathlib.Analysis.InnerProductSpace.PiL2
import Mathlib.Analysis.CStarAlgebra.Matrix
import Mathlib.Analysis.SpecialFunctions.ExpDeriv
import Mathlib.Analysis.Calculus.Deriv.MeanValue
import Mathlib.Topology.Order.Compact
import Mathlib.Tactic.Module
import Mathlib.Tactic.LinearCombination
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Ring
import Mathlib.Tactic.FinCases
import Mathlib.Analysis.Calculus.Deriv.Prod
import ChaseConditions
import Stability
import Existence

open Set Filter Topology
open scoped RealInnerProductSpace

namespace Crowding.Instability

section Abstract

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]

/-- `J - l`. -/
noncomputable def Lp (J : E →L[ℝ] E) (l : ℝ) : E →L[ℝ] E := J - l • ContinuousLinearMap.id ℝ E

/-- `J (J - l) - h (J - l)`. -/
noncomputable def Lu (J : E →L[ℝ] E) (l h : ℝ) : E →L[ℝ] E := J.comp (Lp J l) - h • Lp J l

/-- `J² - τ J + Δ`. -/
noncomputable def LS (J : E →L[ℝ] E) (τ Δ : ℝ) : E →L[ℝ] E :=
  J.comp J - τ • J + Δ • ContinuousLinearMap.id ℝ E

theorem Lp_apply (J : E →L[ℝ] E) (l : ℝ) (X : E) : Lp J l X = J X - l • X := by simp [Lp]

theorem Lu_apply (J : E →L[ℝ] E) (l h : ℝ) (X : E) :
    Lu J l h X = J (J X) - l • J X - h • (J X - l • X) := by simp [Lu, Lp]

theorem LS_apply (J : E →L[ℝ] E) (τ Δ : ℝ) (X : E) : LS J τ Δ X = J (J X) - τ • J X + Δ • X := by
  simp [LS]

/-- The inequality at the heart of the argument, for any six vectors. -/
theorem core_ineq {u p S gu gp gS : E} {ν α h l m0 B : ℝ} (hα : 0 ≤ α) (hν : m0 ≤ ν) (hαh : m0 ≤ α * h)
    (hl : m0 ≤ -l) (hgu : ‖gu‖ ≤ B) (hgp : α * ‖gp‖ ≤ B) (hgS : ‖gS‖ ≤ B)
    (hB : B * (‖u‖ + ‖p‖ + ‖S‖) ≤ m0 / 2 * (‖u‖ ^ 2 + ‖p‖ ^ 2 + ‖S‖ ^ 2)) :
    m0 * (‖u‖ ^ 2 + ‖p‖ ^ 2 + ‖S‖ ^ 2)
      ≤ 2 * ⟪u, ν • u - α • p + gu⟫ + α * (2 * ⟪p, h • p + u + gp⟫) - 2 * ⟪S, l • S + gS⟫ := by
  have e : 2 * ⟪u, ν • u - α • p + gu⟫ + α * (2 * ⟪p, h • p + u + gp⟫) - 2 * ⟪S, l • S + gS⟫
      = 2 * ν * ‖u‖ ^ 2 + 2 * (α * h) * ‖p‖ ^ 2 + 2 * (-l) * ‖S‖ ^ 2
        + 2 * ⟪u, gu⟫ + 2 * (α * ⟪p, gp⟫) - 2 * ⟪S, gS⟫ := by
    simp only [inner_add_right, inner_sub_right, inner_smul_right, real_inner_self_eq_norm_sq]
    have hc := real_inner_comm u p
    linear_combination (2 * α) * hc
  rw [e]
  have h1 : -(‖u‖ * B) ≤ ⟪u, gu⟫ := by
    have := abs_real_inner_le_norm u gu
    have h2 := (abs_le.mp this).1
    have h3 : ‖u‖ * ‖gu‖ ≤ ‖u‖ * B := mul_le_mul_of_nonneg_left hgu (norm_nonneg u)
    linarith
  have h2 : -(‖p‖ * B) ≤ α * ⟪p, gp⟫ := by
    have h3 : |α * ⟪p, gp⟫| ≤ ‖p‖ * B := by
      rw [abs_mul, abs_of_nonneg hα]
      have := abs_real_inner_le_norm p gp
      calc α * |⟪p, gp⟫| ≤ α * (‖p‖ * ‖gp‖) := mul_le_mul_of_nonneg_left this hα
        _ = ‖p‖ * (α * ‖gp‖) := by ring
        _ ≤ ‖p‖ * B := mul_le_mul_of_nonneg_left hgp (norm_nonneg p)
    exact (abs_le.mp h3).1
  have h3 : ⟪S, gS⟫ ≤ ‖S‖ * B := by
    have := real_inner_le_norm S gS
    have h4 : ‖S‖ * ‖gS‖ ≤ ‖S‖ * B := mul_le_mul_of_nonneg_left hgS (norm_nonneg S)
    linarith
  have h4 := mul_le_mul_of_nonneg_right hν (sq_nonneg ‖u‖)
  have h5 := mul_le_mul_of_nonneg_right hαh (sq_nonneg ‖p‖)
  have h6 := mul_le_mul_of_nonneg_right hl (sq_nonneg ‖S‖)
  nlinarith

/-- A step of real arithmetic used below. -/
theorem real_step {U P s G M C ε K m0 : ℝ} (hU : 0 ≤ U) (hP : 0 ≤ P) (hs : 0 ≤ s)
    (hG : G ≤ C * ε * K * (U + P + s)) (hM : 0 ≤ M) (hC : 0 ≤ C) (hK : 0 ≤ K) (hε : 0 ≤ ε)
    (hε6 : 6 * M * C * K * ε ≤ m0) :
    M * G * (U + P + s) ≤ m0 / 2 * (U ^ 2 + P ^ 2 + s ^ 2) := by
  have hn0 : 0 ≤ U + P + s := by positivity
  have hQ0 : 0 ≤ U ^ 2 + P ^ 2 + s ^ 2 := by positivity
  have hn2 : (U + P + s) ^ 2 ≤ 3 * (U ^ 2 + P ^ 2 + s ^ 2) := by
    nlinarith [sq_nonneg (U - P), sq_nonneg (U - s), sq_nonneg (P - s)]
  have h1 : M * G ≤ M * (C * ε * K * (U + P + s)) := mul_le_mul_of_nonneg_left hG hM
  have h2 : M * G * (U + P + s) ≤ M * (C * ε * K * (U + P + s)) * (U + P + s) :=
    mul_le_mul_of_nonneg_right h1 hn0
  have h3 : M * (C * ε * K * (U + P + s)) * (U + P + s) = (M * C * K * ε) * (U + P + s) ^ 2 := by ring
  have h4 : (M * C * K * ε) * (U + P + s) ^ 2 ≤ (M * C * K * ε) * (3 * (U ^ 2 + P ^ 2 + s ^ 2)) :=
    mul_le_mul_of_nonneg_left hn2 (by positivity)
  have h5 : (6 * M * C * K * ε) * (U ^ 2 + P ^ 2 + s ^ 2) ≤ m0 * (U ^ 2 + P ^ 2 + s ^ 2) :=
    mul_le_mul_of_nonneg_right hε6 hQ0
  linarith

set_option maxHeartbeats 1600000 in
/-- **A resting point with one contracting direction and a repelling plane is unstable.**
Let `X' = J X + g X`, where `g` is of second order (`‖g X‖ ≤ C ‖X‖²`) and the linear part satisfies
`(J - l)(J² - τ J + Δ) = 0` with `l < 0`, `τ > 0`, `Δ > 0`, the plane not being trivial. Then there is an
`ε > 0` such that arbitrarily close to the resting point there are starting points from which every solution
gets farther than `ε` from it at some time. (Here `0 < h < τ` with `h (τ - h) < Δ` is an auxiliary number, which
always exists.) -/
theorem unstable_of_split (J : E →L[ℝ] E) {l τ Δ h C : ℝ} (hl : l < 0) (hh : 0 < h) (hhτ : h < τ)
    (hα : 0 < Δ - h * (τ - h))
    (hCH : ∀ X, J (J (J X)) = (τ + l) • J (J X) - (Δ + τ * l) • J X + (Δ * l) • X)
    (g : E → E) (hC : 0 ≤ C) (hg : ∀ X, ‖g X‖ ≤ C * ‖X‖ ^ 2)
    (e : E) (he : Lp J l (Lp J l e) ≠ 0) :
    ∃ ε : ℝ, 0 < ε ∧ ∀ δ : ℝ, 0 < δ → ∃ X0 : E, ‖X0‖ < δ ∧
      ∀ X : ℝ → E, X 0 = X0 → (∀ t, 0 ≤ t → HasDerivAt X (J (X t) + g (X t)) t) →
        ∃ t, 0 ≤ t ∧ ε < ‖X t‖ := by
  set ν : ℝ := τ - h with hν
  set α : ℝ := Δ - h * ν with hαdef
  have hν0 : 0 < ν := by rw [hν]; linarith
  have hτ0 : 0 < τ := by linarith
  have hΔ0 : 0 < Δ := by nlinarith
  have hP : 0 < l ^ 2 - τ * l + Δ := by nlinarith
  -- the four relations
  have r1 : ∀ X, Lp J l (J X) = h • Lp J l X + Lu J l h X := by
    intro X; rw [Lp_apply, Lp_apply, Lu_apply]; module
  have r2 : ∀ X, Lu J l h (J X) = ν • Lu J l h X - α • Lp J l X := by
    intro X; rw [Lu_apply, Lu_apply, Lp_apply, hCH X, hαdef, hν]; module
  have r3 : ∀ X, LS J τ Δ (J X) = l • LS J τ Δ X := by
    intro X; rw [LS_apply, LS_apply, hCH X]; module
  have r4 : ∀ X, (l ^ 2 - τ * l + Δ) • X = LS J τ Δ X - Lu J l h X - (h + l - τ) • Lp J l X := by
    intro X; rw [LS_apply, Lu_apply, Lp_apply]; module
  -- constants
  set m0 : ℝ := min ν (min (α * h) (-l)) with hm0
  have hm0pos : 0 < m0 := lt_min hν0 (lt_min (mul_pos hα hh) (by linarith))
  have hm1 : m0 ≤ ν := min_le_left _ _
  have hm2 : m0 ≤ α * h := le_trans (min_le_right _ _) (min_le_left _ _)
  have hm3 : m0 ≤ -l := le_trans (min_le_right _ _) (min_le_right _ _)
  set K : ℝ := (1 + |h + l - τ|) / (l ^ 2 - τ * l + Δ) with hK
  have hK0 : 0 ≤ K := by rw [hK]; positivity
  set M : ℝ := ‖Lu J l h‖ + α * ‖Lp J l‖ + ‖LS J τ Δ‖ + 1 with hM
  have hM0 : 0 < M := by rw [hM]; positivity
  have hMu : ‖Lu J l h‖ ≤ M := by
    rw [hM]; nlinarith [norm_nonneg (Lp J l), norm_nonneg (LS J τ Δ), mul_nonneg hα.le (norm_nonneg (Lp J l))]
  have hMp : α * ‖Lp J l‖ ≤ M := by
    rw [hM]; nlinarith [norm_nonneg (Lu J l h), norm_nonneg (LS J τ Δ)]
  have hMS : ‖LS J τ Δ‖ ≤ M := by
    rw [hM]; nlinarith [norm_nonneg (Lu J l h), mul_nonneg hα.le (norm_nonneg (Lp J l))]
  set ε : ℝ := m0 / (6 * M * C * K + 1) with hε
  have hden : 0 < 6 * M * C * K + 1 := by positivity
  have hεpos : 0 < ε := div_pos hm0pos hden
  have hε6 : 6 * M * C * K * ε ≤ m0 := by
    have : ε * (6 * M * C * K + 1) = m0 := by rw [hε]; field_simp
    nlinarith
  -- the three coordinates control X
  have coer : ∀ X, ‖X‖ ≤ K * (‖Lu J l h X‖ + ‖Lp J l X‖ + ‖LS J τ Δ X‖) := by
    intro X
    have h1 : ‖(l ^ 2 - τ * l + Δ) • X‖ = (l ^ 2 - τ * l + Δ) * ‖X‖ := by
      rw [norm_smul, Real.norm_eq_abs, abs_of_pos hP]
    have h2 : ‖LS J τ Δ X - Lu J l h X - (h + l - τ) • Lp J l X‖
        ≤ ‖LS J τ Δ X‖ + ‖Lu J l h X‖ + |h + l - τ| * ‖Lp J l X‖ := by
      calc _ ≤ ‖LS J τ Δ X - Lu J l h X‖ + ‖(h + l - τ) • Lp J l X‖ := norm_sub_le _ _
        _ ≤ ‖LS J τ Δ X‖ + ‖Lu J l h X‖ + |h + l - τ| * ‖Lp J l X‖ := by
          rw [norm_smul, Real.norm_eq_abs]
          linarith [norm_sub_le (LS J τ Δ X) (Lu J l h X)]
    rw [← r4 X, h1] at h2
    have h3 : (l ^ 2 - τ * l + Δ) * ‖X‖
        ≤ (1 + |h + l - τ|) * (‖Lu J l h X‖ + ‖Lp J l X‖ + ‖LS J τ Δ X‖) := by
      nlinarith [abs_nonneg (h + l - τ), norm_nonneg (Lu J l h X), norm_nonneg (LS J τ Δ X),
        norm_nonneg (Lp J l X), mul_nonneg (abs_nonneg (h + l - τ)) (norm_nonneg (Lu J l h X)),
        mul_nonneg (abs_nonneg (h + l - τ)) (norm_nonneg (LS J τ Δ X))]
    rw [hK, div_mul_eq_mul_div, le_div_iff₀ hP]
    linarith
  set μ : ℝ := m0 / (1 + α) with hμ
  have hμpos : 0 < μ := div_pos hm0pos (by linarith)
  -- the rate of change of V along the flow, inside the small ball
  have rate : ∀ X, ‖X‖ ≤ ε →
      μ * (‖Lu J l h X‖ ^ 2 + α * ‖Lp J l X‖ ^ 2 - ‖LS J τ Δ X‖ ^ 2)
        ≤ 2 * ⟪Lu J l h X, Lu J l h (J X + g X)⟫ + α * (2 * ⟪Lp J l X, Lp J l (J X + g X)⟫)
          - 2 * ⟪LS J τ Δ X, LS J τ Δ (J X + g X)⟫ := by
    intro X hX
    have hXsq : ‖X‖ ^ 2 ≤ ε * (K * (‖Lu J l h X‖ + ‖Lp J l X‖ + ‖LS J τ Δ X‖)) := by
      rw [sq]
      exact mul_le_mul hX (coer X) (norm_nonneg X) hεpos.le
    have hgX : ‖g X‖ ≤ C * ε * K * (‖Lu J l h X‖ + ‖Lp J l X‖ + ‖LS J τ Δ X‖) := by
      calc ‖g X‖ ≤ C * ‖X‖ ^ 2 := hg X
        _ ≤ C * (ε * (K * (‖Lu J l h X‖ + ‖Lp J l X‖ + ‖LS J τ Δ X‖))) :=
          mul_le_mul_of_nonneg_left hXsq hC
        _ = _ := by ring
    have hgu : ‖Lu J l h (g X)‖ ≤ M * ‖g X‖ :=
      le_trans ((Lu J l h).le_opNorm (g X)) (mul_le_mul_of_nonneg_right hMu (norm_nonneg _))
    have hgp : α * ‖Lp J l (g X)‖ ≤ M * ‖g X‖ := by
      calc α * ‖Lp J l (g X)‖ ≤ α * (‖Lp J l‖ * ‖g X‖) :=
            mul_le_mul_of_nonneg_left ((Lp J l).le_opNorm (g X)) hα.le
        _ = (α * ‖Lp J l‖) * ‖g X‖ := by ring
        _ ≤ M * ‖g X‖ := mul_le_mul_of_nonneg_right hMp (norm_nonneg _)
    have hgS : ‖LS J τ Δ (g X)‖ ≤ M * ‖g X‖ :=
      le_trans ((LS J τ Δ).le_opNorm (g X)) (mul_le_mul_of_nonneg_right hMS (norm_nonneg _))
    have hBn := real_step (norm_nonneg (Lu J l h X)) (norm_nonneg (Lp J l X))
      (norm_nonneg (LS J τ Δ X)) hgX hM0.le hC hK0 hεpos.le hε6
    have hcore := core_ineq (u := Lu J l h X) (p := Lp J l X) (S := LS J τ Δ X) hα.le hm1 hm2 hm3
      hgu hgp hgS hBn
    rw [map_add, map_add, map_add, r1, r2, r3]
    have hV : μ * (‖Lu J l h X‖ ^ 2 + α * ‖Lp J l X‖ ^ 2 - ‖LS J τ Δ X‖ ^ 2)
        ≤ m0 * (‖Lu J l h X‖ ^ 2 + ‖Lp J l X‖ ^ 2 + ‖LS J τ Δ X‖ ^ 2) := by
      have h1 : μ * (1 + α) = m0 := by rw [hμ]; field_simp
      have h2 : ‖Lu J l h X‖ ^ 2 + α * ‖Lp J l X‖ ^ 2 - ‖LS J τ Δ X‖ ^ 2
          ≤ (1 + α) * (‖Lu J l h X‖ ^ 2 + ‖Lp J l X‖ ^ 2 + ‖LS J τ Δ X‖ ^ 2) := by
        nlinarith [sq_nonneg ‖Lu J l h X‖, sq_nonneg ‖Lp J l X‖, sq_nonneg ‖LS J τ Δ X‖,
          mul_nonneg hα.le (sq_nonneg ‖Lu J l h X‖), mul_nonneg hα.le (sq_nonneg ‖LS J τ Δ X‖)]
      calc _ ≤ μ * ((1 + α) * (‖Lu J l h X‖ ^ 2 + ‖Lp J l X‖ ^ 2 + ‖LS J τ Δ X‖ ^ 2)) :=
            mul_le_mul_of_nonneg_left h2 hμpos.le
        _ = _ := by rw [← mul_assoc, h1]
    exact le_trans hV hcore
  refine ⟨ε, hεpos, fun δ hδ => ?_⟩
  -- a starting point in the repelling plane
  set v0 : E := Lp J l e with hv0
  set c : ℝ := δ / (2 * (‖v0‖ + 1)) with hc
  have hc0 : 0 < c := by rw [hc]; positivity
  have hSv : LS J τ Δ v0 = 0 := by
    rw [hv0, LS_apply, Lp_apply]
    simp only [map_sub, map_smul]
    rw [hCH e]; module
  have hpv : 0 < ‖Lp J l (c • v0)‖ := by
    rw [map_smul, norm_smul, Real.norm_eq_abs, abs_of_pos hc0]
    exact mul_pos hc0 (norm_pos_iff.mpr he)
  refine ⟨c • v0, ?_, fun X hX0 hX => ?_⟩
  · rw [norm_smul, Real.norm_eq_abs, abs_of_pos hc0, hc, div_mul_eq_mul_div, div_lt_iff₀ (by positivity)]
    nlinarith [norm_nonneg v0]
  by_contra hcon
  have hbd : ∀ t, 0 ≤ t → ‖X t‖ ≤ ε := by
    intro t ht
    by_contra h
    exact hcon ⟨t, ht, not_le.mp h⟩
  set V : ℝ → ℝ := fun t => ‖Lu J l h (X t)‖ ^ 2 + α * ‖Lp J l (X t)‖ ^ 2 - ‖LS J τ Δ (X t)‖ ^ 2
    with hVdef
  have hV0 : 0 < V 0 := by
    show 0 < ‖Lu J l h (X 0)‖ ^ 2 + α * ‖Lp J l (X 0)‖ ^ 2 - ‖LS J τ Δ (X 0)‖ ^ 2
    rw [hX0, map_smul (LS J τ Δ), hSv, smul_zero, norm_zero]
    have : 0 < α * ‖Lp J l (c • v0)‖ ^ 2 := by positivity
    nlinarith [sq_nonneg ‖Lu J l h (c • v0)‖]
  have hVd : ∀ t, 0 ≤ t → HasDerivAt V
      (2 * ⟪Lu J l h (X t), Lu J l h (J (X t) + g (X t))⟫
        + α * (2 * ⟪Lp J l (X t), Lp J l (J (X t) + g (X t))⟫)
        - 2 * ⟪LS J τ Δ (X t), LS J τ Δ (J (X t) + g (X t))⟫) t := by
    intro t ht
    have hu := ((Lu J l h).hasFDerivAt.comp_hasDerivAt t (hX t ht)).norm_sq
    have hp := ((Lp J l).hasFDerivAt.comp_hasDerivAt t (hX t ht)).norm_sq
    have hS := ((LS J τ Δ).hasFDerivAt.comp_hasDerivAt t (hX t ht)).norm_sq
    exact (hu.add (hp.const_mul α)).sub hS
  -- V e^{-μ t} does not decrease
  have hW : ∀ T, 0 ≤ T → V 0 ≤ V T * Real.exp (-(μ * T)) := by
    intro T hT
    have hWd : ∀ t, 0 ≤ t → HasDerivAt (fun s => V s * Real.exp (-(μ * s)))
        ((2 * ⟪Lu J l h (X t), Lu J l h (J (X t) + g (X t))⟫
          + α * (2 * ⟪Lp J l (X t), Lp J l (J (X t) + g (X t))⟫)
          - 2 * ⟪LS J τ Δ (X t), LS J τ Δ (J (X t) + g (X t))⟫ - μ * V t) * Real.exp (-(μ * t))) t := by
      intro t ht
      have hE : HasDerivAt (fun s : ℝ => Real.exp (-(μ * s))) (Real.exp (-(μ * t)) * (-(μ * 1))) t :=
        (((hasDerivAt_id t).const_mul μ).neg).exp
      exact ((hVd t ht).mul hE).congr_deriv (by ring)
    have hmono : MonotoneOn (fun s => V s * Real.exp (-(μ * s))) (Icc 0 T) := by
      apply monotoneOn_of_deriv_nonneg (convex_Icc 0 T)
      · exact fun t ht => (hWd t ht.1).continuousAt.continuousWithinAt
      · exact fun t ht => (hWd t (interior_subset ht).1).differentiableAt.differentiableWithinAt
      · intro t ht
        have ht0 : 0 ≤ t := (interior_subset ht).1
        rw [(hWd t ht0).deriv]
        have := rate (X t) (hbd t ht0)
        exact mul_nonneg (by linarith) (Real.exp_pos _).le
    have := hmono (left_mem_Icc.mpr hT) (right_mem_Icc.mpr hT) hT
    simpa using this
  -- but V is bounded in the ball
  set Bd : ℝ := (‖Lu J l h‖ * ε) ^ 2 + α * (‖Lp J l‖ * ε) ^ 2 with hBd
  have hBd0 : 0 ≤ Bd := by rw [hBd]; positivity
  have hVle : ∀ T, 0 ≤ T → V T ≤ Bd := by
    intro T hT
    have h1 : ‖Lu J l h (X T)‖ ≤ ‖Lu J l h‖ * ε :=
      le_trans ((Lu J l h).le_opNorm _) (mul_le_mul_of_nonneg_left (hbd T hT) (norm_nonneg _))
    have h2 : ‖Lp J l (X T)‖ ≤ ‖Lp J l‖ * ε :=
      le_trans ((Lp J l).le_opNorm _) (mul_le_mul_of_nonneg_left (hbd T hT) (norm_nonneg _))
    have h3 : ‖Lu J l h (X T)‖ ^ 2 ≤ (‖Lu J l h‖ * ε) ^ 2 :=
      pow_le_pow_left₀ (norm_nonneg _) h1 2
    have h4 : ‖Lp J l (X T)‖ ^ 2 ≤ (‖Lp J l‖ * ε) ^ 2 :=
      pow_le_pow_left₀ (norm_nonneg _) h2 2
    show ‖Lu J l h (X T)‖ ^ 2 + α * ‖Lp J l (X T)‖ ^ 2 - ‖LS J τ Δ (X T)‖ ^ 2 ≤ Bd
    rw [hBd]
    nlinarith [sq_nonneg ‖LS J τ Δ (X T)‖, mul_le_mul_of_nonneg_left h4 hα.le]
  set T : ℝ := Bd / (μ * V 0) with hT
  have hT0 : 0 ≤ T := by rw [hT]; positivity
  have h1 := hW T hT0
  have h2 := hVle T hT0
  have h3 : 1 + μ * T ≤ Real.exp (μ * T) := by linarith [Real.add_one_le_exp (μ * T)]
  have h4 : Real.exp (-(μ * T)) * Real.exp (μ * T) = 1 := by rw [← Real.exp_add]; simp
  have h5 : V 0 * Real.exp (μ * T) ≤ V T := by
    have := mul_le_mul_of_nonneg_right h1 (Real.exp_pos (μ * T)).le
    calc V 0 * Real.exp (μ * T) ≤ V T * Real.exp (-(μ * T)) * Real.exp (μ * T) := this
      _ = V T := by rw [mul_assoc, h4, mul_one]
  have h6 : V 0 * (1 + μ * T) ≤ V 0 * Real.exp (μ * T) := mul_le_mul_of_nonneg_left h3 hV0.le
  have h7 : V 0 * (μ * T) = Bd := by rw [hT]; field_simp
  nlinarith

end Abstract


/-! ## The chase model -/

section Chase

open Matrix WithLp

/-- Second-order bound for the hyperbolic tangent: `|tanh u - u| ≤ u²`. -/
theorem abs_tanh_sub_le_sq (u : ℝ) : |Real.tanh u - u| ≤ u ^ 2 := by
  -- for u ≥ 0: 0 ≤ u - tanh u ≤ u²
  have key : ∀ v : ℝ, 0 ≤ v → 0 ≤ v - Real.tanh v ∧ v - Real.tanh v ≤ v ^ 2 := by
    intro v hv
    have h1 : Real.tanh v ≤ v := by
      have := Conditions.tanh_lipschitz v 0
      rw [Real.tanh_zero, sub_zero, sub_zero, abs_of_nonneg hv] at this
      exact le_trans (le_abs_self _) this
    refine ⟨by linarith, ?_⟩
    have hd : ∀ w : ℝ, HasDerivAt (fun s => s ^ 2 - s + Real.tanh s)
        (2 * w - 1 + (1 - Real.tanh w ^ 2)) w := by
      intro w
      have h2 : HasDerivAt (fun s : ℝ => s ^ 2) (2 * w) w := by
        simpa using (hasDerivAt_pow 2 w)
      exact ((h2.sub (hasDerivAt_id w)).add (Conditions.hasDerivAt_tanh w))
    have hmono : MonotoneOn (fun s => s ^ 2 - s + Real.tanh s) (Icc 0 v) := by
      apply monotoneOn_of_deriv_nonneg (convex_Icc 0 v)
      · exact fun w _ => (hd w).continuousAt.continuousWithinAt
      · exact fun w _ => (hd w).differentiableAt.differentiableWithinAt
      · intro w hw
        have hw0 : 0 ≤ w := (interior_subset hw).1
        rw [(hd w).deriv]
        have h3 : |Real.tanh w| ≤ |w| := by
          have := Conditions.tanh_lipschitz w 0
          rwa [Real.tanh_zero, sub_zero, sub_zero] at this
        have h4 : |Real.tanh w| < 1 := Conditions.abs_tanh_lt_one w
        have h5 : Real.tanh w ^ 2 ≤ |w| := by
          have : Real.tanh w ^ 2 = |Real.tanh w| * |Real.tanh w| := by rw [← sq, sq_abs]
          rw [this]
          nlinarith [abs_nonneg (Real.tanh w)]
        rw [abs_of_nonneg hw0] at h5
        linarith
    have := hmono (left_mem_Icc.mpr hv) (right_mem_Icc.mpr hv) hv
    simp only [Real.tanh_zero] at this
    linarith
  rcases le_total 0 u with hu | hu
  · obtain ⟨h1, h2⟩ := key u hu
    rw [abs_le]; constructor <;> linarith
  · obtain ⟨h1, h2⟩ := key (-u) (by linarith)
    rw [Real.tanh_neg] at h1 h2
    rw [abs_le]; constructor <;> nlinarith

/-- The Jacobian of the chase equations at the even mix, in the order `(x, z, y)`. -/
def chaseJac (a bI bF β βF κ γ : ℝ) : Matrix (Fin 3) (Fin 3) ℝ :=
  !![bI * (β * κ - 1), 0, -(bI * β * γ); a, -a, 0; 0, bF * βF, -bF]

/-- The Cayley-Hamilton identity for it. -/
theorem chaseJac_cubic (a bI bF β βF κ γ : ℝ) :
    chaseJac a bI bF β βF κ γ * chaseJac a bI bF β βF κ γ * chaseJac a bI bF β βF κ γ
      = -(a + bF - bI * (β * κ - 1)) • (chaseJac a bI bF β βF κ γ * chaseJac a bI bF β βF κ γ)
        - (a * bF - bI * (β * κ - 1) * (a + bF)) • chaseJac a bI bF β βF κ γ
        - (a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF) • (1 : Matrix (Fin 3) (Fin 3) ℝ) := by
  ext i j
  fin_cases i <;> fin_cases j <;>
    simp [chaseJac, Matrix.mul_apply, Fin.sum_univ_three] <;> ring

/-- A point of space from its three coordinates. -/
noncomputable def vec (x z y : ℝ) : EuclideanSpace ℝ (Fin 3) := toLp 2 ![x, z, y]

/-- The part of the chase equations beyond the linear part. -/
noncomputable def chaseRem (bI bF β βF κ γ : ℝ) (X : EuclideanSpace ℝ (Fin 3)) :
    EuclideanSpace ℝ (Fin 3) :=
  toLp 2 ![bI * (Real.tanh (β * (κ * X 0 - γ * X 2)) - β * (κ * X 0 - γ * X 2)), 0,
    bF * (Real.tanh (βF * X 1) - βF * X 1)]

theorem abs_apply_le (v : EuclideanSpace ℝ (Fin 3)) (i : Fin 3) : |v i| ≤ ‖v‖ := by
  simpa [Real.norm_eq_abs] using PiLp.norm_apply_le v i

theorem norm_le_sum (v : EuclideanSpace ℝ (Fin 3)) : ‖v‖ ≤ |v 0| + |v 1| + |v 2| := by
  have h := EuclideanSpace.real_norm_sq_eq v
  rw [Fin.sum_univ_three] at h
  have hs : 0 ≤ |v 0| + |v 1| + |v 2| := by positivity
  rw [← pow_le_pow_iff_left₀ (norm_nonneg v) hs (two_ne_zero)]
  rw [h]
  nlinarith [sq_abs (v 0), sq_abs (v 1), sq_abs (v 2), mul_nonneg (abs_nonneg (v 0)) (abs_nonneg (v 1)),
    mul_nonneg (abs_nonneg (v 0)) (abs_nonneg (v 2)), mul_nonneg (abs_nonneg (v 1)) (abs_nonneg (v 2))]

theorem chaseRem_bound (bI bF β βF κ γ : ℝ) :
    ∀ X, ‖chaseRem bI bF β βF κ γ X‖
      ≤ (|bI| * (2 * β ^ 2 * (κ ^ 2 + γ ^ 2)) + |bF| * βF ^ 2) * ‖X‖ ^ 2 := by
  intro X
  have h := norm_le_sum (chaseRem bI bF β βF κ γ X)
  have e0 : chaseRem bI bF β βF κ γ X 0
      = bI * (Real.tanh (β * (κ * X 0 - γ * X 2)) - β * (κ * X 0 - γ * X 2)) := by simp [chaseRem]
  have e1 : chaseRem bI bF β βF κ γ X 1 = 0 := by simp [chaseRem]
  have e2 : chaseRem bI bF β βF κ γ X 2 = bF * (Real.tanh (βF * X 1) - βF * X 1) := by
    simp [chaseRem]
  rw [e0, e1, e2, abs_zero, abs_mul, abs_mul] at h
  have h0 := abs_tanh_sub_le_sq (β * (κ * X 0 - γ * X 2))
  have h2 := abs_tanh_sub_le_sq (βF * X 1)
  have a0 : X 0 ^ 2 ≤ ‖X‖ ^ 2 := by
    have := abs_apply_le X 0
    rw [← sq_abs (X 0)]; exact pow_le_pow_left₀ (abs_nonneg _) this 2
  have a1 : X 1 ^ 2 ≤ ‖X‖ ^ 2 := by
    have := abs_apply_le X 1
    rw [← sq_abs (X 1)]; exact pow_le_pow_left₀ (abs_nonneg _) this 2
  have a2 : X 2 ^ 2 ≤ ‖X‖ ^ 2 := by
    have := abs_apply_le X 2
    rw [← sq_abs (X 2)]; exact pow_le_pow_left₀ (abs_nonneg _) this 2
  have b0 : (β * (κ * X 0 - γ * X 2)) ^ 2 ≤ 2 * β ^ 2 * (κ ^ 2 + γ ^ 2) * ‖X‖ ^ 2 := by
    have h3 : (κ * X 0 - γ * X 2) ^ 2 ≤ 2 * (κ ^ 2 * X 0 ^ 2 + γ ^ 2 * X 2 ^ 2) := by
      nlinarith [sq_nonneg (κ * X 0 + γ * X 2)]
    have h4 : κ ^ 2 * X 0 ^ 2 ≤ κ ^ 2 * ‖X‖ ^ 2 := mul_le_mul_of_nonneg_left a0 (sq_nonneg κ)
    have h5 : γ ^ 2 * X 2 ^ 2 ≤ γ ^ 2 * ‖X‖ ^ 2 := mul_le_mul_of_nonneg_left a2 (sq_nonneg γ)
    calc (β * (κ * X 0 - γ * X 2)) ^ 2 = β ^ 2 * (κ * X 0 - γ * X 2) ^ 2 := by ring
      _ ≤ β ^ 2 * (2 * (κ ^ 2 * ‖X‖ ^ 2 + γ ^ 2 * ‖X‖ ^ 2)) :=
        mul_le_mul_of_nonneg_left (by linarith) (sq_nonneg β)
      _ = _ := by ring
  have b2 : (βF * X 1) ^ 2 ≤ βF ^ 2 * ‖X‖ ^ 2 := by
    rw [mul_pow]; exact mul_le_mul_of_nonneg_left a1 (sq_nonneg βF)
  have c0 := mul_le_mul_of_nonneg_left (le_trans h0 b0) (abs_nonneg bI)
  have c2 := mul_le_mul_of_nonneg_left (le_trans h2 b2) (abs_nonneg bF)
  linarith

set_option maxHeartbeats 3200000 in
/-- **The even mix of the chase is unstable** (Proposition 13 for the equations themselves, not only for their
linear part). Let `s³ + c₂ s² + c₁ s + c₀` be the characteristic polynomial at the even mix. If `c₀ > 0` and
the stability test fails strictly (`c₂ ≤ 0` or `c₂ c₁ < c₀`), there is an `ε > 0` such that arbitrarily close
to the even mix there are starting points from which every solution gets farther than `ε` from it in at least
one coordinate. -/
theorem chase_rest_unstable {a bI bF β βF κ γ : ℝ} (ha : 0 < a) (hbI : 0 < bI) (hβ : 0 < β) (hγ : 0 < γ)
    (h0 : 0 < a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF)
    (h : a + bF - bI * (β * κ - 1) ≤ 0 ∨
      (a + bF - bI * (β * κ - 1)) * (a * bF - bI * (β * κ - 1) * (a + bF))
        < a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF) :
    ∃ ε : ℝ, 0 < ε ∧ ∀ δ : ℝ, 0 < δ → ∃ x0 z0 y0 : ℝ, |x0| < δ ∧ |z0| < δ ∧ |y0| < δ ∧
      ∀ x z y : ℝ → ℝ, x 0 = x0 → z 0 = z0 → y 0 = y0 →
        (∀ t, 0 ≤ t → HasDerivAt x (bI * (Real.tanh (β * (κ * x t - γ * y t)) - x t)) t) →
        (∀ t, 0 ≤ t → HasDerivAt z (a * (x t - z t)) t) →
        (∀ t, 0 ≤ t → HasDerivAt y (bF * (Real.tanh (βF * z t) - y t)) t) →
        ∃ t, 0 ≤ t ∧ (ε < |x t| ∨ ε < |z t| ∨ ε < |y t|) := by
  obtain ⟨l, hl, hroot, -, -⟩ := Crowding.cubic_one_stable_two_unstable h0 h
  unfold Crowding.cubicR at hroot
  set c2 : ℝ := a + bF - bI * (β * κ - 1) with hc2
  set c1 : ℝ := a * bF - bI * (β * κ - 1) * (a + bF) with hc1
  set c0 : ℝ := a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF with hc0
  set τ : ℝ := -c2 - l with hτ
  set Δ : ℝ := c1 - τ * l with hΔ
  have hΔl : Δ * l = -c0 := by rw [hΔ, hτ]; linear_combination hroot
  have hΔ0 : 0 < Δ := by
    by_contra hcon
    have h1 : Δ ≤ 0 := not_lt.mp hcon
    have h2 : 0 ≤ Δ * l := mul_nonneg_of_nonpos_of_nonpos h1 hl.le
    linarith
  have hτ0 : 0 < τ := by
    rcases h with h | h
    · rw [hτ]; linarith
    · by_contra hcon
      have h1 : 0 ≤ c2 + l := by rw [hτ] at hcon; linarith
      have h2 : 0 < c1 := by
        have : Δ = c1 + (c2 + l) * l := by rw [hΔ, hτ]; ring
        have h3 : (c2 + l) * l ≤ 0 := mul_nonpos_of_nonneg_of_nonpos h1 hl.le
        linarith
      have h3 : c0 - c2 * c1 = -((c2 + l) * (c1 + l ^ 2)) := by linear_combination hroot
      have h4 : 0 ≤ (c2 + l) * (c1 + l ^ 2) := mul_nonneg h1 (by positivity)
      linarith
  -- the auxiliary number
  set hh : ℝ := τ * Δ / (τ ^ 2 + Δ) with hhdef
  have hden : 0 < τ ^ 2 + Δ := by positivity
  have hh0 : 0 < hh := by rw [hhdef]; positivity
  have e1 : hh * (τ ^ 2 + Δ) = τ * Δ := by rw [hhdef]; field_simp
  have hhτ : hh < τ := by
    apply lt_of_mul_lt_mul_right _ hden.le
    rw [e1]
    have : 0 < τ ^ 3 := by positivity
    nlinarith
  have hα : 0 < Δ - hh * (τ - hh) := by
    have h1 : hh * τ < Δ := by
      apply lt_of_mul_lt_mul_right _ hden.le
      have : hh * τ * (τ ^ 2 + Δ) = τ ^ 2 * Δ := by linear_combination τ * e1
      rw [this]
      nlinarith [mul_pos hΔ0 hΔ0]
    nlinarith [mul_pos hh0 hh0]
  -- the linear part
  set J : EuclideanSpace ℝ (Fin 3) →L[ℝ] EuclideanSpace ℝ (Fin 3) :=
    toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (chaseJac a bI bF β βF κ γ) with hJ
  have hJ3 : J * J * J = (τ + l) • (J * J) - (Δ + τ * l) • J + (Δ * l) • 1 := by
    rw [hJ, ← map_mul, ← map_mul, chaseJac_cubic, hΔl]
    simp only [map_sub, map_smul, map_mul, map_one]
    rw [hΔ, hτ]
    module
  have hCH : ∀ X, J (J (J X)) = (τ + l) • J (J X) - (Δ + τ * l) • J X + (Δ * l) • X := by
    intro X
    have := congrArg (fun L : EuclideanSpace ℝ (Fin 3) →L[ℝ] EuclideanSpace ℝ (Fin 3) => L X) hJ3
    simpa using this
  have hC : 0 ≤ |bI| * (2 * β ^ 2 * (κ ^ 2 + γ ^ 2)) + |bF| * βF ^ 2 := by positivity
  have he : Lp J l (Lp J l (vec 0 0 1)) ≠ 0 := by
    intro hzero
    have h1 := congrArg (fun v : EuclideanSpace ℝ (Fin 3) => v 1) hzero
    simp [Lp_apply, hJ, vec, toEuclideanCLM_toLp, chaseJac, dotProduct,
      Fin.sum_univ_three] at h1
    rcases h1 with h | (h | h) | h <;> linarith
  obtain ⟨ε, hε, H⟩ := unstable_of_split J hl hh0 hhτ hα hCH (chaseRem bI bF β βF κ γ) hC
    (chaseRem_bound bI bF β βF κ γ) (vec 0 0 1) he
  refine ⟨ε / 3, by positivity, fun δ hδ => ?_⟩
  obtain ⟨X0, hX0, HX⟩ := H δ hδ
  refine ⟨X0 0, X0 1, X0 2, lt_of_le_of_lt (abs_apply_le X0 0) hX0,
    lt_of_le_of_lt (abs_apply_le X0 1) hX0, lt_of_le_of_lt (abs_apply_le X0 2) hX0,
    fun x z y hx0 hz0 hy0 hx hz hy => ?_⟩
  have hinit : (fun t => vec (x t) (z t) (y t)) 0 = X0 := by
    show vec (x 0) (z 0) (y 0) = X0
    rw [hx0, hz0, hy0]
    ext i
    fin_cases i <;> simp [vec]
  have hder : ∀ t, 0 ≤ t → HasDerivAt (fun t => vec (x t) (z t) (y t))
      (J (vec (x t) (z t) (y t)) + chaseRem bI bF β βF κ γ (vec (x t) (z t) (y t))) t := by
    intro t ht
    have hpi : HasDerivAt (fun s => ![x s, z s, y s])
        ![bI * (Real.tanh (β * (κ * x t - γ * y t)) - x t), a * (x t - z t),
          bF * (Real.tanh (βF * z t) - y t)] t := by
      rw [hasDerivAt_pi]
      intro i
      fin_cases i
      · simpa using hx t ht
      · simpa using hz t ht
      · simpa using hy t ht
    have hcomp := (PiLp.continuousLinearEquiv 2 ℝ (fun _ : Fin 3 => ℝ)).symm.hasFDerivAt.comp_hasDerivAt
      t hpi
    have hcomp' : HasDerivAt (fun t => vec (x t) (z t) (y t))
        (toLp 2 ![bI * (Real.tanh (β * (κ * x t - γ * y t)) - x t), a * (x t - z t),
          bF * (Real.tanh (βF * z t) - y t)]) t := hcomp
    refine hcomp'.congr_deriv (Eq.symm ?_)
    have ev0 : vec (x t) (z t) (y t) 0 = x t := by simp [vec]
    have ev1 : vec (x t) (z t) (y t) 1 = z t := by simp [vec]
    have ev2 : vec (x t) (z t) (y t) 2 = y t := by simp [vec]
    have eJ : J (vec (x t) (z t) (y t)) = toLp 2 (chaseJac a bI bF β βF κ γ *ᵥ ![x t, z t, y t]) := by
      rw [hJ]; exact toEuclideanCLM_toLp _ _
    rw [eJ]
    unfold chaseRem
    rw [ev0, ev1, ev2, ← toLp_add]
    congr 1
    funext i
    fin_cases i <;>
      simp [chaseJac] <;> ring
  obtain ⟨t, ht, hbig⟩ := HX _ hinit hder
  refine ⟨t, ht, ?_⟩
  have hs := norm_le_sum (vec (x t) (z t) (y t))
  have e0 : vec (x t) (z t) (y t) 0 = x t := by simp [vec]
  have e1' : vec (x t) (z t) (y t) 1 = z t := by simp [vec]
  have e2 : vec (x t) (z t) (y t) 2 = y t := by simp [vec]
  rw [e0, e1', e2] at hs
  by_contra hcon
  simp only [not_or, not_lt] at hcon
  obtain ⟨h1, h2, h3⟩ := hcon
  have : ‖vec (x t) (z t) (y t)‖ ≤ ε := by linarith
  exact absurd hbig (not_lt.mpr this)

/-- The same with the solutions in hand: by `Existence.chase_solution_exists` they exist for all time, so
arbitrarily close to the even mix there are solutions that get farther than `ε` from it. -/
theorem chase_solutions_leave {a bI bF β βF κ γ : ℝ} (ha : 0 < a) (hbI : 0 < bI) (hβ : 0 < β) (hγ : 0 < γ)
    (h0 : 0 < a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF)
    (h : a + bF - bI * (β * κ - 1) ≤ 0 ∨
      (a + bF - bI * (β * κ - 1)) * (a * bF - bI * (β * κ - 1) * (a + bF))
        < a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF) :
    ∃ ε : ℝ, 0 < ε ∧ ∀ δ : ℝ, 0 < δ → ∃ x z y : ℝ → ℝ,
      |x 0| < δ ∧ |z 0| < δ ∧ |y 0| < δ ∧
      (∀ t, HasDerivAt x (bI * (Real.tanh (β * (κ * x t - γ * y t)) - x t)) t) ∧
      (∀ t, HasDerivAt z (a * (x t - z t)) t) ∧
      (∀ t, HasDerivAt y (bF * (Real.tanh (βF * z t) - y t)) t) ∧
      ∃ t, 0 ≤ t ∧ (ε < |x t| ∨ ε < |z t| ∨ ε < |y t|) := by
  obtain ⟨ε, hε, H⟩ := chase_rest_unstable (bF := bF) (βF := βF) (κ := κ) ha hbI hβ hγ h0 h
  refine ⟨ε, hε, fun δ hδ => ?_⟩
  obtain ⟨x0, z0, y0, hx0, hz0, hy0, HX⟩ := H δ hδ
  obtain ⟨x, z, y, ex, ez, ey, hx, hz, hy⟩ :=
    Existence.chase_solution_exists a bI bF β βF κ γ x0 z0 y0
  exact ⟨x, z, y, by rw [ex]; exact hx0, by rw [ez]; exact hz0, by rw [ey]; exact hy0, hx, hz, hy,
    HX x z y ex ez ey (fun t _ => hx t) (fun t _ => hz t) (fun t _ => hy t)⟩

/-- **Proposition 13 for the equations themselves.** Under the conditions of Proposition 13 (`γ > γ0`, and with
`A = bI (βκ - 1)` either `A ≥ a bF / (a + bF)` or `γ > γ_mix`), arbitrarily close to the even mix there are
solutions of the chase equations that get farther than a fixed `ε` from it. -/
theorem chase_even_mix_unstable {a bI bF β βF κ γ : ℝ} (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF)
    (hβ : 0 < β) (hβF : 0 < βF) (hγ : 0 < γ) (hγ0 : (β * κ - 1) / (β * βF) < γ)
    (hmix : a * bF ≤ bI * (β * κ - 1) * (a + bF) ∨
      (a + bF - bI * (β * κ - 1)) * (a * bF - bI * (β * κ - 1) * (a + bF))
        < a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF) :
    ∃ ε : ℝ, 0 < ε ∧ ∀ δ : ℝ, 0 < δ → ∃ x z y : ℝ → ℝ,
      |x 0| < δ ∧ |z 0| < δ ∧ |y 0| < δ ∧
      (∀ t, HasDerivAt x (bI * (Real.tanh (β * (κ * x t - γ * y t)) - x t)) t) ∧
      (∀ t, HasDerivAt z (a * (x t - z t)) t) ∧
      (∀ t, HasDerivAt y (bF * (Real.tanh (βF * z t) - y t)) t) ∧
      ∃ t, 0 ≤ t ∧ (ε < |x t| ∨ ε < |z t| ∨ ε < |y t|) := by
  have h0 : 0 < a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF := by
    have h1 : β * κ - 1 < γ * (β * βF) := by rwa [div_lt_iff₀ (by positivity)] at hγ0
    have h2 : a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF
        = a * bI * bF * (γ * (β * βF) - (β * κ - 1)) := by ring
    rw [h2]
    have : 0 < γ * (β * βF) - (β * κ - 1) := by linarith
    positivity
  refine chase_solutions_leave ha hbI hβ hγ h0 ?_
  rcases hmix with h | h
  · by_cases hc2 : a + bF - bI * (β * κ - 1) ≤ 0
    · exact Or.inl hc2
    · right
      have h3 : 0 < a + bF - bI * (β * κ - 1) := not_le.mp hc2
      have h4 : a * bF - bI * (β * κ - 1) * (a + bF) ≤ 0 := by linarith
      have := mul_nonpos_of_nonneg_of_nonpos h3.le h4
      linarith
  · exact Or.inr h

end Chase

end Crowding.Instability
