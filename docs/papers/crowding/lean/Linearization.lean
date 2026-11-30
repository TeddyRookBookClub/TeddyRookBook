/-
Crowding Out the Good: from the linear part to the equations themselves, for three equations.

The stability results of the paper are statements about the roots of the linear part at a resting point. The
textbooks' linearization theorem turns them into statements about the equations. That theorem is not in
Mathlib. This file proves it for the situation that occurs in the paper: three equations (or any system whose
linear part J satisfies a cubic equation).

Let X' = J X + g(X), with g of second order near the resting point X = 0.

- `stable_of_split`, `stable_of_cubic`: if J³ + c₂J² + c₁J + c₀ = 0 and the Routh-Hurwitz test holds
  (c₂ > 0, c₀ > 0, c₂c₁ > c₀; the cubic not a perfect cube), every solution that starts near the resting point
  tends to it at an exponential rate.
- `unstable_of_split`, `unstable_of_cubic`: if c₀ > 0 and the test fails strictly (c₂ ≤ 0 or c₂c₁ < c₀), there
  are solutions that start arbitrarily near the resting point and move a fixed distance away.

How: the cubic has a real root l < 0, so (J - l)(J² - τJ + Δ) = 0. With p = (J - l)X, u = Jp - hp and
S = (J² - τJ + Δ)X, the function V = |u|² + α|p|² ± |S|² satisfies V' ≤ -μV (stable case, sign +) or V' ≥ μV
(unstable case, sign -) while the solution is in a small ball.

Checked with Lean 4.36.0 and Mathlib v4.36.0:   lake build Linearization
-/
import Mathlib.Analysis.InnerProductSpace.Calculus
import Mathlib.Analysis.SpecialFunctions.ExpDeriv
import Mathlib.Analysis.Calculus.Deriv.MeanValue
import Mathlib.Topology.Order.Compact
import Mathlib.Tactic.Module
import Mathlib.Tactic.LinearCombination
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Ring
import Stability

open Set Filter Topology
open scoped RealInnerProductSpace

namespace Crowding.Linearization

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
    (g : E → E) (hC : 0 ≤ C) {r : ℝ} (hr : 0 < r) (hg : ∀ X, ‖X‖ ≤ r → ‖g X‖ ≤ C * ‖X‖ ^ 2)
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
  set ε : ℝ := min (m0 / (6 * M * C * K + 1)) r with hε
  have hden : 0 < 6 * M * C * K + 1 := by positivity
  have hεpos : 0 < ε := lt_min (div_pos hm0pos hden) hr
  have hεr : ε ≤ r := min_le_right _ _
  have hε6 : 6 * M * C * K * ε ≤ m0 := by
    have h1 : ε ≤ m0 / (6 * M * C * K + 1) := min_le_left _ _
    have h2 : m0 / (6 * M * C * K + 1) * (6 * M * C * K + 1) = m0 := by field_simp
    have h3 : 0 ≤ 6 * M * C * K := by positivity
    have h4 : 6 * M * C * K * ε ≤ 6 * M * C * K * (m0 / (6 * M * C * K + 1)) :=
      mul_le_mul_of_nonneg_left h1 h3
    have h5 : 0 < m0 / (6 * M * C * K + 1) := div_pos hm0pos hden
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
      calc ‖g X‖ ≤ C * ‖X‖ ^ 2 := hg X (le_trans hX hεr)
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


/-- The same inequality with the signs of a contracting system. -/
theorem core_ineq_stable {u p S gu gp gS : E} {ν α h l m0 B : ℝ} (hα : 0 ≤ α) (hν : ν ≤ -m0)
    (hαh : α * h ≤ -m0) (hl : l ≤ -m0) (hgu : ‖gu‖ ≤ B) (hgp : α * ‖gp‖ ≤ B) (hgS : ‖gS‖ ≤ B)
    (hB : B * (‖u‖ + ‖p‖ + ‖S‖) ≤ m0 / 2 * (‖u‖ ^ 2 + ‖p‖ ^ 2 + ‖S‖ ^ 2)) :
    2 * ⟪u, ν • u - α • p + gu⟫ + α * (2 * ⟪p, h • p + u + gp⟫) + 2 * ⟪S, l • S + gS⟫
      ≤ -(m0 * (‖u‖ ^ 2 + ‖p‖ ^ 2 + ‖S‖ ^ 2)) := by
  have e : 2 * ⟪u, ν • u - α • p + gu⟫ + α * (2 * ⟪p, h • p + u + gp⟫) + 2 * ⟪S, l • S + gS⟫
      = 2 * ν * ‖u‖ ^ 2 + 2 * (α * h) * ‖p‖ ^ 2 + 2 * l * ‖S‖ ^ 2
        + 2 * ⟪u, gu⟫ + 2 * (α * ⟪p, gp⟫) + 2 * ⟪S, gS⟫ := by
    simp only [inner_add_right, inner_sub_right, inner_smul_right, real_inner_self_eq_norm_sq]
    have hc := real_inner_comm u p
    linear_combination (2 * α) * hc
  rw [e]
  have h1 : ⟪u, gu⟫ ≤ ‖u‖ * B := by
    have := real_inner_le_norm u gu
    have h3 : ‖u‖ * ‖gu‖ ≤ ‖u‖ * B := mul_le_mul_of_nonneg_left hgu (norm_nonneg u)
    linarith
  have h2 : α * ⟪p, gp⟫ ≤ ‖p‖ * B := by
    have := real_inner_le_norm p gp
    calc α * ⟪p, gp⟫ ≤ α * (‖p‖ * ‖gp‖) := mul_le_mul_of_nonneg_left this hα
      _ = ‖p‖ * (α * ‖gp‖) := by ring
      _ ≤ ‖p‖ * B := mul_le_mul_of_nonneg_left hgp (norm_nonneg p)
  have h3 : ⟪S, gS⟫ ≤ ‖S‖ * B := by
    have := real_inner_le_norm S gS
    have h4 : ‖S‖ * ‖gS‖ ≤ ‖S‖ * B := mul_le_mul_of_nonneg_left hgS (norm_nonneg S)
    linarith
  have h4 := mul_le_mul_of_nonneg_right hν (sq_nonneg ‖u‖)
  have h5 := mul_le_mul_of_nonneg_right hαh (sq_nonneg ‖p‖)
  have h6 := mul_le_mul_of_nonneg_right hl (sq_nonneg ‖S‖)
  nlinarith

/-- A quantity that decays at rate `μ` while it is at most `c`, and starts below `c`, decays for ever. -/
theorem decay_trap {V D : ℝ → ℝ} {μ c : ℝ} (hμ : 0 ≤ μ) (hV : ∀ t, 0 ≤ t → HasDerivAt V (D t) t)
    (hrate : ∀ t, 0 ≤ t → V t ≤ c → D t ≤ -(μ * V t)) (hV0 : 0 ≤ V 0) (h0 : V 0 < c) :
    ∀ t, 0 ≤ t → V t ≤ V 0 * Real.exp (-(μ * t)) := by
  -- as long as V ≤ c on [0, T], V(T) e^{μT} ≤ V(0)
  have step : ∀ T, 0 ≤ T → (∀ t, 0 ≤ t → t ≤ T → V t ≤ c) → V T * Real.exp (μ * T) ≤ V 0 := by
    intro T hT hc
    have hWd : ∀ t, 0 ≤ t → HasDerivAt (fun s => V s * Real.exp (μ * s))
        ((D t + μ * V t) * Real.exp (μ * t)) t := by
      intro t ht
      have hE : HasDerivAt (fun s : ℝ => Real.exp (μ * s)) (Real.exp (μ * t) * (μ * 1)) t :=
        ((hasDerivAt_id t).const_mul μ).exp
      exact ((hV t ht).mul hE).congr_deriv (by ring)
    have hanti : AntitoneOn (fun s => V s * Real.exp (μ * s)) (Icc 0 T) := by
      apply antitoneOn_of_deriv_nonpos (convex_Icc 0 T)
      · exact fun t ht => (hWd t ht.1).continuousAt.continuousWithinAt
      · exact fun t ht => (hWd t (interior_subset ht).1).differentiableAt.differentiableWithinAt
      · intro t ht
        have ht' := interior_subset ht
        rw [(hWd t ht'.1).deriv]
        have := hrate t ht'.1 (hc t ht'.1 ht'.2)
        exact mul_nonpos_of_nonpos_of_nonneg (by linarith) (Real.exp_pos _).le
    have := hanti (left_mem_Icc.mpr hT) (right_mem_Icc.mpr hT) hT
    simpa using this
  have step' : ∀ T, 0 ≤ T → (∀ t, 0 ≤ t → t ≤ T → V t ≤ c) → V T ≤ V 0 := by
    intro T hT hc
    have h1 := step T hT hc
    have h2 : 1 ≤ Real.exp (μ * T) := Real.one_le_exp (mul_nonneg hμ hT)
    by_cases hpos : 0 ≤ V T
    · have := le_mul_of_one_le_right hpos h2
      linarith
    · linarith [not_le.mp hpos]
  have hall : ∀ t, 0 ≤ t → V t ≤ c := by
    by_contra hcon
    have hex : ∃ t1, 0 ≤ t1 ∧ c < V t1 := by
      by_contra hno
      apply hcon
      intro t ht
      by_contra hlt
      exact hno ⟨t, ht, not_le.mp hlt⟩
    obtain ⟨t1, ht1, hbig⟩ := hex
    have hVc : ContinuousOn V (Icc 0 t1) := fun t ht => (hV t ht.1).continuousAt.continuousWithinAt
    have hclosed : IsClosed (Icc 0 t1 ∩ V ⁻¹' Ici c) :=
      hVc.preimage_isClosed_of_isClosed isClosed_Icc isClosed_Ici
    have hcompact : IsCompact (Icc 0 t1 ∩ V ⁻¹' Ici c) :=
      isCompact_Icc.of_isClosed_subset hclosed inter_subset_left
    have hne : (Icc 0 t1 ∩ V ⁻¹' Ici c).Nonempty := ⟨t1, ⟨ht1, le_rfl⟩, hbig.le⟩
    have hmem := hcompact.sInf_mem hne
    set ts : ℝ := sInf (Icc 0 t1 ∩ V ⁻¹' Ici c) with hts
    have hts0 : 0 ≤ ts := hmem.1.1
    have hVts : c ≤ V ts := hmem.2
    have hbelow : ∀ t, 0 ≤ t → t < ts → V t < c := by
      intro t ht htl
      by_contra hge
      have hin : t ∈ Icc 0 t1 ∩ V ⁻¹' Ici c :=
        ⟨⟨ht, le_trans htl.le hmem.1.2⟩, not_lt.mp hge⟩
      have := csInf_le hcompact.bddBelow hin
      linarith
    have htspos : 0 < ts := by
      rcases hts0.lt_or_eq with h | h
      · exact h
      · rw [← h] at hVts; linarith
    have hle : ∀ t, 0 ≤ t → t < ts → V t ≤ V 0 := fun t ht htl =>
      step' t ht (fun s hs hst => (hbelow s hs (lt_of_le_of_lt hst htl)).le)
    obtain ⟨δ, hδ, hcontδ⟩ := Metric.continuousAt_iff.mp (hV ts hts0).continuousAt (c - V 0)
      (by linarith)
    have hs0 : 0 ≤ max (ts - δ / 2) 0 := le_max_right _ _
    have hslt : max (ts - δ / 2) 0 < ts := max_lt (by linarith) htspos
    have hdist : dist (max (ts - δ / 2) 0) ts < δ := by
      rw [Real.dist_eq, abs_lt]
      constructor
      · have := le_max_left (ts - δ / 2) 0
        linarith
      · linarith
    have h1 := hcontδ hdist
    rw [Real.dist_eq, abs_lt] at h1
    have h2 := hle _ hs0 hslt
    linarith [h1.1]
  intro t ht
  have h1 := step t ht (fun s hs _ => hall s hs)
  have h2 : Real.exp (μ * t) * Real.exp (-(μ * t)) = 1 := by rw [← Real.exp_add]; simp
  calc V t = V t * Real.exp (μ * t) * Real.exp (-(μ * t)) := by rw [mul_assoc, h2, mul_one]
    _ ≤ V 0 * Real.exp (-(μ * t)) := mul_le_mul_of_nonneg_right h1 (Real.exp_pos _).le

set_option maxHeartbeats 1600000 in
/-- **A resting point at which every direction contracts is stable, and attracts at an exponential rate.**
Let `X' = J X + g X`, where `g` is of second order near the resting point (`‖g X‖ ≤ C ‖X‖²` for `‖X‖ ≤ r`) and
the linear part satisfies `(J - l)(J² - τ J + Δ) = 0` with `l < 0`, `τ < 0`, `Δ > 0`, the root `l` not being a
root of the second factor. Then there are `δ₀ > 0`, `A` and `μ > 0` such that every solution that starts
within `δ₀` of the resting point satisfies `‖X t‖² ≤ A ‖X 0‖² e^{-μ t}` for all `t ≥ 0`. (Here `τ < h < 0` with
`h (τ - h) < Δ` is an auxiliary number, which always exists.) -/
theorem stable_of_split (J : E →L[ℝ] E) {l τ Δ h C r : ℝ} (hl : l < 0) (hh : h < 0) (hhτ : τ < h)
    (hα : 0 < Δ - h * (τ - h)) (hP : l ^ 2 - τ * l + Δ ≠ 0)
    (hCH : ∀ X, J (J (J X)) = (τ + l) • J (J X) - (Δ + τ * l) • J X + (Δ * l) • X)
    (g : E → E) (hC : 0 ≤ C) (hr : 0 < r) (hg : ∀ X, ‖X‖ ≤ r → ‖g X‖ ≤ C * ‖X‖ ^ 2) :
    ∃ δ0 A μ : ℝ, 0 < δ0 ∧ 0 ≤ A ∧ 0 < μ ∧
      ∀ X : ℝ → E, ‖X 0‖ < δ0 → (∀ t, 0 ≤ t → HasDerivAt X (J (X t) + g (X t)) t) →
        ∀ t, 0 ≤ t → ‖X t‖ ^ 2 ≤ A * ‖X 0‖ ^ 2 * Real.exp (-(μ * t)) := by
  set ν : ℝ := τ - h with hν
  set α : ℝ := Δ - h * ν with hαdef
  have hν0 : ν < 0 := by rw [hν]; linarith
  have hPabs : 0 < |l ^ 2 - τ * l + Δ| := abs_pos.mpr hP
  have r1 : ∀ X, Lp J l (J X) = h • Lp J l X + Lu J l h X := by
    intro X; rw [Lp_apply, Lp_apply, Lu_apply]; module
  have r2 : ∀ X, Lu J l h (J X) = ν • Lu J l h X - α • Lp J l X := by
    intro X; rw [Lu_apply, Lu_apply, Lp_apply, hCH X, hαdef, hν]; module
  have r3 : ∀ X, LS J τ Δ (J X) = l • LS J τ Δ X := by
    intro X; rw [LS_apply, LS_apply, hCH X]; module
  have r4 : ∀ X, (l ^ 2 - τ * l + Δ) • X = LS J τ Δ X - Lu J l h X - (h + l - τ) • Lp J l X := by
    intro X; rw [LS_apply, Lu_apply, Lp_apply]; module
  set m0 : ℝ := min (-ν) (min (α * (-h)) (-l)) with hm0
  have hm0pos : 0 < m0 := lt_min (by linarith) (lt_min (mul_pos hα (by linarith)) (by linarith))
  have hm1 : ν ≤ -m0 := by have := min_le_left (-ν) (min (α * (-h)) (-l)); linarith
  have hm2 : α * h ≤ -m0 := by
    have := le_trans (min_le_right (-ν) (min (α * (-h)) (-l))) (min_le_left _ _)
    linarith
  have hm3 : l ≤ -m0 := by
    have := le_trans (min_le_right (-ν) (min (α * (-h)) (-l))) (min_le_right _ _)
    linarith
  set K : ℝ := (1 + |h + l - τ|) / |l ^ 2 - τ * l + Δ| with hK
  have hK0 : 0 < K := by rw [hK]; positivity
  set M : ℝ := ‖Lu J l h‖ + α * ‖Lp J l‖ + ‖LS J τ Δ‖ + 1 with hM
  have hM0 : 0 < M := by rw [hM]; positivity
  have hMu : ‖Lu J l h‖ ≤ M := by
    rw [hM]; nlinarith [norm_nonneg (Lp J l), norm_nonneg (LS J τ Δ), mul_nonneg hα.le (norm_nonneg (Lp J l))]
  have hMp : α * ‖Lp J l‖ ≤ M := by
    rw [hM]; nlinarith [norm_nonneg (Lu J l h), norm_nonneg (LS J τ Δ)]
  have hMS : ‖LS J τ Δ‖ ≤ M := by
    rw [hM]; nlinarith [norm_nonneg (Lu J l h), mul_nonneg hα.le (norm_nonneg (Lp J l))]
  set ρ : ℝ := min (m0 / (6 * M * C * K + 1)) r with hρ
  have hden : 0 < 6 * M * C * K + 1 := by positivity
  have hρpos : 0 < ρ := lt_min (div_pos hm0pos hden) hr
  have hρr : ρ ≤ r := min_le_right _ _
  have hρ6 : 6 * M * C * K * ρ ≤ m0 := by
    have h1 : ρ ≤ m0 / (6 * M * C * K + 1) := min_le_left _ _
    have h2 : m0 / (6 * M * C * K + 1) * (6 * M * C * K + 1) = m0 := by field_simp
    have h3 : 0 ≤ 6 * M * C * K := by positivity
    have h4 : 6 * M * C * K * ρ ≤ 6 * M * C * K * (m0 / (6 * M * C * K + 1)) :=
      mul_le_mul_of_nonneg_left h1 h3
    have h5 : 0 < m0 / (6 * M * C * K + 1) := div_pos hm0pos hden
    nlinarith
  have coer : ∀ X, ‖X‖ ≤ K * (‖Lu J l h X‖ + ‖Lp J l X‖ + ‖LS J τ Δ X‖) := by
    intro X
    have h1 : ‖(l ^ 2 - τ * l + Δ) • X‖ = |l ^ 2 - τ * l + Δ| * ‖X‖ := by
      rw [norm_smul, Real.norm_eq_abs]
    have h2 : ‖LS J τ Δ X - Lu J l h X - (h + l - τ) • Lp J l X‖
        ≤ ‖LS J τ Δ X‖ + ‖Lu J l h X‖ + |h + l - τ| * ‖Lp J l X‖ := by
      calc _ ≤ ‖LS J τ Δ X - Lu J l h X‖ + ‖(h + l - τ) • Lp J l X‖ := norm_sub_le _ _
        _ ≤ ‖LS J τ Δ X‖ + ‖Lu J l h X‖ + |h + l - τ| * ‖Lp J l X‖ := by
          rw [norm_smul, Real.norm_eq_abs]
          linarith [norm_sub_le (LS J τ Δ X) (Lu J l h X)]
    rw [← r4 X, h1] at h2
    have h3 : |l ^ 2 - τ * l + Δ| * ‖X‖
        ≤ (1 + |h + l - τ|) * (‖Lu J l h X‖ + ‖Lp J l X‖ + ‖LS J τ Δ X‖) := by
      nlinarith [abs_nonneg (h + l - τ), norm_nonneg (Lu J l h X), norm_nonneg (LS J τ Δ X),
        norm_nonneg (Lp J l X), mul_nonneg (abs_nonneg (h + l - τ)) (norm_nonneg (Lu J l h X)),
        mul_nonneg (abs_nonneg (h + l - τ)) (norm_nonneg (LS J τ Δ X))]
    rw [hK, div_mul_eq_mul_div, le_div_iff₀ hPabs]
    linarith
  set μ : ℝ := m0 / (1 + α) with hμ
  have hμpos : 0 < μ := div_pos hm0pos (by linarith)
  -- V and its two-sided comparison with ‖X‖²
  set Vf : E → ℝ := fun X => ‖Lu J l h X‖ ^ 2 + α * ‖Lp J l X‖ ^ 2 + ‖LS J τ Δ X‖ ^ 2 with hVf
  have hVf0 : ∀ X, 0 ≤ Vf X := fun X => by
    show 0 ≤ ‖Lu J l h X‖ ^ 2 + α * ‖Lp J l X‖ ^ 2 + ‖LS J τ Δ X‖ ^ 2
    have := mul_nonneg hα.le (sq_nonneg ‖Lp J l X‖)
    positivity
  set κ : ℝ := 3 * K ^ 2 * (1 + 1 / α) with hκ
  have hκpos : 0 < κ := by rw [hκ]; positivity
  have lower : ∀ X, ‖X‖ ^ 2 ≤ κ * Vf X := by
    intro X
    have h1 := coer X
    have hn0 : 0 ≤ ‖Lu J l h X‖ + ‖Lp J l X‖ + ‖LS J τ Δ X‖ := by positivity
    have h2 : ‖X‖ ^ 2 ≤ (K * (‖Lu J l h X‖ + ‖Lp J l X‖ + ‖LS J τ Δ X‖)) ^ 2 :=
      pow_le_pow_left₀ (norm_nonneg X) h1 2
    have h3 : (‖Lu J l h X‖ + ‖Lp J l X‖ + ‖LS J τ Δ X‖) ^ 2
        ≤ 3 * (‖Lu J l h X‖ ^ 2 + ‖Lp J l X‖ ^ 2 + ‖LS J τ Δ X‖ ^ 2) := by
      nlinarith [sq_nonneg (‖Lu J l h X‖ - ‖Lp J l X‖), sq_nonneg (‖Lu J l h X‖ - ‖LS J τ Δ X‖),
        sq_nonneg (‖Lp J l X‖ - ‖LS J τ Δ X‖)]
    have h4 : ‖Lu J l h X‖ ^ 2 + ‖Lp J l X‖ ^ 2 + ‖LS J τ Δ X‖ ^ 2 ≤ (1 + 1 / α) * Vf X := by
      show _ ≤ (1 + 1 / α) * (‖Lu J l h X‖ ^ 2 + α * ‖Lp J l X‖ ^ 2 + ‖LS J τ Δ X‖ ^ 2)
      have e : (1 + 1 / α) * (‖Lu J l h X‖ ^ 2 + α * ‖Lp J l X‖ ^ 2 + ‖LS J τ Δ X‖ ^ 2)
          = ‖Lu J l h X‖ ^ 2 + ‖Lp J l X‖ ^ 2 + ‖LS J τ Δ X‖ ^ 2
            + (α * ‖Lp J l X‖ ^ 2 + 1 / α * (‖Lu J l h X‖ ^ 2 + ‖LS J τ Δ X‖ ^ 2)) := by
        field_simp; ring
      rw [e]
      have : 0 ≤ α * ‖Lp J l X‖ ^ 2 + 1 / α * (‖Lu J l h X‖ ^ 2 + ‖LS J τ Δ X‖ ^ 2) := by positivity
      linarith
    calc ‖X‖ ^ 2 ≤ K ^ 2 * (‖Lu J l h X‖ + ‖Lp J l X‖ + ‖LS J τ Δ X‖) ^ 2 := by rw [← mul_pow]; exact h2
      _ ≤ K ^ 2 * (3 * ((1 + 1 / α) * Vf X)) :=
        mul_le_mul_of_nonneg_left (le_trans h3 (mul_le_mul_of_nonneg_left h4 (by norm_num)))
          (sq_nonneg K)
      _ = κ * Vf X := by rw [hκ]; ring
  set b : ℝ := ‖Lu J l h‖ ^ 2 + α * ‖Lp J l‖ ^ 2 + ‖LS J τ Δ‖ ^ 2 with hb
  have hb0 : 0 ≤ b := by
    rw [hb]
    have := mul_nonneg hα.le (sq_nonneg ‖Lp J l‖)
    positivity
  have upper : ∀ X, Vf X ≤ b * ‖X‖ ^ 2 := by
    intro X
    have h1 : ‖Lu J l h X‖ ^ 2 ≤ (‖Lu J l h‖ * ‖X‖) ^ 2 :=
      pow_le_pow_left₀ (norm_nonneg _) ((Lu J l h).le_opNorm X) 2
    have h2 : ‖Lp J l X‖ ^ 2 ≤ (‖Lp J l‖ * ‖X‖) ^ 2 :=
      pow_le_pow_left₀ (norm_nonneg _) ((Lp J l).le_opNorm X) 2
    have h3 : ‖LS J τ Δ X‖ ^ 2 ≤ (‖LS J τ Δ‖ * ‖X‖) ^ 2 :=
      pow_le_pow_left₀ (norm_nonneg _) ((LS J τ Δ).le_opNorm X) 2
    show ‖Lu J l h X‖ ^ 2 + α * ‖Lp J l X‖ ^ 2 + ‖LS J τ Δ X‖ ^ 2 ≤ b * ‖X‖ ^ 2
    rw [hb]
    nlinarith [mul_le_mul_of_nonneg_left h2 hα.le]
  -- the rate inside the ball of radius ρ
  have rate : ∀ X, ‖X‖ ≤ ρ →
      2 * ⟪Lu J l h X, Lu J l h (J X + g X)⟫ + α * (2 * ⟪Lp J l X, Lp J l (J X + g X)⟫)
          + 2 * ⟪LS J τ Δ X, LS J τ Δ (J X + g X)⟫ ≤ -(μ * Vf X) := by
    intro X hX
    have hXsq : ‖X‖ ^ 2 ≤ ρ * (K * (‖Lu J l h X‖ + ‖Lp J l X‖ + ‖LS J τ Δ X‖)) := by
      rw [sq]
      exact mul_le_mul hX (coer X) (norm_nonneg X) hρpos.le
    have hgX : ‖g X‖ ≤ C * ρ * K * (‖Lu J l h X‖ + ‖Lp J l X‖ + ‖LS J τ Δ X‖) := by
      calc ‖g X‖ ≤ C * ‖X‖ ^ 2 := hg X (le_trans hX hρr)
        _ ≤ C * (ρ * (K * (‖Lu J l h X‖ + ‖Lp J l X‖ + ‖LS J τ Δ X‖))) :=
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
      (norm_nonneg (LS J τ Δ X)) hgX hM0.le hC hK0.le hρpos.le hρ6
    have hcore := core_ineq_stable (u := Lu J l h X) (p := Lp J l X) (S := LS J τ Δ X) hα.le hm1 hm2
      hm3 hgu hgp hgS hBn
    rw [map_add, map_add, map_add, r1, r2, r3]
    have hV : μ * Vf X ≤ m0 * (‖Lu J l h X‖ ^ 2 + ‖Lp J l X‖ ^ 2 + ‖LS J τ Δ X‖ ^ 2) := by
      have h1 : μ * (1 + α) = m0 := by rw [hμ]; field_simp
      have h2 : Vf X ≤ (1 + α) * (‖Lu J l h X‖ ^ 2 + ‖Lp J l X‖ ^ 2 + ‖LS J τ Δ X‖ ^ 2) := by
        show ‖Lu J l h X‖ ^ 2 + α * ‖Lp J l X‖ ^ 2 + ‖LS J τ Δ X‖ ^ 2 ≤ _
        nlinarith [sq_nonneg ‖Lu J l h X‖, sq_nonneg ‖Lp J l X‖, sq_nonneg ‖LS J τ Δ X‖,
          mul_nonneg hα.le (sq_nonneg ‖Lu J l h X‖), mul_nonneg hα.le (sq_nonneg ‖LS J τ Δ X‖)]
      calc _ ≤ μ * ((1 + α) * (‖Lu J l h X‖ ^ 2 + ‖Lp J l X‖ ^ 2 + ‖LS J τ Δ X‖ ^ 2)) :=
            mul_le_mul_of_nonneg_left h2 hμpos.le
        _ = _ := by rw [← mul_assoc, h1]
    linarith
  -- the trap
  set c : ℝ := ρ ^ 2 / κ with hc
  have hcpos : 0 < c := by rw [hc]; positivity
  have small : ∀ X, Vf X ≤ c → ‖X‖ ≤ ρ := by
    intro X hX
    have h1 : ‖X‖ ^ 2 ≤ ρ ^ 2 := by
      calc ‖X‖ ^ 2 ≤ κ * Vf X := lower X
        _ ≤ κ * c := mul_le_mul_of_nonneg_left hX hκpos.le
        _ = ρ ^ 2 := by rw [hc]; field_simp
    exact (pow_le_pow_iff_left₀ (norm_nonneg X) hρpos.le two_ne_zero).mp h1
  refine ⟨min 1 (c / (b + 1)), κ * b, μ, lt_min one_pos (by positivity), by positivity, hμpos,
    fun X hX0 hX t ht => ?_⟩
  have hVd : ∀ t, 0 ≤ t → HasDerivAt (fun s => Vf (X s))
      (2 * ⟪Lu J l h (X t), Lu J l h (J (X t) + g (X t))⟫
        + α * (2 * ⟪Lp J l (X t), Lp J l (J (X t) + g (X t))⟫)
        + 2 * ⟪LS J τ Δ (X t), LS J τ Δ (J (X t) + g (X t))⟫) t := by
    intro t ht
    have hu := ((Lu J l h).hasFDerivAt.comp_hasDerivAt t (hX t ht)).norm_sq
    have hp := ((Lp J l).hasFDerivAt.comp_hasDerivAt t (hX t ht)).norm_sq
    have hS := ((LS J τ Δ).hasFDerivAt.comp_hasDerivAt t (hX t ht)).norm_sq
    exact (hu.add (hp.const_mul α)).add hS
  have hstart : Vf (X 0) < c := by
    have h1 : ‖X 0‖ < 1 := lt_of_lt_of_le hX0 (min_le_left _ _)
    have h2 : ‖X 0‖ < c / (b + 1) := lt_of_lt_of_le hX0 (min_le_right _ _)
    have h3 : ‖X 0‖ ^ 2 ≤ ‖X 0‖ := by nlinarith [norm_nonneg (X 0)]
    have h4 : (b + 1) * ‖X 0‖ < c := by
      rw [lt_div_iff₀ (by positivity)] at h2
      linarith
    calc Vf (X 0) ≤ b * ‖X 0‖ ^ 2 := upper _
      _ ≤ b * ‖X 0‖ := mul_le_mul_of_nonneg_left h3 hb0
      _ ≤ (b + 1) * ‖X 0‖ := by nlinarith [norm_nonneg (X 0)]
      _ < c := h4
  have hdecay := decay_trap (V := fun s => Vf (X s)) hμpos.le hVd
    (fun s hs hsc => rate (X s) (small (X s) hsc)) (hVf0 (X 0)) hstart t ht
  calc ‖X t‖ ^ 2 ≤ κ * Vf (X t) := lower _
    _ ≤ κ * (Vf (X 0) * Real.exp (-(μ * t))) := mul_le_mul_of_nonneg_left hdecay hκpos.le
    _ ≤ κ * (b * ‖X 0‖ ^ 2 * Real.exp (-(μ * t))) :=
      mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_right (upper _) (Real.exp_pos _).le) hκpos.le
    _ = κ * b * ‖X 0‖ ^ 2 * Real.exp (-(μ * t)) := by ring

end Abstract

/-! ## In terms of the cubic -/

theorem aux_pos {τ Δ : ℝ} (hτ : 0 < τ) (hΔ : 0 < Δ) :
    ∃ h : ℝ, 0 < h ∧ h < τ ∧ 0 < Δ - h * (τ - h) := by
  have hden : 0 < τ ^ 2 + Δ := by positivity
  have e1 : τ * Δ / (τ ^ 2 + Δ) * (τ ^ 2 + Δ) = τ * Δ := by field_simp
  have h0 : 0 < τ * Δ / (τ ^ 2 + Δ) := by positivity
  have h1 : τ * Δ / (τ ^ 2 + Δ) < τ := by
    apply lt_of_mul_lt_mul_right _ hden.le
    rw [e1]
    have : 0 < τ ^ 3 := by positivity
    nlinarith
  have h2 : τ * Δ / (τ ^ 2 + Δ) * τ < Δ := by
    apply lt_of_mul_lt_mul_right _ hden.le
    have : τ * Δ / (τ ^ 2 + Δ) * τ * (τ ^ 2 + Δ) = τ ^ 2 * Δ := by linear_combination τ * e1
    rw [this]
    nlinarith [mul_pos hΔ hΔ]
  exact ⟨_, h0, h1, by nlinarith [mul_pos h0 h0]⟩

theorem aux_neg {τ Δ : ℝ} (hτ : τ < 0) (hΔ : 0 < Δ) :
    ∃ h : ℝ, h < 0 ∧ τ < h ∧ 0 < Δ - h * (τ - h) := by
  obtain ⟨h, h0, h1, h2⟩ := aux_pos (neg_pos.mpr hτ) hΔ
  exact ⟨-h, by linarith, by linarith, by nlinarith⟩

/-- A cubic that passes the Routh-Hurwitz test, and is not a perfect cube, splits as
`(s - l)(s² - τ s + Δ)` with `l < 0`, `τ < 0`, `Δ > 0` and `l` not a root of the second factor. -/
theorem hurwitz_split {c2 c1 c0 : ℝ} (h2 : 0 < c2) (h0 : 0 < c0) (h : c0 < c2 * c1)
    (hnt : ¬(c2 ^ 2 = 3 * c1 ∧ c2 ^ 3 = 27 * c0)) :
    ∃ l : ℝ, l < 0 ∧ l ^ 3 + c2 * l ^ 2 + c1 * l + c0 = 0 ∧ -c2 - l < 0 ∧
      0 < c1 - (-c2 - l) * l ∧ l ^ 2 - (-c2 - l) * l + (c1 - (-c2 - l) * l) ≠ 0 := by
  have hcont : ContinuousOn (fun s : ℝ => s ^ 3 + c2 * s ^ 2 + c1 * s + c0) (Icc (-c2) 0) := by
    fun_prop
  obtain ⟨l, hl, hroot⟩ : ∃ l ∈ Icc (-c2) 0, (fun s : ℝ => s ^ 3 + c2 * s ^ 2 + c1 * s + c0) l = 0 := by
    apply intermediate_value_Icc (by linarith) hcont
    constructor
    · show (-c2) ^ 3 + c2 * (-c2) ^ 2 + c1 * (-c2) + c0 ≤ 0
      nlinarith
    · show (0 : ℝ) ≤ 0 ^ 3 + c2 * 0 ^ 2 + c1 * 0 + c0
      simp; linarith
  have hroot' : l ^ 3 + c2 * l ^ 2 + c1 * l + c0 = 0 := hroot
  have hl0 : l < 0 := by
    rcases hl.2.lt_or_eq with h' | h'
    · exact h'
    · rw [h'] at hroot'; simp at hroot'; linarith
  have hlc : -c2 < l := by
    rcases hl.1.lt_or_eq with h' | h'
    · exact h'
    · rw [← h'] at hroot'
      have : (-c2) ^ 3 + c2 * (-c2) ^ 2 + c1 * (-c2) + c0 = c0 - c2 * c1 := by ring
      linarith
  by_cases hd : 3 * l ^ 2 + 2 * c2 * l + c1 = 0
  · -- l is a double root; use the third root
    have hc1 : c1 = -3 * l ^ 2 - 2 * c2 * l := by linarith
    have hc0 : c0 = 2 * l ^ 3 + c2 * l ^ 2 := by rw [hc1] at hroot'; linarith
    have hl2 : 0 < l ^ 2 := by
      have := mul_pos_of_neg_of_neg hl0 hl0
      nlinarith
    have hl3 : -c2 - 2 * l < 0 := by
      by_contra hcon
      have h3 : c2 + 2 * l ≤ 0 := by linarith
      have h4 : l ^ 2 * (c2 + 2 * l) ≤ 0 := mul_nonpos_of_nonneg_of_nonpos hl2.le h3
      have : c0 = l ^ 2 * (c2 + 2 * l) := by rw [hc0]; ring
      linarith
    refine ⟨-c2 - 2 * l, hl3, ?_, ?_, ?_, ?_⟩
    · rw [hc1, hc0]; ring
    · linarith
    · have : c1 - (-c2 - (-c2 - 2 * l)) * (-c2 - 2 * l) = l ^ 2 := by rw [hc1]; ring
      rw [this]; exact hl2
    · have e : (-c2 - 2 * l) ^ 2 - (-c2 - (-c2 - 2 * l)) * (-c2 - 2 * l)
          + (c1 - (-c2 - (-c2 - 2 * l)) * (-c2 - 2 * l)) = (c2 + 3 * l) ^ 2 := by rw [hc1]; ring
      rw [e]
      intro hz
      have h3 : c2 + 3 * l = 0 := pow_eq_zero_iff (two_ne_zero) |>.mp hz
      apply hnt
      have hc2 : c2 = -3 * l := by linarith
      constructor
      · rw [hc1, hc2]; ring
      · rw [hc0, hc2]; ring
  · refine ⟨l, hl0, hroot', by linarith, ?_, ?_⟩
    · by_contra hcon
      have h3 : c1 - (-c2 - l) * l ≤ 0 := not_lt.mp hcon
      have h4 : (c1 - (-c2 - l) * l) * l = -c0 := by linear_combination hroot'
      have h5 : 0 ≤ (c1 - (-c2 - l) * l) * l := mul_nonneg_of_nonpos_of_nonpos h3 hl0.le
      linarith
    · have e : l ^ 2 - (-c2 - l) * l + (c1 - (-c2 - l) * l) = 3 * l ^ 2 + 2 * c2 * l + c1 := by ring
      rw [e]; exact hd

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]

/-- **The linearization theorem for three equations, stable case.** Let `X' = J X + g X` with `g` of second
order near the resting point, and let the linear part satisfy `J³ + c₂ J² + c₁ J + c₀ = 0`. If the
Routh-Hurwitz test holds (`c₂ > 0`, `c₀ > 0`, `c₂ c₁ > c₀`) and the cubic is not a perfect cube, then there are
`δ₀ > 0`, `A` and `μ > 0` such that every solution starting within `δ₀` of the resting point satisfies
`‖X t‖² ≤ A ‖X 0‖² e^{-μ t}`. -/
theorem stable_of_cubic (J : E →L[ℝ] E) {c2 c1 c0 C r : ℝ}
    (hJ : ∀ X, J (J (J X)) = -(c2 • J (J X)) - c1 • J X - c0 • X)
    (h2 : 0 < c2) (h0 : 0 < c0) (h : c0 < c2 * c1) (hnt : ¬(c2 ^ 2 = 3 * c1 ∧ c2 ^ 3 = 27 * c0))
    (g : E → E) (hC : 0 ≤ C) (hr : 0 < r) (hg : ∀ X, ‖X‖ ≤ r → ‖g X‖ ≤ C * ‖X‖ ^ 2) :
    ∃ δ0 A μ : ℝ, 0 < δ0 ∧ 0 ≤ A ∧ 0 < μ ∧
      ∀ X : ℝ → E, ‖X 0‖ < δ0 → (∀ t, 0 ≤ t → HasDerivAt X (J (X t) + g (X t)) t) →
        ∀ t, 0 ≤ t → ‖X t‖ ^ 2 ≤ A * ‖X 0‖ ^ 2 * Real.exp (-(μ * t)) := by
  obtain ⟨l, hl, hroot, hτ, hΔ, hP⟩ := hurwitz_split h2 h0 h hnt
  obtain ⟨hh, hh0, hhτ, hα⟩ := aux_neg hτ hΔ
  have e : (c1 - (-c2 - l) * l) * l = -c0 := by linear_combination hroot
  have hCH : ∀ X, J (J (J X)) = ((-c2 - l) + l) • J (J X)
      - ((c1 - (-c2 - l) * l) + (-c2 - l) * l) • J X + ((c1 - (-c2 - l) * l) * l) • X := by
    intro X; rw [hJ X, e]; module
  exact stable_of_split J hl hh0 hhτ hα hP hCH g hC hr hg

/-- **The linearization theorem for three equations, unstable case.** With the same setting, if `c₀ > 0` and
the test fails strictly (`c₂ ≤ 0` or `c₂ c₁ < c₀`), there is an `ε > 0` such that arbitrarily close to the
resting point there are starting points from which every solution gets farther than `ε` from it. (The vector
`e` is any one for which `(J - l)² e` never vanishes; it only excludes degenerate linear parts.) -/
theorem unstable_of_cubic (J : E →L[ℝ] E) {c2 c1 c0 C r : ℝ}
    (hJ : ∀ X, J (J (J X)) = -(c2 • J (J X)) - c1 • J X - c0 • X)
    (h0 : 0 < c0) (h : c2 ≤ 0 ∨ c2 * c1 < c0)
    (g : E → E) (hC : 0 ≤ C) (hr : 0 < r) (hg : ∀ X, ‖X‖ ≤ r → ‖g X‖ ≤ C * ‖X‖ ^ 2)
    (e : E) (he : ∀ l : ℝ, Lp J l (Lp J l e) ≠ 0) :
    ∃ ε : ℝ, 0 < ε ∧ ∀ δ : ℝ, 0 < δ → ∃ X0 : E, ‖X0‖ < δ ∧
      ∀ X : ℝ → E, X 0 = X0 → (∀ t, 0 ≤ t → HasDerivAt X (J (X t) + g (X t)) t) →
        ∃ t, 0 ≤ t ∧ ε < ‖X t‖ := by
  obtain ⟨l, hl, hroot, -, -⟩ := Crowding.cubic_one_stable_two_unstable h0 h
  unfold Crowding.cubicR at hroot
  have hΔl : (c1 - (-c2 - l) * l) * l = -c0 := by linear_combination hroot
  have hΔ0 : 0 < c1 - (-c2 - l) * l := by
    by_contra hcon
    have h1 : c1 - (-c2 - l) * l ≤ 0 := not_lt.mp hcon
    have h2 : 0 ≤ (c1 - (-c2 - l) * l) * l := mul_nonneg_of_nonpos_of_nonpos h1 hl.le
    linarith
  have hτ0 : 0 < -c2 - l := by
    rcases h with h | h
    · linarith
    · by_contra hcon
      have h1 : 0 ≤ c2 + l := by linarith
      have h2 : 0 < c1 := by
        have h3 : (c2 + l) * l ≤ 0 := mul_nonpos_of_nonneg_of_nonpos h1 hl.le
        nlinarith
      have h3 : c0 - c2 * c1 = -((c2 + l) * (c1 + l ^ 2)) := by linear_combination hroot
      have h4 : 0 ≤ (c2 + l) * (c1 + l ^ 2) := mul_nonneg h1 (by positivity)
      linarith
  obtain ⟨hh, hh0, hhτ, hα⟩ := aux_pos hτ0 hΔ0
  have hCH : ∀ X, J (J (J X)) = ((-c2 - l) + l) • J (J X)
      - ((c1 - (-c2 - l) * l) + (-c2 - l) * l) • J X + ((c1 - (-c2 - l) * l) * l) • X := by
    intro X; rw [hJ X, hΔl]; module
  exact unstable_of_split J hl hh0 hhτ hα hCH g hC hr hg e (he l)


end Crowding.Linearization
