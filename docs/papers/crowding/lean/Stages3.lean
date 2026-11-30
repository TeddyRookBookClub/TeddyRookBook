/-
Crowding Out the Good: two stages of reputation (Proposition 7 with three lags), for the equations themselves.

With reputation passing through two stages before it reaches newcomers, the loop has three lags:
    R₁' = a₁ (q0 - c N - R₁),     R₂' = a₂ (R₁ - R₂),     N' = b (d (R₂ - u0)⁺ - N).
The characteristic polynomial at the plateau is (s + a₁)(s + a₂)(s + b) + a₁ a₂ b G with G = c d. Near the
plateau the equations are exactly linear, so `Linearization.lean` applies with no remainder:

- `two_stage_stable`: if a₁ a₂ b (1 + G) < (a₁ + a₂ + b)(a₁a₂ + a₁b + a₂b), every solution that starts near the
  plateau tends to it at an exponential rate.
- `two_stage_unstable`: if the inequality is reversed, there are solutions that start arbitrarily near the
  plateau and move a fixed distance away.
- `two_stage_equal_speeds_stable`, `two_stage_equal_speeds_unstable`: with equal speeds the line is G = 8.

Checked with Lean 4.36.0 and Mathlib v4.36.0:   lake build Stages3
-/
import Instability

open Set Filter Topology WithLp
open scoped Matrix
open scoped RealInnerProductSpace

namespace Crowding.Stages3

open Crowding.Linearization Crowding.Instability

/-- The linear part at the plateau, in the order `(r₁, r₂, n)` of deviations. -/
def stageJac (a1 a2 b c d : ℝ) : Matrix (Fin 3) (Fin 3) ℝ :=
  !![-a1, 0, -(a1 * c); a2, -a2, 0; 0, b * d, -b]

theorem stageJac_cubic (a1 a2 b c d : ℝ) :
    stageJac a1 a2 b c d * stageJac a1 a2 b c d * stageJac a1 a2 b c d
      = -(a1 + a2 + b) • (stageJac a1 a2 b c d * stageJac a1 a2 b c d)
        - (a1 * a2 + a1 * b + a2 * b) • stageJac a1 a2 b c d
        - (a1 * a2 * b * (1 + c * d)) • (1 : Matrix (Fin 3) (Fin 3) ℝ) := by
  ext i j
  fin_cases i <;> fin_cases j <;>
    simp [stageJac, Matrix.mul_apply, Fin.sum_univ_three] <;> ring

/-- What the equations add to the linear part: nothing while `r₂ ≥ -ρ`. -/
noncomputable def stageRem (b d ρ : ℝ) (X : EuclideanSpace ℝ (Fin 3)) : EuclideanSpace ℝ (Fin 3) :=
  toLp 2 ![0, 0, b * (d * max (X 1 + ρ) 0 - d * ρ - d * X 1)]

theorem stageRem_zero {b d ρ : ℝ} (X : EuclideanSpace ℝ (Fin 3)) (hX : ‖X‖ ≤ ρ) :
    ‖stageRem b d ρ X‖ ≤ 0 * ‖X‖ ^ 2 := by
  have h1 := abs_apply_le X 1
  have h2 : 0 ≤ X 1 + ρ := by
    have := (abs_le.mp (le_trans h1 hX)).1
    linarith
  have e : stageRem b d ρ X = 0 := by
    unfold stageRem
    rw [max_eq_left h2]
    have e3 : b * (d * (X 1 + ρ) - d * ρ - d * X 1) = 0 := by ring
    rw [e3]
    ext i
    fin_cases i <;> simp
  rw [e]; simp

/-- A solution of the equations in deviations, as a curve in space. -/
theorem hasDerivAt_stage {a1 a2 b c d ρ t : ℝ} {r1 r2 n : ℝ → ℝ}
    (h1 : HasDerivAt r1 (a1 * (-c * n t - r1 t)) t)
    (h2 : HasDerivAt r2 (a2 * (r1 t - r2 t)) t)
    (h3 : HasDerivAt n (b * (d * max (r2 t + ρ) 0 - d * ρ - n t)) t) :
    HasDerivAt (fun t => vec (r1 t) (r2 t) (n t))
      (Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (stageJac a1 a2 b c d) (vec (r1 t) (r2 t) (n t))
        + stageRem b d ρ (vec (r1 t) (r2 t) (n t))) t := by
  have hpi : HasDerivAt (fun s => ![r1 s, r2 s, n s])
      ![a1 * (-c * n t - r1 t), a2 * (r1 t - r2 t), b * (d * max (r2 t + ρ) 0 - d * ρ - n t)] t := by
    rw [hasDerivAt_pi]
    intro i
    fin_cases i
    · simpa using h1
    · simpa using h2
    · simpa using h3
  have hcomp := (PiLp.continuousLinearEquiv 2 ℝ (fun _ : Fin 3 => ℝ)).symm.hasFDerivAt.comp_hasDerivAt
    t hpi
  have hcomp' : HasDerivAt (fun t => vec (r1 t) (r2 t) (n t))
      (toLp 2 ![a1 * (-c * n t - r1 t), a2 * (r1 t - r2 t),
        b * (d * max (r2 t + ρ) 0 - d * ρ - n t)]) t := hcomp
  refine hcomp'.congr_deriv (Eq.symm ?_)
  have ev1 : vec (r1 t) (r2 t) (n t) 1 = r2 t := by simp [vec]
  have eJ : Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (stageJac a1 a2 b c d) (vec (r1 t) (r2 t) (n t))
      = toLp 2 (stageJac a1 a2 b c d *ᵥ ![r1 t, r2 t, n t]) := Matrix.toEuclideanCLM_toLp _ _
  rw [eJ]
  unfold stageRem
  rw [ev1, ← toLp_add]
  congr 1
  funext i
  fin_cases i <;> simp [stageJac] <;> ring

variable {a1 a2 b c d ρ : ℝ}

theorem stage_cubic_apply (a1 a2 b c d : ℝ) (X : EuclideanSpace ℝ (Fin 3)) :
    Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (stageJac a1 a2 b c d)
        (Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (stageJac a1 a2 b c d)
          (Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (stageJac a1 a2 b c d) X))
      = -((a1 + a2 + b) • Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (stageJac a1 a2 b c d)
            (Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (stageJac a1 a2 b c d) X))
        - (a1 * a2 + a1 * b + a2 * b) • Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (stageJac a1 a2 b c d) X
        - (a1 * a2 * b * (1 + c * d)) • X := by
  set J := Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (stageJac a1 a2 b c d) with hJ
  have hJ3 : J * J * J = -(a1 + a2 + b) • (J * J) - (a1 * a2 + a1 * b + a2 * b) • J
      - (a1 * a2 * b * (1 + c * d)) • 1 := by
    rw [hJ, ← map_mul, ← map_mul, stageJac_cubic]
    simp only [map_sub, map_smul, map_mul, map_one]
  have := congrArg (fun L : EuclideanSpace ℝ (Fin 3) →L[ℝ] EuclideanSpace ℝ (Fin 3) => L X) hJ3
  have h' : J (J (J X)) = (-(a1 + a2 + b)) • J (J X) - (a1 * a2 + a1 * b + a2 * b) • J X
      - (a1 * a2 * b * (1 + c * d)) • X := this
  rw [h']; module

set_option maxHeartbeats 800000 in
/-- **Two stages of reputation, stable side.** If
`a₁ a₂ b (1 + G) < (a₁ + a₂ + b)(a₁a₂ + a₁b + a₂b)`, there are `δ₀ > 0`, `A` and `μ > 0` such that every
solution (in deviations from the plateau) that starts within `δ₀` in each coordinate satisfies
`r₁² + r₂² + n² ≤ A (r₁(0)² + r₂(0)² + n(0)²) e^{-μ t}`. -/
theorem two_stage_stable (ha1 : 0 < a1) (ha2 : 0 < a2) (hb : 0 < b) (hc : 0 < c) (hd : 0 < d)
    (hρ : 0 < ρ)
    (hRH : a1 * a2 * b * (1 + c * d) < (a1 + a2 + b) * (a1 * a2 + a1 * b + a2 * b)) :
    ∃ δ0 A μ : ℝ, 0 < δ0 ∧ 0 ≤ A ∧ 0 < μ ∧
      ∀ r1 r2 n : ℝ → ℝ, |r1 0| < δ0 → |r2 0| < δ0 → |n 0| < δ0 →
        (∀ t, 0 ≤ t → HasDerivAt r1 (a1 * (-c * n t - r1 t)) t) →
        (∀ t, 0 ≤ t → HasDerivAt r2 (a2 * (r1 t - r2 t)) t) →
        (∀ t, 0 ≤ t → HasDerivAt n (b * (d * max (r2 t + ρ) 0 - d * ρ - n t)) t) →
        ∀ t, 0 ≤ t → r1 t ^ 2 + r2 t ^ 2 + n t ^ 2
          ≤ A * (r1 0 ^ 2 + r2 0 ^ 2 + n 0 ^ 2) * Real.exp (-(μ * t)) := by
  have hG : 0 < c * d := mul_pos hc hd
  have hnt : ¬((a1 + a2 + b) ^ 2 = 3 * (a1 * a2 + a1 * b + a2 * b) ∧
      (a1 + a2 + b) ^ 3 = 27 * (a1 * a2 * b * (1 + c * d))) := by
    rintro ⟨h1, h3⟩
    have hs : (a1 - a2) ^ 2 + (a1 - b) ^ 2 + (a2 - b) ^ 2 = 0 := by linear_combination 2 * h1
    have e1 : (a1 - a2) ^ 2 = 0 := by
      nlinarith [sq_nonneg (a1 - a2), sq_nonneg (a1 - b), sq_nonneg (a2 - b)]
    have e2 : (a1 - b) ^ 2 = 0 := by
      nlinarith [sq_nonneg (a1 - a2), sq_nonneg (a1 - b), sq_nonneg (a2 - b)]
    have e1' : a1 - a2 = 0 := pow_eq_zero_iff (two_ne_zero) |>.mp e1
    have e2' : a1 - b = 0 := pow_eq_zero_iff (two_ne_zero) |>.mp e2
    have h12 : a2 = a1 := by linarith
    have h1b : b = a1 := by linarith
    rw [h12, h1b] at h3
    have : 0 < a1 * a1 * a1 * (c * d) := by positivity
    nlinarith
  obtain ⟨δ0, A, μ, hδ0, hA, hμ, H⟩ := stable_of_cubic
    (Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (stageJac a1 a2 b c d)) (stage_cubic_apply a1 a2 b c d)
    (by positivity) (by positivity) hRH hnt (stageRem b d ρ) le_rfl hρ (fun X hX => stageRem_zero X hX)
  refine ⟨δ0 / 3, A, μ, by positivity, hA, hμ, fun r1 r2 n h10 h20 hn0 h1 h2 h3 t ht => ?_⟩
  have hstart : ‖(fun t => Instability.vec (r1 t) (r2 t) (n t)) 0‖ < δ0 := by
    have hs := norm_le_sum (Instability.vec (r1 0) (r2 0) (n 0))
    have e0 : Instability.vec (r1 0) (r2 0) (n 0) 0 = r1 0 := by simp [Instability.vec]
    have e1 : Instability.vec (r1 0) (r2 0) (n 0) 1 = r2 0 := by simp [Instability.vec]
    have e2 : Instability.vec (r1 0) (r2 0) (n 0) 2 = n 0 := by simp [Instability.vec]
    rw [e0, e1, e2] at hs
    show ‖Instability.vec (r1 0) (r2 0) (n 0)‖ < δ0
    linarith
  have := H (fun t => Instability.vec (r1 t) (r2 t) (n t)) hstart
    (fun s hs => hasDerivAt_stage (h1 s hs) (h2 s hs) (h3 s hs)) t ht
  simpa [norm_sq_vec] using this

set_option maxHeartbeats 800000 in
/-- **Two stages of reputation, unstable side.** If
`a₁ a₂ b (1 + G) > (a₁ + a₂ + b)(a₁a₂ + a₁b + a₂b)`, there is an `ε > 0` such that arbitrarily close to the
plateau there are starting points from which every solution gets farther than `ε` from it in at least one
coordinate. -/
theorem two_stage_unstable (ha1 : 0 < a1) (ha2 : 0 < a2) (hb : 0 < b) (hc : 0 < c) (hd : 0 < d)
    (hρ : 0 < ρ)
    (hRH : (a1 + a2 + b) * (a1 * a2 + a1 * b + a2 * b) < a1 * a2 * b * (1 + c * d)) :
    ∃ ε : ℝ, 0 < ε ∧ ∀ δ : ℝ, 0 < δ → ∃ x0 y0 n0 : ℝ, |x0| < δ ∧ |y0| < δ ∧ |n0| < δ ∧
      ∀ r1 r2 n : ℝ → ℝ, r1 0 = x0 → r2 0 = y0 → n 0 = n0 →
        (∀ t, 0 ≤ t → HasDerivAt r1 (a1 * (-c * n t - r1 t)) t) →
        (∀ t, 0 ≤ t → HasDerivAt r2 (a2 * (r1 t - r2 t)) t) →
        (∀ t, 0 ≤ t → HasDerivAt n (b * (d * max (r2 t + ρ) 0 - d * ρ - n t)) t) →
        ∃ t, 0 ≤ t ∧ (ε < |r1 t| ∨ ε < |r2 t| ∨ ε < |n t|) := by
  have hG : 0 < c * d := mul_pos hc hd
  have he : ∀ l : ℝ, Lp (Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (stageJac a1 a2 b c d)) l
      (Lp (Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (stageJac a1 a2 b c d)) l (Instability.vec 0 0 1)) ≠ 0 := by
    intro l hzero
    have h1 := congrArg (fun v : EuclideanSpace ℝ (Fin 3) => v 1) hzero
    simp [Lp_apply, Instability.vec, Matrix.toEuclideanCLM_toLp, stageJac, dotProduct,
      Fin.sum_univ_three] at h1
    rcases h1 with h | h | h <;> linarith
  obtain ⟨ε, hε, H⟩ := unstable_of_cubic
    (Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (stageJac a1 a2 b c d)) (stage_cubic_apply a1 a2 b c d)
    (by positivity) (Or.inr hRH) (stageRem b d ρ) le_rfl hρ (fun X hX => stageRem_zero X hX)
    (Instability.vec 0 0 1) he
  refine ⟨ε / 3, by positivity, fun δ hδ => ?_⟩
  obtain ⟨X0, hX0, HX⟩ := H δ hδ
  refine ⟨X0 0, X0 1, X0 2, lt_of_le_of_lt (abs_apply_le X0 0) hX0,
    lt_of_le_of_lt (abs_apply_le X0 1) hX0, lt_of_le_of_lt (abs_apply_le X0 2) hX0,
    fun r1 r2 n h10 h20 hn0 h1 h2 h3 => ?_⟩
  have hinit : (fun t => Instability.vec (r1 t) (r2 t) (n t)) 0 = X0 := by
    show Instability.vec (r1 0) (r2 0) (n 0) = X0
    rw [h10, h20, hn0]
    ext i
    fin_cases i <;> simp [Instability.vec]
  obtain ⟨t, ht, hbig⟩ := HX _ hinit (fun s hs => hasDerivAt_stage (h1 s hs) (h2 s hs) (h3 s hs))
  refine ⟨t, ht, ?_⟩
  have hs := norm_le_sum (Instability.vec (r1 t) (r2 t) (n t))
  have e0 : Instability.vec (r1 t) (r2 t) (n t) 0 = r1 t := by simp [Instability.vec]
  have e1' : Instability.vec (r1 t) (r2 t) (n t) 1 = r2 t := by simp [Instability.vec]
  have e2 : Instability.vec (r1 t) (r2 t) (n t) 2 = n t := by simp [Instability.vec]
  rw [e0, e1', e2] at hs
  by_contra hcon
  simp only [not_or, not_lt] at hcon
  obtain ⟨g1, g2, g3⟩ := hcon
  have : ‖Instability.vec (r1 t) (r2 t) (n t)‖ ≤ ε := by linarith
  exact absurd hbig (not_lt.mpr this)

/-- **Proposition 7 with three equal lags, stable side:** below `G = 8` the plateau is stable. -/
theorem two_stage_equal_speeds_stable (hb : 0 < b) (hc : 0 < c) (hd : 0 < d) (hρ : 0 < ρ)
    (hG : c * d < 8) :
    ∃ δ0 A μ : ℝ, 0 < δ0 ∧ 0 ≤ A ∧ 0 < μ ∧
      ∀ r1 r2 n : ℝ → ℝ, |r1 0| < δ0 → |r2 0| < δ0 → |n 0| < δ0 →
        (∀ t, 0 ≤ t → HasDerivAt r1 (b * (-c * n t - r1 t)) t) →
        (∀ t, 0 ≤ t → HasDerivAt r2 (b * (r1 t - r2 t)) t) →
        (∀ t, 0 ≤ t → HasDerivAt n (b * (d * max (r2 t + ρ) 0 - d * ρ - n t)) t) →
        ∀ t, 0 ≤ t → r1 t ^ 2 + r2 t ^ 2 + n t ^ 2
          ≤ A * (r1 0 ^ 2 + r2 0 ^ 2 + n 0 ^ 2) * Real.exp (-(μ * t)) := by
  apply two_stage_stable hb hb hb hc hd hρ
  have : 0 < b ^ 3 := by positivity
  nlinarith

/-- **Proposition 7 with three equal lags, unstable side:** above `G = 8` the plateau is unstable. -/
theorem two_stage_equal_speeds_unstable (hb : 0 < b) (hc : 0 < c) (hd : 0 < d) (hρ : 0 < ρ)
    (hG : 8 < c * d) :
    ∃ ε : ℝ, 0 < ε ∧ ∀ δ : ℝ, 0 < δ → ∃ x0 y0 n0 : ℝ, |x0| < δ ∧ |y0| < δ ∧ |n0| < δ ∧
      ∀ r1 r2 n : ℝ → ℝ, r1 0 = x0 → r2 0 = y0 → n 0 = n0 →
        (∀ t, 0 ≤ t → HasDerivAt r1 (b * (-c * n t - r1 t)) t) →
        (∀ t, 0 ≤ t → HasDerivAt r2 (b * (r1 t - r2 t)) t) →
        (∀ t, 0 ≤ t → HasDerivAt n (b * (d * max (r2 t + ρ) 0 - d * ρ - n t)) t) →
        ∃ t, 0 ≤ t ∧ (ε < |r1 t| ∨ ε < |r2 t| ∨ ε < |n t|) := by
  apply two_stage_unstable hb hb hb hc hd hρ
  have : 0 < b ^ 3 := by positivity
  nlinarith

end Crowding.Stages3
