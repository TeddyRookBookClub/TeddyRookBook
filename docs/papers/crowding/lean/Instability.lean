/-
Crowding Out the Good: the even mix of the chase, for the equations themselves (Proposition 13).

Proposition 13 says when the linear part of the chase equations at the even mix has all its roots in the left
half-plane, and when it has two roots with positive real part. `Linearization.lean` turns such statements into
statements about solutions. Here it is applied to the chase:

- `chase_rest_unstable`, `chase_solutions_leave`, `chase_even_mix_unstable`: if c₀ > 0 and the stability test
  fails strictly, arbitrarily close to the even mix there are solutions that move a fixed distance away.
- `chase_rest_stable`, `chase_even_mix_stable`: if the test holds, every solution that starts near the even mix
  tends to it at an exponential rate.
- `chase_even_mix_unstable_below`: if γ < γ0 the even mix is unstable too.

Checked with Lean 4.36.0 and Mathlib v4.36.0:   lake build Instability
-/
import Mathlib.Analysis.InnerProductSpace.PiL2
import Mathlib.Analysis.CStarAlgebra.Matrix
import Mathlib.Analysis.Calculus.Deriv.Prod
import Mathlib.Tactic.FinCases
import Linearization
import ChaseConditions
import Existence

open Set Filter Topology
open scoped RealInnerProductSpace

namespace Crowding.Instability

open Crowding.Linearization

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
  obtain ⟨ε, hε, H⟩ := unstable_of_split J hl hh0 hhτ hα hCH (chaseRem bI bF β βF κ γ) hC one_pos
    (fun X _ => chaseRem_bound bI bF β βF κ γ X) (vec 0 0 1) he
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

theorem norm_sq_vec (x z y : ℝ) : ‖vec x z y‖ ^ 2 = x ^ 2 + z ^ 2 + y ^ 2 := by
  rw [EuclideanSpace.real_norm_sq_eq, Fin.sum_univ_three]
  simp [vec]

/-- A solution of the chase equations, as a curve in space. -/
theorem hasDerivAt_vec {a bI bF β βF κ γ t : ℝ} {x z y : ℝ → ℝ}
    (hx : HasDerivAt x (bI * (Real.tanh (β * (κ * x t - γ * y t)) - x t)) t)
    (hz : HasDerivAt z (a * (x t - z t)) t)
    (hy : HasDerivAt y (bF * (Real.tanh (βF * z t) - y t)) t) :
    HasDerivAt (fun t => vec (x t) (z t) (y t))
      (toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (chaseJac a bI bF β βF κ γ) (vec (x t) (z t) (y t))
        + chaseRem bI bF β βF κ γ (vec (x t) (z t) (y t))) t := by
  have hpi : HasDerivAt (fun s => ![x s, z s, y s])
      ![bI * (Real.tanh (β * (κ * x t - γ * y t)) - x t), a * (x t - z t),
        bF * (Real.tanh (βF * z t) - y t)] t := by
    rw [hasDerivAt_pi]
    intro i
    fin_cases i
    · simpa using hx
    · simpa using hz
    · simpa using hy
  have hcomp := (PiLp.continuousLinearEquiv 2 ℝ (fun _ : Fin 3 => ℝ)).symm.hasFDerivAt.comp_hasDerivAt
    t hpi
  have hcomp' : HasDerivAt (fun t => vec (x t) (z t) (y t))
      (toLp 2 ![bI * (Real.tanh (β * (κ * x t - γ * y t)) - x t), a * (x t - z t),
        bF * (Real.tanh (βF * z t) - y t)]) t := hcomp
  refine hcomp'.congr_deriv (Eq.symm ?_)
  have ev0 : vec (x t) (z t) (y t) 0 = x t := by simp [vec]
  have ev1 : vec (x t) (z t) (y t) 1 = z t := by simp [vec]
  have ev2 : vec (x t) (z t) (y t) 2 = y t := by simp [vec]
  have eJ : toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (chaseJac a bI bF β βF κ γ) (vec (x t) (z t) (y t))
      = toLp 2 (chaseJac a bI bF β βF κ γ *ᵥ ![x t, z t, y t]) := toEuclideanCLM_toLp _ _
  rw [eJ]
  unfold chaseRem
  rw [ev0, ev1, ev2, ← toLp_add]
  congr 1
  funext i
  fin_cases i <;> simp [chaseJac] <;> ring

set_option maxHeartbeats 1600000 in
/-- **The even mix of the chase is stable when the test holds** (Proposition 13 for the equations themselves).
If `c₂ > 0`, `c₀ > 0` and `c₂ c₁ > c₀`, there are `δ₀ > 0`, `A` and `μ > 0` such that every solution starting
within `δ₀` of the even mix in each coordinate satisfies
`x² + z² + y² ≤ A (x(0)² + z(0)² + y(0)²) e^{-μ t}` for all `t ≥ 0`. -/
theorem chase_rest_stable {a bI bF β βF κ γ : ℝ} (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β)
    (hβF : 0 < βF) (hγ : 0 < γ)
    (h2 : 0 < a + bF - bI * (β * κ - 1))
    (h0 : 0 < a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF)
    (h : a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF
      < (a + bF - bI * (β * κ - 1)) * (a * bF - bI * (β * κ - 1) * (a + bF))) :
    ∃ δ0 A μ : ℝ, 0 < δ0 ∧ 0 ≤ A ∧ 0 < μ ∧
      ∀ x z y : ℝ → ℝ, |x 0| < δ0 → |z 0| < δ0 → |y 0| < δ0 →
        (∀ t, 0 ≤ t → HasDerivAt x (bI * (Real.tanh (β * (κ * x t - γ * y t)) - x t)) t) →
        (∀ t, 0 ≤ t → HasDerivAt z (a * (x t - z t)) t) →
        (∀ t, 0 ≤ t → HasDerivAt y (bF * (Real.tanh (βF * z t) - y t)) t) →
        ∀ t, 0 ≤ t → x t ^ 2 + z t ^ 2 + y t ^ 2
          ≤ A * (x 0 ^ 2 + z 0 ^ 2 + y 0 ^ 2) * Real.exp (-(μ * t)) := by
  set J : EuclideanSpace ℝ (Fin 3) →L[ℝ] EuclideanSpace ℝ (Fin 3) :=
    toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (chaseJac a bI bF β βF κ γ) with hJ
  have hJ3 : J * J * J = -(a + bF - bI * (β * κ - 1)) • (J * J)
      - (a * bF - bI * (β * κ - 1) * (a + bF)) • J
      - (a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF) • 1 := by
    rw [hJ, ← map_mul, ← map_mul, chaseJac_cubic]
    simp only [map_sub, map_smul, map_mul, map_one]
  have hJ' : ∀ X, J (J (J X)) = -((a + bF - bI * (β * κ - 1)) • J (J X))
      - (a * bF - bI * (β * κ - 1) * (a + bF)) • J X
      - (a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF) • X := by
    intro X
    have := congrArg (fun L : EuclideanSpace ℝ (Fin 3) →L[ℝ] EuclideanSpace ℝ (Fin 3) => L X) hJ3
    have h' : J (J (J X)) = (-(a + bF - bI * (β * κ - 1))) • J (J X)
        - (a * bF - bI * (β * κ - 1) * (a + bF)) • J X
        - (a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF) • X := this
    rw [h']; module
  have hC : 0 ≤ |bI| * (2 * β ^ 2 * (κ ^ 2 + γ ^ 2)) + |bF| * βF ^ 2 := by positivity
  obtain ⟨δ0, A, μ, hδ0, hA, hμ, H⟩ := stable_of_cubic J hJ' h2 h0 h (chaseRem bI bF β βF κ γ) hC
    one_pos (fun X _ => chaseRem_bound bI bF β βF κ γ X)
  refine ⟨δ0 / 3, A, μ, by positivity, hA, hμ, fun x z y hx0 hz0 hy0 hx hz hy t ht => ?_⟩
  have hstart : ‖(fun t => vec (x t) (z t) (y t)) 0‖ < δ0 := by
    have hs := norm_le_sum (vec (x 0) (z 0) (y 0))
    have e0 : vec (x 0) (z 0) (y 0) 0 = x 0 := by simp [vec]
    have e1 : vec (x 0) (z 0) (y 0) 1 = z 0 := by simp [vec]
    have e2 : vec (x 0) (z 0) (y 0) 2 = y 0 := by simp [vec]
    rw [e0, e1, e2] at hs
    show ‖vec (x 0) (z 0) (y 0)‖ < δ0
    linarith
  have := H (fun t => vec (x t) (z t) (y t)) hstart
    (fun s hs => hasDerivAt_vec (hx s hs) (hz s hs) (hy s hs)) t ht
  simpa [norm_sq_vec] using this

/-- **Proposition 13, the stable side, for the equations themselves.** If `A = bI (βκ - 1) < a bF / (a + bF)`
and `γ0 < γ < γ_mix`, every solution of the chase equations that starts near the even mix tends to it at an
exponential rate. -/
theorem chase_even_mix_stable {a bI bF β βF κ γ : ℝ} (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF)
    (hβ : 0 < β) (hβF : 0 < βF) (hγ : 0 < γ)
    (hA : bI * (β * κ - 1) * (a + bF) < a * bF) (hγ0 : (β * κ - 1) / (β * βF) < γ)
    (hmix : a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF
      < (a + bF - bI * (β * κ - 1)) * (a * bF - bI * (β * κ - 1) * (a + bF))) :
    ∃ δ0 A μ : ℝ, 0 < δ0 ∧ 0 ≤ A ∧ 0 < μ ∧
      ∀ x z y : ℝ → ℝ, |x 0| < δ0 → |z 0| < δ0 → |y 0| < δ0 →
        (∀ t, 0 ≤ t → HasDerivAt x (bI * (Real.tanh (β * (κ * x t - γ * y t)) - x t)) t) →
        (∀ t, 0 ≤ t → HasDerivAt z (a * (x t - z t)) t) →
        (∀ t, 0 ≤ t → HasDerivAt y (bF * (Real.tanh (βF * z t) - y t)) t) →
        ∀ t, 0 ≤ t → x t ^ 2 + z t ^ 2 + y t ^ 2
          ≤ A * (x 0 ^ 2 + z 0 ^ 2 + y 0 ^ 2) * Real.exp (-(μ * t)) := by
  have h0 : 0 < a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF := by
    have h1 : β * κ - 1 < γ * (β * βF) := by rwa [div_lt_iff₀ (by positivity)] at hγ0
    have h2 : a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF
        = a * bI * bF * (γ * (β * βF) - (β * κ - 1)) := by ring
    rw [h2]
    have : 0 < γ * (β * βF) - (β * κ - 1) := by linarith
    positivity
  have h2 : 0 < a + bF - bI * (β * κ - 1) := by
    by_contra hcon
    have h3 : a + bF ≤ bI * (β * κ - 1) := by linarith
    have h4 : (a + bF) * (a + bF) ≤ bI * (β * κ - 1) * (a + bF) :=
      mul_le_mul_of_nonneg_right h3 (by positivity)
    nlinarith [mul_pos ha hbF, sq_nonneg (a - bF)]
  exact chase_rest_stable ha hbI hbF hβ hβF hγ h2 h0 hmix

theorem chaseJac_cubic_apply (a bI bF β βF κ γ : ℝ) (X : EuclideanSpace ℝ (Fin 3)) :
    toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (chaseJac a bI bF β βF κ γ)
        (toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (chaseJac a bI bF β βF κ γ)
          (toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (chaseJac a bI bF β βF κ γ) X))
      = -((a + bF - bI * (β * κ - 1)) • toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (chaseJac a bI bF β βF κ γ)
            (toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (chaseJac a bI bF β βF κ γ) X))
        - (a * bF - bI * (β * κ - 1) * (a + bF))
            • toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (chaseJac a bI bF β βF κ γ) X
        - (a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF) • X := by
  set J := toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (chaseJac a bI bF β βF κ γ) with hJ
  have hJ3 : J * J * J = -(a + bF - bI * (β * κ - 1)) • (J * J)
      - (a * bF - bI * (β * κ - 1) * (a + bF)) • J
      - (a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF) • 1 := by
    rw [hJ, ← map_mul, ← map_mul, chaseJac_cubic]
    simp only [map_sub, map_smul, map_mul, map_one]
  have := congrArg (fun L : EuclideanSpace ℝ (Fin 3) →L[ℝ] EuclideanSpace ℝ (Fin 3) => L X) hJ3
  have h' : J (J (J X)) = (-(a + bF - bI * (β * κ - 1))) • J (J X)
      - (a * bF - bI * (β * κ - 1) * (a + bF)) • J X
      - (a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF) • X := this
  rw [h']; module

set_option maxHeartbeats 1600000 in
/-- **Below `γ0` the even mix is unstable** (the remaining case of Proposition 13, for the equations
themselves). If `γ < γ0 = (βκ - 1) / (β βF)`, there is an `ε > 0` such that arbitrarily close to the even mix
there are solutions of the chase equations that get at least `ε` from it in some coordinate. -/
theorem chase_even_mix_unstable_below {a bI bF β βF κ γ : ℝ} (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF)
    (hβ : 0 < β) (hβF : 0 < βF) (hγ : 0 < γ) (hγ0 : γ < (β * κ - 1) / (β * βF)) :
    ∃ ε : ℝ, 0 < ε ∧ ∀ δ : ℝ, 0 < δ → ∃ x z y : ℝ → ℝ,
      |x 0| < δ ∧ |z 0| < δ ∧ |y 0| < δ ∧
      (∀ t, HasDerivAt x (bI * (Real.tanh (β * (κ * x t - γ * y t)) - x t)) t) ∧
      (∀ t, HasDerivAt z (a * (x t - z t)) t) ∧
      (∀ t, HasDerivAt y (bF * (Real.tanh (βF * z t) - y t)) t) ∧
      ∃ t, 0 ≤ t ∧ (ε ≤ |x t| ∨ ε ≤ |z t| ∨ ε ≤ |y t|) := by
  have h0 : a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF < 0 := by
    have h1 : γ * (β * βF) < β * κ - 1 := by rwa [lt_div_iff₀ (by positivity)] at hγ0
    have h2 : a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF
        = -(a * bI * bF * ((β * κ - 1) - γ * (β * βF))) := by ring
    rw [h2]
    have : 0 < (β * κ - 1) - γ * (β * βF) := by linarith
    have : 0 < a * bI * bF * ((β * κ - 1) - γ * (β * βF)) := by positivity
    linarith
  have hcyc : ∀ τ Δ : ℝ,
      toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (chaseJac a bI bF β βF κ γ)
          (toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (chaseJac a bI bF β βF κ γ) (vec 0 0 1))
        - τ • toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (chaseJac a bI bF β βF κ γ) (vec 0 0 1)
        + Δ • vec 0 0 1 ≠ 0 := by
    intro τ Δ hzero
    have h1 := congrArg (fun v : EuclideanSpace ℝ (Fin 3) => v 1) hzero
    simp [vec, toEuclideanCLM_toLp, chaseJac, dotProduct, Fin.sum_univ_three] at h1
    rcases h1 with h | (h | h) | h <;> linarith
  have hC : 0 ≤ |bI| * (2 * β ^ 2 * (κ ^ 2 + γ ^ 2)) + |bF| * βF ^ 2 := by positivity
  obtain ⟨ε, hε, H⟩ := unstable_of_cubic_neg
    (toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (chaseJac a bI bF β βF κ γ))
    (chaseJac_cubic_apply a bI bF β βF κ γ) h0 (chaseRem bI bF β βF κ γ) hC one_pos
    (fun X _ => chaseRem_bound bI bF β βF κ γ X) (vec 0 0 1) hcyc
  refine ⟨ε / 3, by positivity, fun δ hδ => ?_⟩
  obtain ⟨X0, hX0, HX⟩ := H δ hδ
  obtain ⟨x, z, y, ex, ez, ey, hx, hz, hy⟩ :=
    Existence.chase_solution_exists a bI bF β βF κ γ (X0 0) (X0 1) (X0 2)
  refine ⟨x, z, y, by rw [ex]; exact lt_of_le_of_lt (abs_apply_le X0 0) hX0,
    by rw [ez]; exact lt_of_le_of_lt (abs_apply_le X0 1) hX0,
    by rw [ey]; exact lt_of_le_of_lt (abs_apply_le X0 2) hX0, hx, hz, hy, ?_⟩
  have hinit : (fun t => vec (x t) (z t) (y t)) 0 = X0 := by
    show vec (x 0) (z 0) (y 0) = X0
    rw [ex, ez, ey]
    ext i
    fin_cases i <;> simp [vec]
  obtain ⟨t, ht, hbig⟩ := HX _ hinit (fun s _ => hasDerivAt_vec (hx s) (hz s) (hy s))
  refine ⟨t, ht, ?_⟩
  have hs := norm_le_sum (vec (x t) (z t) (y t))
  have e0 : vec (x t) (z t) (y t) 0 = x t := by simp [vec]
  have e1' : vec (x t) (z t) (y t) 1 = z t := by simp [vec]
  have e2 : vec (x t) (z t) (y t) 2 = y t := by simp [vec]
  rw [e0, e1', e2] at hs
  by_contra hcon
  simp only [not_or, not_le] at hcon
  obtain ⟨g1, g2, g3⟩ := hcon
  have h5 : ε ≤ ‖vec (x t) (z t) (y t)‖ := hbig
  linarith

end Chase

end Crowding.Instability
