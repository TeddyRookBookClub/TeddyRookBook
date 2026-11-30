/-
Crowding Out the Good: the overshoot rule (Proposition 3) and the size of the peak (Proposition 4), proved
from the equations of motion.

The headcount model is  R' = a (q0 - c N - R),  N' = b (d (R - u0)⁺ - N).  A fresh start means N(0) = 0 and
R(0) = q0. Main result (`overshoot_iff`): from a fresh start the crowd rises above its long-run level N* at
some time if and only if
    (a - b)² < 4 a b G     (the approach rings)     or     a < b (1 + 2 G),
where G = c d.

How: with r = R - R*, n = N - N* the equations are linear as long as n ≤ 0, because reputation then stays above
its long-run level. If the roots λ₂ ≤ λ₁ of the linear part are real, w = n' - λ₂ n obeys w' = λ₁ w, so w keeps
its sign, and n e^{-λ₂ t} rises or falls for ever accordingly. If they are complex, the quantity
p sin ωt - m ω cos ωt (with m = n e^{σt}, p = m') is constant, which forces n to be positive by time π/ω.

The size of the peak (`peak_sq`): in the linear regime the energy p² + (a b (1 + G) - σ²) m² is constant. At a
moment when the crowd is momentarily constant, p = σ m, which gives (N - N*)² = N*² (G b / a) e^{-(a+b) t}.

The time of the peak when the approach rings (`first_peak_time`): the growth rate is a positive multiple of
sin(θ - ωt), so the first peak is at ωt = θ. With a = b this gives the closed form of the paper
(`equal_speeds_peak`).

When the approach does not ring (`first_peak_time_no_ring`): the same with sinh and cosh; a peak can exist only
if a + 2ν < b, and it is then at t = artanh (2ν / (b - a)) / ν. On the borderline (a - b)² = 4 a b G it is at t = 2 / (b - a)
(`first_peak_time_border`).

Checked with Lean 4.36.0 and Mathlib v4.36.0:   lake env lean Overshoot.lean
-/
import Mathlib.Analysis.Real.Sqrt
import Mathlib.Analysis.Calculus.Deriv.MeanValue
import Mathlib.Analysis.Calculus.Deriv.Slope
import Mathlib.Analysis.SpecialFunctions.ExpDeriv
import Mathlib.Analysis.SpecialFunctions.Trigonometric.Basic
import Mathlib.Analysis.SpecialFunctions.Trigonometric.Deriv
import Mathlib.Analysis.SpecialFunctions.Trigonometric.Inverse
import Mathlib.Analysis.SpecialFunctions.Trigonometric.DerivHyp
import Mathlib.Analysis.SpecialFunctions.Artanh
import Mathlib.Topology.Order.Compact
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Ring
import Mathlib.Tactic.LinearCombination

open Filter Topology Set

namespace Crowding.Overshoot

/-- How entry responds to a deviation `s` of reputation from the plateau. -/
def phi (d ρ s : ℝ) : ℝ := d * max (s + ρ) 0 - d * ρ

theorem phi_of_nonneg {d ρ s : ℝ} (hρ : 0 ≤ ρ) (hs : 0 ≤ s) : phi d ρ s = d * s := by
  unfold phi
  rw [max_eq_left (by linarith)]; ring

section Deviations

variable {a b c d ρ T0 : ℝ} {r n : ℝ → ℝ}

/-- While the crowd is not above its long-run level, reputation is not below its own. -/
theorem r_nonneg (ha : 0 < a) (hc : 0 < c) (hT0 : T0 < 0)
    (hr : ∀ t, T0 < t → HasDerivAt r (a * (-c * n t - r t)) t)
    (hr0 : 0 ≤ r 0) {t1 : ℝ} (hn : ∀ u, 0 ≤ u → u < t1 → n u ≤ 0) :
    ∀ u, 0 ≤ u → u ≤ t1 → 0 ≤ r u := by
  intro u hu0 hu1
  have hg : ∀ v, T0 < v → HasDerivAt (fun s => r s * Real.exp (a * s))
      (Real.exp (a * v) * (a * (-c * n v))) v := by
    intro v hv
    have h2 : HasDerivAt (fun s => Real.exp (a * s)) (Real.exp (a * v) * a) v :=
      (hasDerivAt_const_mul a).exp
    exact ((hr v hv).mul h2).congr_deriv (by ring)
  have hmono : MonotoneOn (fun s => r s * Real.exp (a * s)) (Icc 0 u) := by
    apply monotoneOn_of_deriv_nonneg (convex_Icc 0 u)
    · exact fun v hv => (hg v (lt_of_lt_of_le hT0 hv.1)).continuousAt.continuousWithinAt
    · exact fun v hv =>
        (hg v (lt_of_lt_of_le hT0 (interior_subset hv).1)).differentiableAt.differentiableWithinAt
    · intro v hv
      rw [interior_Icc] at hv
      rw [(hg v (lt_trans hT0 hv.1)).deriv]
      have h1 : n v ≤ 0 := hn v hv.1.le (lt_of_lt_of_le hv.2 hu1)
      have h2 : 0 ≤ -c * n v := by nlinarith
      exact mul_nonneg (Real.exp_pos _).le (mul_nonneg ha.le h2)
  have hle : r 0 * Real.exp (a * 0) ≤ r u * Real.exp (a * u) :=
    hmono (left_mem_Icc.mpr hu0) (right_mem_Icc.mpr hu0) hu0
  rw [mul_zero, Real.exp_zero, mul_one] at hle
  by_contra hcon
  have : r u * Real.exp (a * u) < 0 := mul_neg_of_neg_of_pos (not_le.mp hcon) (Real.exp_pos _)
  linarith

/-- So, while the crowd is not above its long-run level, its equation is linear. -/
theorem n_linear (ha : 0 < a) (hc : 0 < c) (hρ : 0 < ρ) (hT0 : T0 < 0)
    (hr : ∀ t, T0 < t → HasDerivAt r (a * (-c * n t - r t)) t)
    (hn : ∀ t, T0 < t → HasDerivAt n (b * (phi d ρ (r t) - n t)) t)
    (hr0 : 0 ≤ r 0) {t1 : ℝ} (hneg : ∀ u, 0 ≤ u → u < t1 → n u ≤ 0) :
    ∀ u, 0 ≤ u → u ≤ t1 → HasDerivAt n (b * (d * r u - n u)) u := by
  intro u hu0 hu1
  have h1 := r_nonneg ha hc hT0 hr hr0 hneg u hu0 hu1
  exact (hn u (lt_of_lt_of_le hT0 hu0)).congr_deriv (by rw [phi_of_nonneg hρ.le h1])

/-! ### Real roots -/

/-- With real roots `λ₂ = -σ - ν ≤ λ₁ = -σ + ν`: if `w = b d r - (b + λ₂) n` starts positive, the crowd rises
above its long-run level. -/
theorem real_overshoot (ha : 0 < a) (hc : 0 < c) (hρ : 0 < ρ) (hT0 : T0 < 0)
    (hr : ∀ t, T0 < t → HasDerivAt r (a * (-c * n t - r t)) t)
    (hn : ∀ t, T0 < t → HasDerivAt n (b * (phi d ρ (r t) - n t)) t)
    (hr0 : 0 ≤ r 0) (hn0 : n 0 ≤ 0) {ν : ℝ} (hν0 : 0 ≤ ν)
    (hν2 : ν ^ 2 = ((a + b) / 2) ^ 2 - a * b * (1 + c * d))
    (hw0 : 0 < b * d * r 0 - (b + (-((a + b) / 2) - ν)) * n 0) :
    ∃ t, 0 < t ∧ 0 < n t := by
  by_contra hcon
  have hneg : ∀ u, 0 ≤ u → n u ≤ 0 := by
    intro u hu
    rcases hu.lt_or_eq with h | h
    · by_contra hc'
      exact hcon ⟨u, h, not_le.mp hc'⟩
    · rw [← h]; exact hn0
  set l1 : ℝ := -((a + b) / 2) + ν with hl1
  set l2 : ℝ := -((a + b) / 2) - ν with hl2
  have hS : l1 + l2 = -(a + b) := by rw [hl1, hl2]; ring
  have hP : l1 * l2 = a * b * (1 + c * d) := by rw [hl1, hl2]; linear_combination (-1 : ℝ) * hν2
  set w0 : ℝ := b * d * r 0 - (b + l2) * n 0 with hw0def
  have hlin : ∀ u, 0 ≤ u → HasDerivAt n (b * (d * r u - n u)) u := fun u hu =>
    n_linear ha hc hρ hT0 hr hn hr0 (t1 := u + 1) (fun v hv _ => hneg v hv) u hu (by linarith)
  -- w = b d r - (b + l2) n obeys w' = l1 w
  have hw : ∀ u, 0 ≤ u → HasDerivAt (fun s => b * d * r s - (b + l2) * n s)
      (l1 * (b * d * r u - (b + l2) * n u)) u := by
    intro u hu
    have h1 := ((hr u (lt_of_lt_of_le hT0 hu)).const_mul (b * d)).fun_sub
      ((hlin u hu).const_mul (b + l2))
    refine h1.congr_deriv ?_
    linear_combination (-(b * d * r u) + b * n u) * hS + (n u) * hP
  -- w e^{-l1 t} does not decrease
  have hh : ∀ u, 0 ≤ u → HasDerivAt
      (fun s => (b * d * r s - (b + l2) * n s) * Real.exp (-l1 * s)) 0 u := by
    intro u hu
    have h2 : HasDerivAt (fun s => Real.exp (-l1 * s)) (Real.exp (-l1 * u) * (-l1)) u :=
      (hasDerivAt_const_mul (-l1)).exp
    exact ((hw u hu).mul h2).congr_deriv (by ring)
  have hwlow : ∀ t, 0 ≤ t → w0 ≤ (b * d * r t - (b + l2) * n t) * Real.exp (-l1 * t) := by
    intro t ht
    have hmono : MonotoneOn (fun s => (b * d * r s - (b + l2) * n s) * Real.exp (-l1 * s))
        (Icc 0 t) := by
      apply monotoneOn_of_deriv_nonneg (convex_Icc 0 t)
      · exact fun v hv => (hh v hv.1).continuousAt.continuousWithinAt
      · exact fun v hv => (hh v (interior_subset hv).1).differentiableAt.differentiableWithinAt
      · intro v hv
        rw [(hh v (interior_subset hv).1).deriv]
    have := hmono (left_mem_Icc.mpr ht) (right_mem_Icc.mpr ht) ht
    simpa [hw0def] using this
  -- n e^{-l2 t} - w0 t does not decrease
  have hk : ∀ u, 0 ≤ u → HasDerivAt (fun s => n s * Real.exp (-l2 * s) - w0 * s)
      (Real.exp (-l2 * u) * (b * d * r u - (b + l2) * n u) - w0) u := by
    intro u hu
    have h2 : HasDerivAt (fun s => Real.exp (-l2 * s)) (Real.exp (-l2 * u) * (-l2)) u :=
      (hasDerivAt_const_mul (-l2)).exp
    have h3 := ((hlin u hu).mul h2).fun_sub (hasDerivAt_const_mul w0)
    exact h3.congr_deriv (by ring)
  have hkpos : ∀ u, 0 ≤ u → 0 ≤ Real.exp (-l2 * u) * (b * d * r u - (b + l2) * n u) - w0 := by
    intro u hu
    have h1 := hwlow u hu
    have e : Real.exp (-l2 * u) = Real.exp (-l1 * u) * Real.exp (2 * ν * u) := by
      rw [← Real.exp_add]; congr 1; rw [hl1, hl2]; ring
    have h2 : 1 ≤ Real.exp (2 * ν * u) := Real.one_le_exp (by positivity)
    have h3 : 0 ≤ (b * d * r u - (b + l2) * n u) * Real.exp (-l1 * u) := le_trans hw0.le h1
    have h4 : (b * d * r u - (b + l2) * n u) * Real.exp (-l1 * u) * 1
        ≤ (b * d * r u - (b + l2) * n u) * Real.exp (-l1 * u) * Real.exp (2 * ν * u) :=
      mul_le_mul_of_nonneg_left h2 h3
    rw [e]
    have e2 : Real.exp (-l1 * u) * Real.exp (2 * ν * u) * (b * d * r u - (b + l2) * n u)
        = (b * d * r u - (b + l2) * n u) * Real.exp (-l1 * u) * Real.exp (2 * ν * u) := by ring
    rw [e2]; linarith
  set t : ℝ := -n 0 / w0 + 1 with ht
  have ht0 : 0 < t := by
    have : 0 ≤ -n 0 / w0 := div_nonneg (by linarith) hw0.le
    rw [ht]; linarith
  have hmono : MonotoneOn (fun s => n s * Real.exp (-l2 * s) - w0 * s) (Icc 0 t) := by
    apply monotoneOn_of_deriv_nonneg (convex_Icc 0 t)
    · exact fun v hv => (hk v hv.1).continuousAt.continuousWithinAt
    · exact fun v hv => (hk v (interior_subset hv).1).differentiableAt.differentiableWithinAt
    · intro v hv
      rw [(hk v (interior_subset hv).1).deriv]
      exact hkpos v (interior_subset hv).1
  have hle : n 0 * Real.exp (-l2 * 0) - w0 * 0 ≤ n t * Real.exp (-l2 * t) - w0 * t :=
    hmono (left_mem_Icc.mpr ht0.le) (right_mem_Icc.mpr ht0.le) ht0.le
  rw [mul_zero, Real.exp_zero, mul_one, mul_zero, sub_zero] at hle
  have hwt : w0 * t = -n 0 + w0 := by rw [ht]; field_simp
  have hpos : 0 < n t * Real.exp (-l2 * t) := by linarith
  have hnt : n t ≤ 0 := hneg t ht0.le
  have : n t * Real.exp (-l2 * t) ≤ 0 := mul_nonpos_of_nonpos_of_nonneg hnt (Real.exp_pos _).le
  linarith

/-- With real roots: if `w` does not start positive, the crowd never reaches its long-run level. -/
theorem real_no_overshoot (ha : 0 < a) (hc : 0 < c) (hρ : 0 < ρ) (hT0 : T0 < 0)
    (hr : ∀ t, T0 < t → HasDerivAt r (a * (-c * n t - r t)) t)
    (hn : ∀ t, T0 < t → HasDerivAt n (b * (phi d ρ (r t) - n t)) t)
    (hr0 : 0 ≤ r 0) (hn0 : n 0 < 0) {ν : ℝ}
    (hν2 : ν ^ 2 = ((a + b) / 2) ^ 2 - a * b * (1 + c * d))
    (hw0 : b * d * r 0 - (b + (-((a + b) / 2) - ν)) * n 0 ≤ 0) :
    ∀ t, 0 ≤ t → n t < 0 := by
  intro t1 ht1
  by_contra hcon
  have hnt1 : 0 ≤ n t1 := not_lt.mp hcon
  set l1 : ℝ := -((a + b) / 2) + ν with hl1
  set l2 : ℝ := -((a + b) / 2) - ν with hl2
  have hS : l1 + l2 = -(a + b) := by rw [hl1, hl2]; ring
  have hP : l1 * l2 = a * b * (1 + c * d) := by rw [hl1, hl2]; linear_combination (-1 : ℝ) * hν2
  -- the first moment at which n is not negative
  have cn : ContinuousOn n (Icc 0 t1) := fun u hu =>
    (hn u (lt_of_lt_of_le hT0 hu.1)).continuousAt.continuousWithinAt
  have hSclosed : IsClosed (Icc 0 t1 ∩ n ⁻¹' Ici 0) :=
    cn.preimage_isClosed_of_isClosed isClosed_Icc isClosed_Ici
  have hScompact : IsCompact (Icc 0 t1 ∩ n ⁻¹' Ici 0) :=
    isCompact_Icc.of_isClosed_subset hSclosed inter_subset_left
  have hne : (Icc 0 t1 ∩ n ⁻¹' Ici 0).Nonempty := ⟨t1, ⟨ht1, le_rfl⟩, hnt1⟩
  set τ := sInf (Icc 0 t1 ∩ n ⁻¹' Ici 0) with hτ
  have hτS : τ ∈ Icc 0 t1 ∩ n ⁻¹' Ici 0 := hScompact.sInf_mem hne
  have hτn : 0 ≤ n τ := hτS.2
  have hτmin : ∀ u ∈ Icc 0 t1 ∩ n ⁻¹' Ici 0, τ ≤ u := fun u hu => csInf_le hScompact.bddBelow hu
  have hτ0 : 0 ≤ τ := hτS.1.1
  have hbefore : ∀ u, 0 ≤ u → u < τ → n u ≤ 0 := by
    intro u hu1 hu2
    by_contra hc'
    have : τ ≤ u := hτmin u ⟨⟨hu1, le_trans hu2.le hτS.1.2⟩, (not_le.mp hc').le⟩
    linarith
  have hlin : ∀ u, 0 ≤ u → u ≤ τ → HasDerivAt n (b * (d * r u - n u)) u :=
    n_linear ha hc hρ hT0 hr hn hr0 hbefore
  have hw : ∀ u, 0 ≤ u → u ≤ τ → HasDerivAt (fun s => b * d * r s - (b + l2) * n s)
      (l1 * (b * d * r u - (b + l2) * n u)) u := by
    intro u hu hu'
    have h1 := ((hr u (lt_of_lt_of_le hT0 hu)).const_mul (b * d)).fun_sub
      ((hlin u hu hu').const_mul (b + l2))
    refine h1.congr_deriv ?_
    linear_combination (-(b * d * r u) + b * n u) * hS + (n u) * hP
  have hh : ∀ u, 0 ≤ u → u ≤ τ → HasDerivAt
      (fun s => (b * d * r s - (b + l2) * n s) * Real.exp (-l1 * s)) 0 u := by
    intro u hu hu'
    have h2 : HasDerivAt (fun s => Real.exp (-l1 * s)) (Real.exp (-l1 * u) * (-l1)) u :=
      (hasDerivAt_const_mul (-l1)).exp
    exact ((hw u hu hu').mul h2).congr_deriv (by ring)
  -- w stays ≤ 0 up to τ
  have hwle : ∀ u, 0 ≤ u → u ≤ τ → b * d * r u - (b + l2) * n u ≤ 0 := by
    intro u hu hu'
    have hanti : AntitoneOn (fun s => (b * d * r s - (b + l2) * n s) * Real.exp (-l1 * s))
        (Icc 0 u) := by
      apply antitoneOn_of_deriv_nonpos (convex_Icc 0 u)
      · exact fun v hv => (hh v hv.1 (le_trans hv.2 hu')).continuousAt.continuousWithinAt
      · exact fun v hv => (hh v (interior_subset hv).1
          (le_trans (interior_subset hv).2 hu')).differentiableAt.differentiableWithinAt
      · intro v hv
        rw [(hh v (interior_subset hv).1 (le_trans (interior_subset hv).2 hu')).deriv]
    have h1 : (b * d * r u - (b + l2) * n u) * Real.exp (-l1 * u)
        ≤ (b * d * r 0 - (b + l2) * n 0) * Real.exp (-l1 * 0) :=
      hanti (left_mem_Icc.mpr hu) (right_mem_Icc.mpr hu) hu
    rw [mul_zero, Real.exp_zero, mul_one] at h1
    by_contra hc'
    have := mul_pos (not_le.mp hc') (Real.exp_pos (-l1 * u))
    linarith
  -- so n e^{-l2 t} does not increase up to τ
  have hk : ∀ u, 0 ≤ u → u ≤ τ → HasDerivAt (fun s => n s * Real.exp (-l2 * s))
      (Real.exp (-l2 * u) * (b * d * r u - (b + l2) * n u)) u := by
    intro u hu hu'
    have h2 : HasDerivAt (fun s => Real.exp (-l2 * s)) (Real.exp (-l2 * u) * (-l2)) u :=
      (hasDerivAt_const_mul (-l2)).exp
    exact ((hlin u hu hu').mul h2).congr_deriv (by ring)
  have hanti : AntitoneOn (fun s => n s * Real.exp (-l2 * s)) (Icc 0 τ) := by
    apply antitoneOn_of_deriv_nonpos (convex_Icc 0 τ)
    · exact fun v hv => (hk v hv.1 hv.2).continuousAt.continuousWithinAt
    · exact fun v hv => (hk v (interior_subset hv).1
        (interior_subset hv).2).differentiableAt.differentiableWithinAt
    · intro v hv
      have hv' := interior_subset hv
      rw [(hk v hv'.1 hv'.2).deriv]
      exact mul_nonpos_of_nonneg_of_nonpos (Real.exp_pos _).le (hwle v hv'.1 hv'.2)
  have hle : n τ * Real.exp (-l2 * τ) ≤ n 0 * Real.exp (-l2 * 0) :=
    hanti (left_mem_Icc.mpr hτ0) (right_mem_Icc.mpr hτ0) hτ0
  rw [mul_zero, Real.exp_zero, mul_one] at hle
  have : 0 ≤ n τ * Real.exp (-l2 * τ) := mul_nonneg hτn (Real.exp_pos _).le
  linarith

/-! ### Complex roots -/

/-- With complex roots the crowd rises above its long-run level within time `π / ω`. -/
theorem complex_overshoot (ha : 0 < a) (hc : 0 < c) (hρ : 0 < ρ) (hT0 : T0 < 0)
    (hr : ∀ t, T0 < t → HasDerivAt r (a * (-c * n t - r t)) t)
    (hn : ∀ t, T0 < t → HasDerivAt n (b * (phi d ρ (r t) - n t)) t)
    (hr0 : 0 ≤ r 0) (hn0 : n 0 < 0) {ω : ℝ} (hω0 : 0 < ω)
    (hω2 : ω ^ 2 = a * b * (1 + c * d) - ((a + b) / 2) ^ 2) :
    ∃ t, 0 < t ∧ 0 < n t := by
  by_contra hcon
  have hneg : ∀ u, 0 ≤ u → n u ≤ 0 := by
    intro u hu
    rcases hu.lt_or_eq with h | h
    · by_contra hc'
      exact hcon ⟨u, h, not_le.mp hc'⟩
    · rw [← h]; exact hn0.le
  have hlin : ∀ u, 0 ≤ u → HasDerivAt n (b * (d * r u - n u)) u := fun u hu =>
    n_linear ha hc hρ hT0 hr hn hr0 (t1 := u + 1) (fun v hv _ => hneg v hv) u hu (by linarith)
  -- m = n e^{σt}, p = m'
  have hE : ∀ u : ℝ, HasDerivAt (fun s => Real.exp ((a + b) / 2 * s))
      (Real.exp ((a + b) / 2 * u) * ((a + b) / 2)) u := fun u =>
    (hasDerivAt_const_mul ((a + b) / 2)).exp
  have hm : ∀ u, 0 ≤ u → HasDerivAt (fun s => n s * Real.exp ((a + b) / 2 * s))
      ((b * d * r u - b * n u + (a + b) / 2 * n u) * Real.exp ((a + b) / 2 * u)) u := by
    intro u hu
    exact ((hlin u hu).mul (hE u)).congr_deriv (by ring)
  have hp : ∀ u, 0 ≤ u → HasDerivAt
      (fun s => (b * d * r s - b * n s + (a + b) / 2 * n s) * Real.exp ((a + b) / 2 * s))
      (-(ω ^ 2) * (n u * Real.exp ((a + b) / 2 * u))) u := by
    intro u hu
    have h1 := (((hr u (lt_of_lt_of_le hT0 hu)).const_mul (b * d)).fun_sub
      ((hlin u hu).const_mul b)).fun_add ((hlin u hu).const_mul ((a + b) / 2))
    refine (h1.mul (hE u)).congr_deriv ?_
    linear_combination (Real.exp ((a + b) / 2 * u) * n u) * hω2
  have hsin : ∀ u : ℝ, HasDerivAt (fun s => Real.sin (ω * s)) (Real.cos (ω * u) * ω) u := fun u =>
    (hasDerivAt_const_mul ω).sin
  have hcos : ∀ u : ℝ, HasDerivAt (fun s => Real.cos (ω * s)) (-Real.sin (ω * u) * ω) u := fun u =>
    (hasDerivAt_const_mul ω).cos
  -- W = p sin ωt - m ω cos ωt is constant
  have hW : ∀ u, 0 ≤ u → HasDerivAt
      (fun s => (b * d * r s - b * n s + (a + b) / 2 * n s) * Real.exp ((a + b) / 2 * s)
          * Real.sin (ω * s)
        - n s * Real.exp ((a + b) / 2 * s) * ω * Real.cos (ω * s)) 0 u := by
    intro u hu
    have h1 := ((hp u hu).mul (hsin u)).fun_sub ((((hm u hu).mul_const ω)).mul (hcos u))
    exact h1.congr_deriv (by ring)
  set t : ℝ := Real.pi / ω with ht
  have ht0 : 0 < t := div_pos Real.pi_pos hω0
  have hωt : ω * t = Real.pi := by rw [ht]; field_simp
  have hmono : MonotoneOn
      (fun s => (b * d * r s - b * n s + (a + b) / 2 * n s) * Real.exp ((a + b) / 2 * s)
          * Real.sin (ω * s)
        - n s * Real.exp ((a + b) / 2 * s) * ω * Real.cos (ω * s)) (Icc 0 t) := by
    apply monotoneOn_of_deriv_nonneg (convex_Icc 0 t)
    · exact fun v hv => (hW v hv.1).continuousAt.continuousWithinAt
    · exact fun v hv => (hW v (interior_subset hv).1).differentiableAt.differentiableWithinAt
    · intro v hv
      rw [(hW v (interior_subset hv).1).deriv]
  have hle := hmono (left_mem_Icc.mpr ht0.le) (right_mem_Icc.mpr ht0.le) ht0.le
  simp only [mul_zero, Real.sin_zero, Real.cos_zero, Real.exp_zero, mul_one, zero_sub, hωt,
    Real.sin_pi, Real.cos_pi] at hle
  -- hle : -(n 0 * ω) ≤ n t * e^{σt} * ω
  have hnt : n t ≤ 0 := hneg t ht0.le
  have h1 : n t * Real.exp ((a + b) / 2 * t) * ω ≤ 0 :=
    mul_nonpos_of_nonpos_of_nonneg
      (mul_nonpos_of_nonpos_of_nonneg hnt (Real.exp_pos _).le) hω0.le
  have h2 : 0 < -(n 0 * ω) := by nlinarith
  linarith

/-! ### The rule -/

/-- The overshoot rule in deviations from the plateau. A fresh start is `n 0 = -(d ρ)`, `r 0 = c (d ρ)`. -/
theorem overshoot_iff_deviations (ha : 0 < a) (hb : 0 < b) (hc : 0 < c) (hd : 0 < d) (hρ : 0 < ρ)
    (hT0 : T0 < 0)
    (hr : ∀ t, T0 < t → HasDerivAt r (a * (-c * n t - r t)) t)
    (hn : ∀ t, T0 < t → HasDerivAt n (b * (phi d ρ (r t) - n t)) t)
    (hr0 : r 0 = c * (d * ρ)) (hn0 : n 0 = -(d * ρ)) :
    (∃ t, 0 < t ∧ 0 < n t) ↔ ((a - b) ^ 2 < 4 * a * b * (c * d) ∨ a < b * (1 + 2 * (c * d))) := by
  have hdρ : 0 < d * ρ := mul_pos hd hρ
  have hr0' : 0 ≤ r 0 := by rw [hr0]; positivity
  have hn0' : n 0 < 0 := by rw [hn0]; linarith
  by_cases hring : (a - b) ^ 2 < 4 * a * b * (c * d)
  · -- complex roots: the crowd always overshoots
    have hpos : 0 < a * b * (1 + c * d) - ((a + b) / 2) ^ 2 := by nlinarith
    have hω0 : 0 < Real.sqrt (a * b * (1 + c * d) - ((a + b) / 2) ^ 2) := Real.sqrt_pos.mpr hpos
    have hω2 : Real.sqrt (a * b * (1 + c * d) - ((a + b) / 2) ^ 2) ^ 2
        = a * b * (1 + c * d) - ((a + b) / 2) ^ 2 := Real.sq_sqrt hpos.le
    exact ⟨fun _ => Or.inl hring,
      fun _ => complex_overshoot ha hc hρ hT0 hr hn hr0' hn0' hω0 hω2⟩
  · -- real roots
    have hDnn : 0 ≤ ((a + b) / 2) ^ 2 - a * b * (1 + c * d) := by nlinarith [not_lt.mp hring]
    set ν : ℝ := Real.sqrt (((a + b) / 2) ^ 2 - a * b * (1 + c * d)) with hν
    have hν0 : 0 ≤ ν := Real.sqrt_nonneg _
    have hν2 : ν ^ 2 = ((a + b) / 2) ^ 2 - a * b * (1 + c * d) := Real.sq_sqrt hDnn
    have hw0 : b * d * r 0 - (b + (-((a + b) / 2) - ν)) * n 0
        = d * ρ * ((b * (1 + 2 * (c * d)) - a) / 2 - ν) := by rw [hr0, hn0]; ring
    have hgap : ((b * (1 + 2 * (c * d)) - a) / 2) ^ 2 - ν ^ 2 = b ^ 2 * (c * d) * (1 + c * d) := by
      rw [hν2]; ring
    have hgap0 : 0 < b ^ 2 * (c * d) * (1 + c * d) := by positivity
    have key : 0 < (b * (1 + 2 * (c * d)) - a) / 2 - ν ↔ a < b * (1 + 2 * (c * d)) := by
      constructor
      · intro h; linarith
      · intro h
        have hh : 0 < (b * (1 + 2 * (c * d)) - a) / 2 := by linarith
        by_contra hc'
        have hle : (b * (1 + 2 * (c * d)) - a) / 2 ≤ ν := by linarith [not_lt.mp hc']
        have : ((b * (1 + 2 * (c * d)) - a) / 2) ^ 2 ≤ ν ^ 2 := pow_le_pow_left₀ hh.le hle 2
        linarith
    constructor
    · rintro ⟨t, ht, hnt⟩
      right
      by_contra hna
      have hw0le : b * d * r 0 - (b + (-((a + b) / 2) - ν)) * n 0 ≤ 0 := by
        rw [hw0]
        have : (b * (1 + 2 * (c * d)) - a) / 2 - ν ≤ 0 := by
          by_contra h'
          exact hna (key.mp (not_le.mp h'))
        exact mul_nonpos_of_nonneg_of_nonpos hdρ.le this
      have := real_no_overshoot ha hc hρ hT0 hr hn hr0' hn0' hν2 hw0le t ht.le
      linarith
    · rintro (h | h)
      · exact absurd h hring
      · have hw0pos : 0 < b * d * r 0 - (b + (-((a + b) / 2) - ν)) * n 0 := by
          rw [hw0]; exact mul_pos hdρ (key.mpr h)
        exact real_overshoot ha hc hρ hT0 hr hn hr0' hn0'.le hν0 hν2 hw0pos

/-! ### The size of the peak -/

/-- **The peak formula, in deviations.** From a fresh start, as long as reputation has stayed above the
alternative (`r + ρ ≥ 0`, the linear regime), at any moment when the crowd is momentarily constant
(`d r = n`: a peak or a trough) its squared distance from the long-run level is `(d ρ)² (b G / a) e^{-(a+b) t}`. -/
theorem peak_sq_deviations (ha : 0 < a) (hb : 0 < b) (hc : 0 < c) (hd : 0 < d) (hT0 : T0 < 0)
    (hr : ∀ t, T0 < t → HasDerivAt r (a * (-c * n t - r t)) t)
    (hn : ∀ t, T0 < t → HasDerivAt n (b * (phi d ρ (r t) - n t)) t)
    (hr0 : r 0 = c * (d * ρ)) (hn0 : n 0 = -(d * ρ)) {t : ℝ} (ht : 0 ≤ t)
    (hreg : ∀ u, 0 ≤ u → u ≤ t → 0 ≤ r u + ρ) (hcrit : d * r t = n t) :
    n t ^ 2 * Real.exp ((a + b) * t) = (d * ρ) ^ 2 * (b * (c * d) / a) := by
  have hlin : ∀ u, 0 ≤ u → u ≤ t → HasDerivAt n (b * (d * r u - n u)) u := by
    intro u hu hu'
    refine (hn u (lt_of_lt_of_le hT0 hu)).congr_deriv ?_
    unfold phi
    rw [max_eq_left (hreg u hu hu')]; ring
  have hE : ∀ u : ℝ, HasDerivAt (fun s => Real.exp ((a + b) / 2 * s))
      (Real.exp ((a + b) / 2 * u) * ((a + b) / 2)) u := fun u =>
    (hasDerivAt_const_mul ((a + b) / 2)).exp
  -- m = n e^{σt}, p = m', and p' = -Ω m with Ω = a b (1 + G) - σ²
  have hm : ∀ u, 0 ≤ u → u ≤ t → HasDerivAt (fun s => n s * Real.exp ((a + b) / 2 * s))
      ((b * d * r u - b * n u + (a + b) / 2 * n u) * Real.exp ((a + b) / 2 * u)) u := by
    intro u hu hu'
    exact ((hlin u hu hu').mul (hE u)).congr_deriv (by ring)
  have hp : ∀ u, 0 ≤ u → u ≤ t → HasDerivAt
      (fun s => (b * d * r s - b * n s + (a + b) / 2 * n s) * Real.exp ((a + b) / 2 * s))
      (-(a * b * (1 + c * d) - ((a + b) / 2) ^ 2) * (n u * Real.exp ((a + b) / 2 * u))) u := by
    intro u hu hu'
    have h1 := (((hr u (lt_of_lt_of_le hT0 hu)).const_mul (b * d)).fun_sub
      ((hlin u hu hu').const_mul b)).fun_add ((hlin u hu hu').const_mul ((a + b) / 2))
    exact (h1.mul (hE u)).congr_deriv (by ring)
  -- the energy p² + Ω m² is constant
  have hEn : ∀ u, 0 ≤ u → u ≤ t → HasDerivAt
      (fun s => ((b * d * r s - b * n s + (a + b) / 2 * n s) * Real.exp ((a + b) / 2 * s))
          * ((b * d * r s - b * n s + (a + b) / 2 * n s) * Real.exp ((a + b) / 2 * s))
        + (a * b * (1 + c * d) - ((a + b) / 2) ^ 2)
          * ((n s * Real.exp ((a + b) / 2 * s)) * (n s * Real.exp ((a + b) / 2 * s)))) 0 u := by
    intro u hu hu'
    have h1 := ((hp u hu hu').mul (hp u hu hu')).fun_add
      (((hm u hu hu').mul (hm u hu hu')).const_mul (a * b * (1 + c * d) - ((a + b) / 2) ^ 2))
    exact h1.congr_deriv (by ring)
  have hmono : MonotoneOn
      (fun s => ((b * d * r s - b * n s + (a + b) / 2 * n s) * Real.exp ((a + b) / 2 * s))
          * ((b * d * r s - b * n s + (a + b) / 2 * n s) * Real.exp ((a + b) / 2 * s))
        + (a * b * (1 + c * d) - ((a + b) / 2) ^ 2)
          * ((n s * Real.exp ((a + b) / 2 * s)) * (n s * Real.exp ((a + b) / 2 * s)))) (Icc 0 t) := by
    apply monotoneOn_of_deriv_nonneg (convex_Icc 0 t)
    · exact fun v hv => (hEn v hv.1 hv.2).continuousAt.continuousWithinAt
    · exact fun v hv => (hEn v (interior_subset hv).1
        (interior_subset hv).2).differentiableAt.differentiableWithinAt
    · intro v hv
      rw [(hEn v (interior_subset hv).1 (interior_subset hv).2).deriv]
  have hanti : AntitoneOn
      (fun s => ((b * d * r s - b * n s + (a + b) / 2 * n s) * Real.exp ((a + b) / 2 * s))
          * ((b * d * r s - b * n s + (a + b) / 2 * n s) * Real.exp ((a + b) / 2 * s))
        + (a * b * (1 + c * d) - ((a + b) / 2) ^ 2)
          * ((n s * Real.exp ((a + b) / 2 * s)) * (n s * Real.exp ((a + b) / 2 * s)))) (Icc 0 t) := by
    apply antitoneOn_of_deriv_nonpos (convex_Icc 0 t)
    · exact fun v hv => (hEn v hv.1 hv.2).continuousAt.continuousWithinAt
    · exact fun v hv => (hEn v (interior_subset hv).1
        (interior_subset hv).2).differentiableAt.differentiableWithinAt
    · intro v hv
      rw [(hEn v (interior_subset hv).1 (interior_subset hv).2).deriv]
  have h1 := hmono (left_mem_Icc.mpr ht) (right_mem_Icc.mpr ht) ht
  have h2 := hanti (left_mem_Icc.mpr ht) (right_mem_Icc.mpr ht) ht
  simp only [mul_zero, Real.exp_zero, mul_one] at h1 h2
  rw [hr0, hn0] at h1 h2
  -- e^{σt} e^{σt} = e^{(a+b)t}
  have hexp : Real.exp ((a + b) / 2 * t) * Real.exp ((a + b) / 2 * t) = Real.exp ((a + b) * t) := by
    rw [← Real.exp_add]; congr 1; ring
  -- at the critical moment p = σ m, so the energy is a b (1 + G) m²
  have hEt : ((b * d * r t - b * n t + (a + b) / 2 * n t) * Real.exp ((a + b) / 2 * t))
        * ((b * d * r t - b * n t + (a + b) / 2 * n t) * Real.exp ((a + b) / 2 * t))
      + (a * b * (1 + c * d) - ((a + b) / 2) ^ 2)
        * ((n t * Real.exp ((a + b) / 2 * t)) * (n t * Real.exp ((a + b) / 2 * t)))
      = a * b * (1 + c * d) * (n t ^ 2 * Real.exp ((a + b) * t)) := by
    have e : b * d * r t = b * n t := by rw [← hcrit]; ring
    rw [e, ← hexp]; ring
  have hE0 : (b * d * (c * (d * ρ)) - b * -(d * ρ) + (a + b) / 2 * -(d * ρ))
        * (b * d * (c * (d * ρ)) - b * -(d * ρ) + (a + b) / 2 * -(d * ρ))
      + (a * b * (1 + c * d) - ((a + b) / 2) ^ 2) * (-(d * ρ) * -(d * ρ))
      = a * b * (1 + c * d) * ((d * ρ) ^ 2 * (b * (c * d) / a)) := by
    field_simp
    ring
  have hkey : a * b * (1 + c * d) * (n t ^ 2 * Real.exp ((a + b) * t))
      = a * b * (1 + c * d) * ((d * ρ) ^ 2 * (b * (c * d) / a)) := by
    rw [← hEt, ← hE0]
    exact le_antisymm h2 h1
  have hpos : 0 < a * b * (1 + c * d) := by positivity
  exact mul_left_cancel₀ hpos.ne' hkey

end Deviations

/-- **Proposition 3 (the overshoot rule).** From a fresh start, `N 0 = 0` and `R 0 = q0`, the crowd rises
above its long-run level `N* = d (q0 - u0) / (1 + G)` at some time if and only if the approach rings,
`(a - b)² < 4 a b G`, or `a < b (1 + 2 G)`. -/
theorem overshoot_iff {a b c d q0 u0 T0 : ℝ} {R N : ℝ → ℝ} (ha : 0 < a) (hb : 0 < b) (hc : 0 < c)
    (hd : 0 < d) (hq : u0 < q0) (hT0 : T0 < 0)
    (hR : ∀ t, T0 < t → HasDerivAt R (a * (q0 - c * N t - R t)) t)
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (d * max (R t - u0) 0 - N t)) t)
    (hN0 : N 0 = 0) (hR0 : R 0 = q0) :
    (∃ t, 0 < t ∧ d * (q0 - u0) / (1 + c * d) < N t) ↔
      ((a - b) ^ 2 < 4 * a * b * (c * d) ∨ a < b * (1 + 2 * (c * d))) := by
  set ρ : ℝ := (q0 - u0) / (1 + c * d) with hρdef
  have hpos : 0 < 1 + c * d := by positivity
  have hρ : 0 < ρ := div_pos (sub_pos.mpr hq) hpos
  have hρeq : ρ * (1 + c * d) = q0 - u0 := by rw [hρdef]; field_simp
  have hr : ∀ t, T0 < t → HasDerivAt (fun s => R s - (u0 + ρ))
      (a * (-c * (fun s => N s - d * ρ) t - (fun s => R s - (u0 + ρ)) t)) t := by
    intro t ht
    refine ((hR t ht).sub_const (u0 + ρ)).congr_deriv ?_
    show a * (q0 - c * N t - R t) = a * (-c * (N t - d * ρ) - (R t - (u0 + ρ)))
    linear_combination (-a) * hρeq
  have hn : ∀ t, T0 < t → HasDerivAt (fun s => N s - d * ρ)
      (b * (phi d ρ ((fun s => R s - (u0 + ρ)) t) - (fun s => N s - d * ρ) t)) t := by
    intro t ht
    refine ((hN t ht).sub_const (d * ρ)).congr_deriv ?_
    show b * (d * max (R t - u0) 0 - N t) = b * (phi d ρ (R t - (u0 + ρ)) - (N t - d * ρ))
    unfold phi
    have e : R t - (u0 + ρ) + ρ = R t - u0 := by ring
    rw [e]; ring
  have hr0 : (fun s => R s - (u0 + ρ)) 0 = c * (d * ρ) := by
    show R 0 - (u0 + ρ) = c * (d * ρ)
    rw [hR0]; linear_combination (-1 : ℝ) * hρeq
  have hn0 : (fun s => N s - d * ρ) 0 = -(d * ρ) := by
    show N 0 - d * ρ = -(d * ρ)
    rw [hN0]; ring
  have key := overshoot_iff_deviations ha hb hc hd hρ hT0 hr hn hr0 hn0
  have e : d * (q0 - u0) / (1 + c * d) = d * ρ := by rw [hρdef]; ring
  rw [e, ← key]
  constructor
  · rintro ⟨t, ht, h⟩
    exact ⟨t, ht, by show 0 < N t - d * ρ; linarith⟩
  · rintro ⟨t, ht, h⟩
    have h' : 0 < N t - d * ρ := h
    exact ⟨t, ht, by linarith⟩

/-- **Proposition 4 (the size of the peak).** From a fresh start, as long as reputation has stayed at or above
the alternative, at any moment when the crowd is momentarily constant (`d (R - u0) = N`: a peak or a trough)
its distance from the long-run level `N*` satisfies `(N - N*)² = N*² (G b / a) e^{-(a+b) t}`. At the first
peak, where `N > N*`, this is `N = N* (1 + √(G b / a) e^{-σ t})` with `σ = (a + b) / 2`. -/
theorem peak_sq {a b c d q0 u0 T0 : ℝ} {R N : ℝ → ℝ} (ha : 0 < a) (hb : 0 < b) (hc : 0 < c)
    (hd : 0 < d) (hT0 : T0 < 0)
    (hR : ∀ t, T0 < t → HasDerivAt R (a * (q0 - c * N t - R t)) t)
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (d * max (R t - u0) 0 - N t)) t)
    (hN0 : N 0 = 0) (hR0 : R 0 = q0) {t : ℝ} (ht : 0 ≤ t)
    (hreg : ∀ u, 0 ≤ u → u ≤ t → u0 ≤ R u) (hcrit : d * (R t - u0) = N t) :
    (N t - d * (q0 - u0) / (1 + c * d)) ^ 2 * Real.exp ((a + b) * t)
      = (d * (q0 - u0) / (1 + c * d)) ^ 2 * (b * (c * d) / a) := by
  set ρ : ℝ := (q0 - u0) / (1 + c * d) with hρdef
  have hpos : 0 < 1 + c * d := by positivity
  have hρeq : ρ * (1 + c * d) = q0 - u0 := by rw [hρdef]; field_simp
  have hr : ∀ t, T0 < t → HasDerivAt (fun s => R s - (u0 + ρ))
      (a * (-c * (fun s => N s - d * ρ) t - (fun s => R s - (u0 + ρ)) t)) t := by
    intro t ht
    refine ((hR t ht).sub_const (u0 + ρ)).congr_deriv ?_
    show a * (q0 - c * N t - R t) = a * (-c * (N t - d * ρ) - (R t - (u0 + ρ)))
    linear_combination (-a) * hρeq
  have hn : ∀ t, T0 < t → HasDerivAt (fun s => N s - d * ρ)
      (b * (phi d ρ ((fun s => R s - (u0 + ρ)) t) - (fun s => N s - d * ρ) t)) t := by
    intro t ht
    refine ((hN t ht).sub_const (d * ρ)).congr_deriv ?_
    show b * (d * max (R t - u0) 0 - N t) = b * (phi d ρ (R t - (u0 + ρ)) - (N t - d * ρ))
    unfold phi
    have e : R t - (u0 + ρ) + ρ = R t - u0 := by ring
    rw [e]; ring
  have hr0 : (fun s => R s - (u0 + ρ)) 0 = c * (d * ρ) := by
    show R 0 - (u0 + ρ) = c * (d * ρ)
    rw [hR0]; linear_combination (-1 : ℝ) * hρeq
  have hn0 : (fun s => N s - d * ρ) 0 = -(d * ρ) := by
    show N 0 - d * ρ = -(d * ρ)
    rw [hN0]; ring
  have e : d * (q0 - u0) / (1 + c * d) = d * ρ := by rw [hρdef]; ring
  rw [e]
  exact peak_sq_deviations (r := fun s => R s - (u0 + ρ)) (n := fun s => N s - d * ρ) ha hb hc hd hT0
    hr hn hr0 hn0 ht
    (fun u hu hu' => by show 0 ≤ R u - (u0 + ρ) + ρ; linarith [hreg u hu hu'])
    (by show d * (R t - (u0 + ρ)) = N t - d * ρ; linarith)

/-- **The peak, in the form of the paper.** At such a moment with the crowd above its long-run level,
`N = N* (1 + √(G b / a) e^{-σ t})`, where `σ = (a + b) / 2`. -/
theorem peak_value {a b c d q0 u0 T0 : ℝ} {R N : ℝ → ℝ} (ha : 0 < a) (hb : 0 < b) (hc : 0 < c)
    (hd : 0 < d) (hq : u0 < q0) (hT0 : T0 < 0)
    (hR : ∀ t, T0 < t → HasDerivAt R (a * (q0 - c * N t - R t)) t)
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (d * max (R t - u0) 0 - N t)) t)
    (hN0 : N 0 = 0) (hR0 : R 0 = q0) {t : ℝ} (ht : 0 ≤ t)
    (hreg : ∀ u, 0 ≤ u → u ≤ t → u0 ≤ R u) (hcrit : d * (R t - u0) = N t)
    (habove : d * (q0 - u0) / (1 + c * d) < N t) :
    N t = d * (q0 - u0) / (1 + c * d)
      * (1 + Real.sqrt (b * (c * d) / a) * Real.exp (-((a + b) / 2) * t)) := by
  have h := peak_sq ha hb hc hd hT0 hR hN hN0 hR0 ht hreg hcrit
  set Ns : ℝ := d * (q0 - u0) / (1 + c * d) with hNs
  have hNs0 : 0 ≤ Ns := by
    have : 0 < q0 - u0 := sub_pos.mpr hq
    rw [hNs]; positivity
  have hg : 0 ≤ b * (c * d) / a := by positivity
  have hsq : Real.sqrt (b * (c * d) / a) ^ 2 = b * (c * d) / a := Real.sq_sqrt hg
  have he1 : Real.exp ((a + b) * t) * Real.exp (-((a + b) * t)) = 1 := by
    rw [← Real.exp_add]; simp
  have he2 : Real.exp (-((a + b) / 2) * t) ^ 2 = Real.exp (-((a + b) * t)) := by
    rw [sq, ← Real.exp_add]; congr 1; ring
  -- (N - N*)² = (N* √(Gb/a) e^{-σt})²
  have hX : (N t - Ns) ^ 2 = (Ns * Real.sqrt (b * (c * d) / a) * Real.exp (-((a + b) / 2) * t)) ^ 2 := by
    have h1 : (N t - Ns) ^ 2 = (N t - Ns) ^ 2 * Real.exp ((a + b) * t) * Real.exp (-((a + b) * t)) := by
      rw [mul_assoc, he1, mul_one]
    rw [h1, h, mul_pow, mul_pow, hsq, he2]
  have hXpos : 0 ≤ N t - Ns := by linarith
  have hYpos : 0 ≤ Ns * Real.sqrt (b * (c * d) / a) * Real.exp (-((a + b) / 2) * t) :=
    mul_nonneg (mul_nonneg hNs0 (Real.sqrt_nonneg _)) (Real.exp_pos _).le
  have hXY := (pow_left_inj₀ hXpos hYpos (by norm_num : (2 : ℕ) ≠ 0)).mp hX
  linarith

/-- **Up to the first peak the equations are linear.** From a fresh start, if the crowd is still growing at
every moment before `t` and is momentarily constant at `t`, then reputation has stayed at or above the
alternative on `[0, t]`. -/
theorem regime_before_first_peak {b d q0 u0 T0 : ℝ} {R N : ℝ → ℝ} (hb : 0 < b)
    (hq : u0 < q0) (hT0 : T0 < 0)
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (d * max (R t - u0) 0 - N t)) t)
    (hN0 : N 0 = 0) (hR0 : R 0 = q0) {t : ℝ} (ht : 0 ≤ t)
    (hrise : ∀ u, 0 ≤ u → u < t → N u < d * max (R u - u0) 0)
    (hcrit : d * max (R t - u0) 0 = N t) : ∀ u, 0 ≤ u → u ≤ t → u0 ≤ R u := by
  have hcont : ContinuousOn N (Icc 0 t) := fun u hu =>
    (hN u (lt_of_lt_of_le hT0 hu.1)).continuousAt.continuousWithinAt
  have hstrict : StrictMonoOn N (Icc 0 t) := by
    apply strictMonoOn_of_deriv_pos (convex_Icc 0 t) hcont
    intro u hu
    rw [interior_Icc] at hu
    rw [(hN u (lt_trans hT0 hu.1)).deriv]
    have := hrise u hu.1.le hu.2
    exact mul_pos hb (by linarith)
  -- the crowd is not negative on [0, t]
  have hNnn : ∀ u, 0 ≤ u → u ≤ t → 0 ≤ N u := by
    intro u hu hu'
    have := hstrict.monotoneOn (left_mem_Icc.mpr ht) ⟨hu, hu'⟩ hu
    rw [hN0] at this
    exact this
  intro u hu hu'
  rcases hu'.lt_or_eq with hlt | heq
  · -- before t: d (R - u0)⁺ > N ≥ 0
    have h1 := hrise u hu hlt
    have h2 := hNnn u hu hu'
    by_contra hc
    have hmax : max (R u - u0) 0 = 0 := max_eq_right (by linarith [not_le.mp hc])
    rw [hmax, mul_zero] at h1
    linarith
  · -- at t
    rw [heq]
    rcases ht.lt_or_eq with htpos | ht0
    · have hNt : 0 < N t := by
        have := hstrict (left_mem_Icc.mpr ht) (right_mem_Icc.mpr ht) htpos
        rw [hN0] at this
        exact this
      by_contra hc
      have hmax : max (R t - u0) 0 = 0 := max_eq_right (by linarith [not_le.mp hc])
      rw [hmax, mul_zero] at hcrit
      linarith
    · rw [← ht0, hR0]; exact hq.le

/-- **Proposition 4 (the peak), for the first peak.** From a fresh start, let `t` be the first moment at which
the crowd stops growing. If the crowd is then above its long-run level `N*`, it equals
`N* (1 + √(G b / a) e^{-σ t})` with `σ = (a + b) / 2`. -/
theorem first_peak_value {a b c d q0 u0 T0 : ℝ} {R N : ℝ → ℝ} (ha : 0 < a) (hb : 0 < b) (hc : 0 < c)
    (hd : 0 < d) (hq : u0 < q0) (hT0 : T0 < 0)
    (hR : ∀ t, T0 < t → HasDerivAt R (a * (q0 - c * N t - R t)) t)
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (d * max (R t - u0) 0 - N t)) t)
    (hN0 : N 0 = 0) (hR0 : R 0 = q0) {t : ℝ} (ht : 0 ≤ t)
    (hrise : ∀ u, 0 ≤ u → u < t → N u < d * max (R u - u0) 0)
    (hcrit : d * max (R t - u0) 0 = N t)
    (habove : d * (q0 - u0) / (1 + c * d) < N t) :
    N t = d * (q0 - u0) / (1 + c * d)
      * (1 + Real.sqrt (b * (c * d) / a) * Real.exp (-((a + b) / 2) * t)) := by
  have hreg := regime_before_first_peak hb hq hT0 hN hN0 hR0 ht hrise hcrit
  have hRt : u0 ≤ R t := hreg t ht le_rfl
  have hcrit' : d * (R t - u0) = N t := by
    rw [max_eq_left (by linarith)] at hcrit
    exact hcrit
  exact peak_value ha hb hc hd hq hT0 hR hN hN0 hR0 ht hreg hcrit' habove

/-- **At its first peak the crowd is above its long-run level.** From a fresh start, if the crowd is still
growing at every moment before `t` and is momentarily constant at `t`, then `N t > N*`. -/
theorem first_peak_above {a b c d q0 u0 T0 : ℝ} {R N : ℝ → ℝ} (ha : 0 < a) (hb : 0 < b) (hc : 0 < c)
    (hd : 0 < d) (hq : u0 < q0) (hT0 : T0 < 0)
    (hR : ∀ t, T0 < t → HasDerivAt R (a * (q0 - c * N t - R t)) t)
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (d * max (R t - u0) 0 - N t)) t)
    (hN0 : N 0 = 0) (hR0 : R 0 = q0) {t : ℝ} (ht : 0 ≤ t)
    (hrise : ∀ u, 0 ≤ u → u < t → N u < d * max (R u - u0) 0)
    (hcrit : d * max (R t - u0) 0 = N t) :
    d * (q0 - u0) / (1 + c * d) < N t := by
  have hpos : 0 < 1 + c * d := by positivity
  have hq' : 0 < q0 - u0 := sub_pos.mpr hq
  -- t is positive: at time 0 the crowd is growing
  have htpos : 0 < t := by
    rcases ht.lt_or_eq with h | h
    · exact h
    · exfalso
      rw [← h, hR0, hN0, max_eq_left hq'.le] at hcrit
      have : 0 < d * (q0 - u0) := mul_pos hd hq'
      linarith
  have htT : T0 < t := lt_trans hT0 htpos
  have hreg := regime_before_first_peak hb hq hT0 hN hN0 hR0 ht hrise hcrit
  -- the crowd is positive at t, so reputation is strictly above the alternative there
  have hNt : 0 < N t := by
    have hcont : ContinuousOn N (Icc 0 t) := fun u hu =>
      (hN u (lt_of_lt_of_le hT0 hu.1)).continuousAt.continuousWithinAt
    have hstrict : StrictMonoOn N (Icc 0 t) := by
      apply strictMonoOn_of_deriv_pos (convex_Icc 0 t) hcont
      intro u hu
      rw [interior_Icc] at hu
      rw [(hN u (lt_trans hT0 hu.1)).deriv]
      have := hrise u hu.1.le hu.2
      exact mul_pos hb (by linarith)
    have := hstrict (left_mem_Icc.mpr ht) (right_mem_Icc.mpr ht) htpos
    rw [hN0] at this
    exact this
  have hRt : u0 < R t := by
    by_contra hcon
    rw [max_eq_right (by linarith [not_lt.mp hcon]), mul_zero] at hcrit
    linarith
  have hcrit' : d * (R t - u0) = N t := by
    rw [max_eq_left (by linarith)] at hcrit
    exact hcrit
  -- the crowd is not exactly at its long-run level, by the peak formula
  have hsq := peak_sq ha hb hc hd hT0 hR hN hN0 hR0 ht hreg hcrit'
  set Ns : ℝ := d * (q0 - u0) / (1 + c * d) with hNs
  have hNs0 : 0 < Ns := by rw [hNs]; positivity
  have hNseq : Ns * (1 + c * d) = d * (q0 - u0) := by rw [hNs]; field_simp
  by_contra hcon
  have hle : N t ≤ Ns := not_lt.mp hcon
  have hne : N t ≠ Ns := by
    intro heq
    rw [heq, sub_self] at hsq
    have h1 : 0 < Ns ^ 2 * (b * (c * d) / a) := by positivity
    have h2 : (0 : ℝ) ^ 2 * Real.exp ((a + b) * t) = 0 := by ring
    linarith
  have hlt : N t < Ns := lt_of_le_of_ne hle hne
  -- then the growth rate g = N' has positive derivative at t, although g > 0 before t and g = 0 at t
  have hevR : ∀ᶠ u in 𝓝 t, u0 < R u := (hR t htT).continuousAt.eventually (lt_mem_nhds hRt)
  have hgeq : (fun u => b * (d * max (R u - u0) 0 - N u)) =ᶠ[𝓝 t]
      fun u => b * (d * (R u - u0) - N u) := by
    filter_upwards [hevR] with u hu
    rw [max_eq_left (by linarith)]
  have hlinear : HasDerivAt (fun u => b * (d * (R u - u0) - N u))
      (b * (d * (a * (q0 - c * N t - R t)) - b * (d * max (R t - u0) 0 - N t))) t :=
    ((((hR t htT).sub_const u0).const_mul d).fun_sub (hN t htT)).const_mul b
  have hg := hlinear.congr_of_eventuallyEq hgeq
  have hgt0 : b * (d * max (R t - u0) 0 - N t) = 0 := by rw [hcrit]; ring
  have hgpos : 0 < b * (d * (a * (q0 - c * N t - R t)) - b * (d * max (R t - u0) 0 - N t)) := by
    rw [hgt0, sub_zero]
    -- q0 - c N - R = ((1 + c d) / d) (N* - N) > 0
    have hRexp : R t = u0 + N t / d := by
      have : d * (R t - u0) = N t := hcrit'
      field_simp
      linarith
    have h1 : d * (q0 - c * N t - R t) = (1 + c * d) * (Ns - N t) := by
      rw [hRexp]
      have : d * (q0 - c * N t - (u0 + N t / d)) = d * (q0 - u0) - (1 + c * d) * N t := by
        field_simp; ring
      rw [this, ← hNseq]; ring
    have h2 : 0 < (1 + c * d) * (Ns - N t) := mul_pos hpos (by linarith)
    have h3 : 0 < d * (q0 - c * N t - R t) := by rw [h1]; exact h2
    have h4 : d * (a * (q0 - c * N t - R t)) = a * (d * (q0 - c * N t - R t)) := by ring
    rw [h4]
    positivity
  have hslope : Tendsto (slope (fun u => b * (d * max (R u - u0) 0 - N u)) t) (𝓝[<] t)
      (𝓝 (b * (d * (a * (q0 - c * N t - R t)) - b * (d * max (R t - u0) 0 - N t)))) :=
    (hasDerivAt_iff_tendsto_slope.mp hg).mono_left
      (nhdsWithin_mono _ fun u (hu : u < t) => ne_of_lt hu)
  have hev1 : ∀ᶠ u in 𝓝[<] t, 0 < slope (fun u => b * (d * max (R u - u0) 0 - N u)) t u :=
    hslope.eventually (lt_mem_nhds hgpos)
  have hev2 : ∀ᶠ u in 𝓝[<] t, u ∈ Ioo 0 t := Ioo_mem_nhdsLT htpos
  obtain ⟨u, hu1, hu2⟩ := (hev1.and hev2).exists
  rw [slope_def_field, hgt0, sub_zero] at hu1
  have hgu : 0 < b * (d * max (R u - u0) 0 - N u) :=
    mul_pos hb (by linarith [hrise u hu2.1.le hu2.2])
  have hneg : b * (d * max (R u - u0) 0 - N u) / (u - t) < 0 :=
    div_neg_of_pos_of_neg hgu (by linarith [hu2.2])
  linarith

/-- **Proposition 4 (the peak).** From a fresh start, let `t` be the first moment at which the crowd stops
growing. Then the crowd is above its long-run level `N*` and equals `N* (1 + √(G b / a) e^{-σ t})`, with
`σ = (a + b) / 2`. -/
theorem first_peak_formula {a b c d q0 u0 T0 : ℝ} {R N : ℝ → ℝ} (ha : 0 < a) (hb : 0 < b) (hc : 0 < c)
    (hd : 0 < d) (hq : u0 < q0) (hT0 : T0 < 0)
    (hR : ∀ t, T0 < t → HasDerivAt R (a * (q0 - c * N t - R t)) t)
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (d * max (R t - u0) 0 - N t)) t)
    (hN0 : N 0 = 0) (hR0 : R 0 = q0) {t : ℝ} (ht : 0 ≤ t)
    (hrise : ∀ u, 0 ≤ u → u < t → N u < d * max (R u - u0) 0)
    (hcrit : d * max (R t - u0) 0 = N t) :
    N t = d * (q0 - u0) / (1 + c * d)
      * (1 + Real.sqrt (b * (c * d) / a) * Real.exp (-((a + b) / 2) * t)) :=
  first_peak_value ha hb hc hd hq hT0 hR hN hN0 hR0 ht hrise hcrit
    (first_peak_above ha hb hc hd hq hT0 hR hN hN0 hR0 ht hrise hcrit)

/-! ## The time of the peak when the approach rings -/

section PeakTime

variable {a b c d ρ T0 : ℝ} {r n : ℝ → ℝ}

/-- **The growth rate in the linear regime.** With `ω² = a b (1 + G) - σ²`, as long as reputation has stayed
at or above the alternative,
`ω n'(t) e^{σ t} = d ρ b (1 + G) ((a - b)/2 · sin ωt + ω cos ωt)`. -/
theorem growth_rate_ringing (hT0 : T0 < 0)
    (hr : ∀ t, T0 < t → HasDerivAt r (a * (-c * n t - r t)) t)
    (hn : ∀ t, T0 < t → HasDerivAt n (b * (phi d ρ (r t) - n t)) t)
    (hr0 : r 0 = c * (d * ρ)) (hn0 : n 0 = -(d * ρ)) {ω : ℝ}
    (hω2 : ω ^ 2 = a * b * (1 + c * d) - ((a + b) / 2) ^ 2) {t : ℝ} (ht : 0 ≤ t)
    (hreg : ∀ u, 0 ≤ u → u ≤ t → 0 ≤ r u + ρ) :
    ω * (b * (d * r t - n t) * Real.exp ((a + b) / 2 * t))
      = d * ρ * b * (1 + c * d) * ((a - b) / 2 * Real.sin (ω * t) + ω * Real.cos (ω * t)) := by
  have hlin : ∀ u, 0 ≤ u → u ≤ t → HasDerivAt n (b * (d * r u - n u)) u := by
    intro u hu hu'
    refine (hn u (lt_of_lt_of_le hT0 hu)).congr_deriv ?_
    unfold phi
    rw [max_eq_left (hreg u hu hu')]; ring
  have hE : ∀ u : ℝ, HasDerivAt (fun s => Real.exp ((a + b) / 2 * s))
      (Real.exp ((a + b) / 2 * u) * ((a + b) / 2)) u := fun u =>
    (hasDerivAt_const_mul ((a + b) / 2)).exp
  have hm : ∀ u, 0 ≤ u → u ≤ t → HasDerivAt (fun s => n s * Real.exp ((a + b) / 2 * s))
      ((b * d * r u - b * n u + (a + b) / 2 * n u) * Real.exp ((a + b) / 2 * u)) u := by
    intro u hu hu'
    exact ((hlin u hu hu').mul (hE u)).congr_deriv (by ring)
  have hp : ∀ u, 0 ≤ u → u ≤ t → HasDerivAt
      (fun s => (b * d * r s - b * n s + (a + b) / 2 * n s) * Real.exp ((a + b) / 2 * s))
      (-(ω ^ 2) * (n u * Real.exp ((a + b) / 2 * u))) u := by
    intro u hu hu'
    have h1 := (((hr u (lt_of_lt_of_le hT0 hu)).const_mul (b * d)).fun_sub
      ((hlin u hu hu').const_mul b)).fun_add ((hlin u hu hu').const_mul ((a + b) / 2))
    refine (h1.mul (hE u)).congr_deriv ?_
    linear_combination (Real.exp ((a + b) / 2 * u) * n u) * hω2
  have hsin : ∀ u : ℝ, HasDerivAt (fun s => Real.sin (ω * s)) (Real.cos (ω * u) * ω) u := fun u =>
    (hasDerivAt_const_mul ω).sin
  have hcos : ∀ u : ℝ, HasDerivAt (fun s => Real.cos (ω * s)) (-Real.sin (ω * u) * ω) u := fun u =>
    (hasDerivAt_const_mul ω).cos
  -- two constants of the motion
  have hW1 : ∀ u, 0 ≤ u → u ≤ t → HasDerivAt
      (fun s => (b * d * r s - b * n s + (a + b) / 2 * n s) * Real.exp ((a + b) / 2 * s)
          * Real.sin (ω * s)
        - n s * Real.exp ((a + b) / 2 * s) * ω * Real.cos (ω * s)) 0 u := by
    intro u hu hu'
    have h1 := ((hp u hu hu').mul (hsin u)).fun_sub ((((hm u hu hu').mul_const ω)).mul (hcos u))
    exact h1.congr_deriv (by ring)
  have hW2 : ∀ u, 0 ≤ u → u ≤ t → HasDerivAt
      (fun s => (b * d * r s - b * n s + (a + b) / 2 * n s) * Real.exp ((a + b) / 2 * s)
          * Real.cos (ω * s)
        + n s * Real.exp ((a + b) / 2 * s) * ω * Real.sin (ω * s)) 0 u := by
    intro u hu hu'
    have h1 := ((hp u hu hu').mul (hcos u)).fun_add ((((hm u hu hu').mul_const ω)).mul (hsin u))
    exact h1.congr_deriv (by ring)
  have const_of_deriv_zero : ∀ F : ℝ → ℝ, (∀ u, 0 ≤ u → u ≤ t → HasDerivAt F 0 u) → F t = F 0 := by
    intro F hF
    have hmono : MonotoneOn F (Icc 0 t) := by
      apply monotoneOn_of_deriv_nonneg (convex_Icc 0 t)
      · exact fun v hv => (hF v hv.1 hv.2).continuousAt.continuousWithinAt
      · exact fun v hv => (hF v (interior_subset hv).1
          (interior_subset hv).2).differentiableAt.differentiableWithinAt
      · intro v hv
        rw [(hF v (interior_subset hv).1 (interior_subset hv).2).deriv]
    have hanti : AntitoneOn F (Icc 0 t) := by
      apply antitoneOn_of_deriv_nonpos (convex_Icc 0 t)
      · exact fun v hv => (hF v hv.1 hv.2).continuousAt.continuousWithinAt
      · exact fun v hv => (hF v (interior_subset hv).1
          (interior_subset hv).2).differentiableAt.differentiableWithinAt
      · intro v hv
        rw [(hF v (interior_subset hv).1 (interior_subset hv).2).deriv]
    exact le_antisymm (hanti (left_mem_Icc.mpr ht) (right_mem_Icc.mpr ht) ht)
      (hmono (left_mem_Icc.mpr ht) (right_mem_Icc.mpr ht) ht)
  have e1 := const_of_deriv_zero _ hW1
  have e2 := const_of_deriv_zero _ hW2
  simp only [mul_zero, Real.sin_zero, Real.cos_zero, Real.exp_zero, mul_one, zero_sub, add_zero] at e1 e2
  rw [hn0] at e1
  rw [hr0, hn0] at e2
  have hSC := Real.sin_sq_add_cos_sq (ω * t)
  linear_combination
    (-(ω * (b * (d * r t - n t) * Real.exp ((a + b) / 2 * t)))) * hSC
    + (ω * Real.sin (ω * t) + (a + b) / 2 * Real.cos (ω * t)) * e1
    + (ω * Real.cos (ω * t) - (a + b) / 2 * Real.sin (ω * t)) * e2
    + (Real.sin (ω * t) * (d * ρ)) * hω2

end PeakTime

/-- The angle of the peak: with `Ω = √(a b G)` and `θ = arccos ((b - a) / (2 Ω))`, which lies strictly between
`0` and `π` when the approach rings, `(a - b)/2 · sin x + ω cos x = Ω sin (θ - x)`. -/
theorem angle_identity {a b G ω : ℝ} (ha : 0 < a) (hb : 0 < b) (hG : 0 < G) (hω0 : 0 < ω)
    (hω2 : ω ^ 2 = a * b * (1 + G) - ((a + b) / 2) ^ 2) :
    (0 < Real.arccos ((b - a) / (2 * Real.sqrt (a * b * G))) ∧
      Real.arccos ((b - a) / (2 * Real.sqrt (a * b * G))) < Real.pi) ∧
    ∀ x : ℝ, (a - b) / 2 * Real.sin x + ω * Real.cos x
      = Real.sqrt (a * b * G) * Real.sin (Real.arccos ((b - a) / (2 * Real.sqrt (a * b * G))) - x) := by
  have habG : 0 < a * b * G := by positivity
  set Ω : ℝ := Real.sqrt (a * b * G) with hΩ
  have hΩ0 : 0 < Ω := Real.sqrt_pos.mpr habG
  have hΩ2 : Ω ^ 2 = a * b * G := Real.sq_sqrt habG.le
  -- ((b - a)/2)² + ω² = Ω²
  have hsum : ((b - a) / 2) ^ 2 + ω ^ 2 = Ω ^ 2 := by rw [hΩ2, hω2]; ring
  have hω2pos : 0 < ω ^ 2 := by positivity
  have hlt : ((b - a) / 2) ^ 2 < Ω ^ 2 := by linarith
  have habs : |(b - a) / 2| < Ω := by
    have := abs_lt_of_sq_lt_sq hlt hΩ0.le
    exact this
  have hx1 : -1 < (b - a) / (2 * Ω) := by
    rw [lt_div_iff₀ (by positivity)]
    linarith [(abs_lt.mp habs).1]
  have hx2 : (b - a) / (2 * Ω) < 1 := by
    rw [div_lt_iff₀ (by positivity)]
    linarith [(abs_lt.mp habs).2]
  set θ : ℝ := Real.arccos ((b - a) / (2 * Ω)) with hθ
  have hθ0 : 0 < θ := Real.arccos_pos.mpr hx2
  have hθπ : θ < Real.pi := Real.arccos_lt_pi.mpr hx1
  have hcos : Real.cos θ = (b - a) / (2 * Ω) := Real.cos_arccos hx1.le hx2.le
  have hsin : Real.sin θ = ω / Ω := by
    rw [hθ, Real.sin_arccos]
    have e : 1 - ((b - a) / (2 * Ω)) ^ 2 = (ω / Ω) ^ 2 := by
      have h1 : ω ^ 2 = Ω ^ 2 - ((b - a) / 2) ^ 2 := by linarith
      rw [div_pow, div_pow, h1]
      field_simp
    rw [e, Real.sqrt_sq (by positivity)]
  refine ⟨⟨hθ0, hθπ⟩, fun x => ?_⟩
  rw [Real.sin_sub, hcos, hsin]
  field_simp
  ring

section PeakTime2

variable {a b c d ρ T0 : ℝ} {r n : ℝ → ℝ}

/-- **The time of the first peak, in deviations.** If the approach rings, the first moment at which the crowd
stops growing is `t = θ / ω`, with `ω² = a b (1 + G) - σ²` and `θ = arccos ((b - a) / (2 √(a b G)))`. -/
theorem first_peak_time_deviations (ha : 0 < a) (hb : 0 < b) (hc : 0 < c) (hd : 0 < d) (hρ : 0 < ρ)
    (hT0 : T0 < 0)
    (hr : ∀ t, T0 < t → HasDerivAt r (a * (-c * n t - r t)) t)
    (hn : ∀ t, T0 < t → HasDerivAt n (b * (phi d ρ (r t) - n t)) t)
    (hr0 : r 0 = c * (d * ρ)) (hn0 : n 0 = -(d * ρ)) {ω : ℝ} (hω0 : 0 < ω)
    (hω2 : ω ^ 2 = a * b * (1 + c * d) - ((a + b) / 2) ^ 2) {t : ℝ} (ht : 0 ≤ t)
    (hreg : ∀ u, 0 ≤ u → u ≤ t → 0 ≤ r u + ρ)
    (hrise : ∀ u, 0 ≤ u → u < t → 0 < b * (d * r u - n u)) (hcrit : d * r t = n t) :
    ω * t = Real.arccos ((b - a) / (2 * Real.sqrt (a * b * (c * d)))) := by
  have hG : 0 < c * d := mul_pos hc hd
  obtain ⟨⟨hθ0, hθπ⟩, hid⟩ := angle_identity ha hb hG hω0 hω2
  set θ : ℝ := Real.arccos ((b - a) / (2 * Real.sqrt (a * b * (c * d)))) with hθ
  set Ω : ℝ := Real.sqrt (a * b * (c * d)) with hΩ
  have hΩ0 : 0 < Ω := Real.sqrt_pos.mpr (by positivity)
  have hK : 0 < d * ρ * b * (1 + c * d) * Ω := by positivity
  -- the growth rate has the sign of sin (θ - ω u)
  have hrate : ∀ u, 0 ≤ u → u ≤ t →
      ω * (b * (d * r u - n u) * Real.exp ((a + b) / 2 * u))
        = d * ρ * b * (1 + c * d) * Ω * Real.sin (θ - ω * u) := by
    intro u hu hu'
    have h1 := growth_rate_ringing hT0 hr hn hr0 hn0 hω2 hu
      (fun v hv hv' => hreg v hv (le_trans hv' hu'))
    rw [h1, hid (ω * u)]; ring
  have hsinpos : ∀ u, 0 ≤ u → u < t → 0 < Real.sin (θ - ω * u) := by
    intro u hu hu'
    have h1 := hrate u hu hu'.le
    have h2 : 0 < ω * (b * (d * r u - n u) * Real.exp ((a + b) / 2 * u)) :=
      mul_pos hω0 (mul_pos (hrise u hu hu') (Real.exp_pos _))
    rw [h1] at h2
    exact (mul_pos_iff_of_pos_left hK).mp h2
  have hsinzero : Real.sin (θ - ω * t) = 0 := by
    have h1 := hrate t ht le_rfl
    have h2 : b * (d * r t - n t) = 0 := by rw [hcrit]; ring
    rw [h2, zero_mul, mul_zero] at h1
    rcases mul_eq_zero.mp h1.symm with h | h
    · exact absurd h hK.ne'
    · exact h
  -- ω t cannot exceed θ
  have hle : ω * t ≤ θ := by
    by_contra hcon
    have hgt : θ < ω * t := not_le.mp hcon
    set δ : ℝ := min (ω * t - θ) Real.pi / 2 with hδ
    have hδ0 : 0 < δ := by
      rw [hδ]
      have : 0 < min (ω * t - θ) Real.pi := lt_min (by linarith) Real.pi_pos
      positivity
    have hδ1 : δ < ω * t - θ := by
      rw [hδ]
      have h1 : min (ω * t - θ) Real.pi ≤ ω * t - θ := min_le_left _ _
      have h2 : 0 < min (ω * t - θ) Real.pi := lt_min (by linarith) Real.pi_pos
      linarith
    have hδ2 : δ < Real.pi := by
      rw [hδ]
      have h1 : min (ω * t - θ) Real.pi ≤ Real.pi := min_le_right _ _
      linarith [Real.pi_pos]
    have hu0 : 0 ≤ (θ + δ) / ω := by positivity
    have hut : (θ + δ) / ω < t := by
      rw [div_lt_iff₀ hω0]; linarith
    have h1 := hsinpos _ hu0 hut
    have e : θ - ω * ((θ + δ) / ω) = -δ := by field_simp; ring
    rw [e, Real.sin_neg] at h1
    have := Real.sin_pos_of_pos_of_lt_pi hδ0 hδ2
    linarith
  -- and sin vanishes on [0, π) only at 0
  by_contra hne
  have hlt : ω * t < θ := lt_of_le_of_ne hle hne
  have h0 : 0 < θ - ω * t := by linarith
  have hπ : θ - ω * t < Real.pi := by
    have : 0 ≤ ω * t := mul_nonneg hω0.le ht
    linarith
  have := Real.sin_pos_of_pos_of_lt_pi h0 hπ
  linarith

end PeakTime2

/-- **Proposition 4, the time of the peak.** From a fresh start, if the approach rings,
`(a - b)² < 4 a b G`, the first moment `t` at which the crowd stops growing satisfies `ω t = θ`, where
`ω = √(a b (1 + G) - σ²)`, `σ = (a + b)/2` and `θ = arccos ((b - a) / (2 √(a b G)))`, an angle strictly
between `0` and `π` with `tan θ = 2 ω / (b - a)`. -/
theorem first_peak_time {a b c d q0 u0 T0 : ℝ} {R N : ℝ → ℝ} (ha : 0 < a) (hb : 0 < b) (hc : 0 < c)
    (hd : 0 < d) (hq : u0 < q0) (hT0 : T0 < 0)
    (hR : ∀ t, T0 < t → HasDerivAt R (a * (q0 - c * N t - R t)) t)
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (d * max (R t - u0) 0 - N t)) t)
    (hN0 : N 0 = 0) (hR0 : R 0 = q0) (hring : (a - b) ^ 2 < 4 * a * b * (c * d)) {t : ℝ} (ht : 0 ≤ t)
    (hrise : ∀ u, 0 ≤ u → u < t → N u < d * max (R u - u0) 0)
    (hcrit : d * max (R t - u0) 0 = N t) :
    Real.sqrt (a * b * (1 + c * d) - ((a + b) / 2) ^ 2) * t
      = Real.arccos ((b - a) / (2 * Real.sqrt (a * b * (c * d)))) := by
  set ρ : ℝ := (q0 - u0) / (1 + c * d) with hρdef
  have hpos : 0 < 1 + c * d := by positivity
  have hρ : 0 < ρ := div_pos (sub_pos.mpr hq) hpos
  have hρeq : ρ * (1 + c * d) = q0 - u0 := by rw [hρdef]; field_simp
  have hreg := regime_before_first_peak hb hq hT0 hN hN0 hR0 ht hrise hcrit
  have hr : ∀ t, T0 < t → HasDerivAt (fun s => R s - (u0 + ρ))
      (a * (-c * (fun s => N s - d * ρ) t - (fun s => R s - (u0 + ρ)) t)) t := by
    intro t ht
    refine ((hR t ht).sub_const (u0 + ρ)).congr_deriv ?_
    show a * (q0 - c * N t - R t) = a * (-c * (N t - d * ρ) - (R t - (u0 + ρ)))
    linear_combination (-a) * hρeq
  have hn : ∀ t, T0 < t → HasDerivAt (fun s => N s - d * ρ)
      (b * (phi d ρ ((fun s => R s - (u0 + ρ)) t) - (fun s => N s - d * ρ) t)) t := by
    intro t ht
    refine ((hN t ht).sub_const (d * ρ)).congr_deriv ?_
    show b * (d * max (R t - u0) 0 - N t) = b * (phi d ρ (R t - (u0 + ρ)) - (N t - d * ρ))
    unfold phi
    have e : R t - (u0 + ρ) + ρ = R t - u0 := by ring
    rw [e]; ring
  have hr0 : (fun s => R s - (u0 + ρ)) 0 = c * (d * ρ) := by
    show R 0 - (u0 + ρ) = c * (d * ρ)
    rw [hR0]; linear_combination (-1 : ℝ) * hρeq
  have hn0 : (fun s => N s - d * ρ) 0 = -(d * ρ) := by
    show N 0 - d * ρ = -(d * ρ)
    rw [hN0]; ring
  have hpos2 : 0 < a * b * (1 + c * d) - ((a + b) / 2) ^ 2 := by nlinarith
  have hω0 : 0 < Real.sqrt (a * b * (1 + c * d) - ((a + b) / 2) ^ 2) := Real.sqrt_pos.mpr hpos2
  have hω2 : Real.sqrt (a * b * (1 + c * d) - ((a + b) / 2) ^ 2) ^ 2
      = a * b * (1 + c * d) - ((a + b) / 2) ^ 2 := Real.sq_sqrt hpos2.le
  have hRt : u0 ≤ R t := hreg t ht le_rfl
  refine first_peak_time_deviations (r := fun s => R s - (u0 + ρ)) (n := fun s => N s - d * ρ)
    ha hb hc hd hρ hT0 hr hn hr0 hn0 hω0 hω2 ht ?_ ?_ ?_
  · intro u hu hu'
    show 0 ≤ R u - (u0 + ρ) + ρ
    linarith [hreg u hu hu']
  · intro u hu hu'
    show 0 < b * (d * (R u - (u0 + ρ)) - (N u - d * ρ))
    have h1 := hrise u hu hu'
    rw [max_eq_left (by linarith [hreg u hu hu'.le])] at h1
    have : 0 < d * (R u - u0) - N u := by linarith
    have e : d * (R u - (u0 + ρ)) - (N u - d * ρ) = d * (R u - u0) - N u := by ring
    rw [e]; exact mul_pos hb this
  · show d * (R t - (u0 + ρ)) = N t - d * ρ
    rw [max_eq_left (by linarith)] at hcrit
    linarith

/-- **Proposition 4 when entry and belief are equally fast (`a = b`).** The first peak comes at time
`π / (2 a √G)` and is `N* (1 + √G e^{-π / (2 √G)})`. -/
theorem equal_speeds_peak {a c d q0 u0 T0 : ℝ} {R N : ℝ → ℝ} (ha : 0 < a) (hc : 0 < c) (hd : 0 < d)
    (hq : u0 < q0) (hT0 : T0 < 0)
    (hR : ∀ t, T0 < t → HasDerivAt R (a * (q0 - c * N t - R t)) t)
    (hN : ∀ t, T0 < t → HasDerivAt N (a * (d * max (R t - u0) 0 - N t)) t)
    (hN0 : N 0 = 0) (hR0 : R 0 = q0) {t : ℝ} (ht : 0 ≤ t)
    (hrise : ∀ u, 0 ≤ u → u < t → N u < d * max (R u - u0) 0)
    (hcrit : d * max (R t - u0) 0 = N t) :
    t = Real.pi / (2 * a * Real.sqrt (c * d)) ∧
      N t = d * (q0 - u0) / (1 + c * d)
        * (1 + Real.sqrt (c * d) * Real.exp (-(Real.pi / (2 * Real.sqrt (c * d))))) := by
  have hG : 0 < c * d := mul_pos hc hd
  have hsG : 0 < Real.sqrt (c * d) := Real.sqrt_pos.mpr hG
  have hring : (a - a) ^ 2 < 4 * a * a * (c * d) := by
    have : 0 < 4 * a * a * (c * d) := by positivity
    simpa using this
  have h1 := first_peak_time ha ha hc hd hq hT0 hR hN hN0 hR0 hring ht hrise hcrit
  have h2 := first_peak_formula ha ha hc hd hq hT0 hR hN hN0 hR0 ht hrise hcrit
  -- ω = a √G and θ = π / 2
  have hω : Real.sqrt (a * a * (1 + c * d) - ((a + a) / 2) ^ 2) = a * Real.sqrt (c * d) := by
    have e : a * a * (1 + c * d) - ((a + a) / 2) ^ 2 = a ^ 2 * (c * d) := by ring
    rw [e, Real.sqrt_mul (sq_nonneg a), Real.sqrt_sq ha.le]
  have hθ : Real.arccos ((a - a) / (2 * Real.sqrt (a * a * (c * d)))) = Real.pi / 2 := by
    rw [sub_self, zero_div, Real.arccos_zero]
  rw [hω, hθ] at h1
  have ht' : t = Real.pi / (2 * a * Real.sqrt (c * d)) := by
    field_simp
    linarith
  have hat : (a + a) / 2 * t = Real.pi / (2 * Real.sqrt (c * d)) := by
    rw [ht']; field_simp; norm_num
  refine ⟨ht', ?_⟩
  have hsq : Real.sqrt (a * (c * d) / a) = Real.sqrt (c * d) := by
    congr 1; field_simp
  have hexp : -((a + a) / 2) * t = -(Real.pi / (2 * Real.sqrt (c * d))) := by
    rw [neg_mul, hat]
  rw [h2, hsq, hexp]

section PeakTimeReal

variable {a b c d ρ T0 : ℝ} {r n : ℝ → ℝ}

/-- **The growth rate in the linear regime when the approach does not ring.** With
`ν² = σ² - a b (1 + G)`, as long as reputation has stayed at or above the alternative,
`ν n'(t) e^{σ t} = d ρ b (1 + G) (ν cosh νt - (b - a)/2 · sinh νt)`. -/
theorem growth_rate_no_ring (hT0 : T0 < 0)
    (hr : ∀ t, T0 < t → HasDerivAt r (a * (-c * n t - r t)) t)
    (hn : ∀ t, T0 < t → HasDerivAt n (b * (phi d ρ (r t) - n t)) t)
    (hr0 : r 0 = c * (d * ρ)) (hn0 : n 0 = -(d * ρ)) {ν : ℝ}
    (hν2 : ν ^ 2 = ((a + b) / 2) ^ 2 - a * b * (1 + c * d)) {t : ℝ} (ht : 0 ≤ t)
    (hreg : ∀ u, 0 ≤ u → u ≤ t → 0 ≤ r u + ρ) :
    ν * (b * (d * r t - n t) * Real.exp ((a + b) / 2 * t))
      = d * ρ * b * (1 + c * d) * (ν * Real.cosh (ν * t) - (b - a) / 2 * Real.sinh (ν * t)) := by
  have hlin : ∀ u, 0 ≤ u → u ≤ t → HasDerivAt n (b * (d * r u - n u)) u := by
    intro u hu hu'
    refine (hn u (lt_of_lt_of_le hT0 hu)).congr_deriv ?_
    unfold phi
    rw [max_eq_left (hreg u hu hu')]; ring
  have hE : ∀ u : ℝ, HasDerivAt (fun s => Real.exp ((a + b) / 2 * s))
      (Real.exp ((a + b) / 2 * u) * ((a + b) / 2)) u := fun u =>
    (hasDerivAt_const_mul ((a + b) / 2)).exp
  have hm : ∀ u, 0 ≤ u → u ≤ t → HasDerivAt (fun s => n s * Real.exp ((a + b) / 2 * s))
      ((b * d * r u - b * n u + (a + b) / 2 * n u) * Real.exp ((a + b) / 2 * u)) u := by
    intro u hu hu'
    exact ((hlin u hu hu').mul (hE u)).congr_deriv (by ring)
  have hp : ∀ u, 0 ≤ u → u ≤ t → HasDerivAt
      (fun s => (b * d * r s - b * n s + (a + b) / 2 * n s) * Real.exp ((a + b) / 2 * s))
      (ν ^ 2 * (n u * Real.exp ((a + b) / 2 * u))) u := by
    intro u hu hu'
    have h1 := (((hr u (lt_of_lt_of_le hT0 hu)).const_mul (b * d)).fun_sub
      ((hlin u hu hu').const_mul b)).fun_add ((hlin u hu hu').const_mul ((a + b) / 2))
    refine (h1.mul (hE u)).congr_deriv ?_
    linear_combination (-(Real.exp ((a + b) / 2 * u) * n u)) * hν2
  have hsinh : ∀ u : ℝ, HasDerivAt (fun s => Real.sinh (ν * s)) (Real.cosh (ν * u) * ν) u := fun u =>
    (hasDerivAt_const_mul ν).sinh
  have hcosh : ∀ u : ℝ, HasDerivAt (fun s => Real.cosh (ν * s)) (Real.sinh (ν * u) * ν) u := fun u =>
    (hasDerivAt_const_mul ν).cosh
  -- two constants of the motion
  have hW1 : ∀ u, 0 ≤ u → u ≤ t → HasDerivAt
      (fun s => (b * d * r s - b * n s + (a + b) / 2 * n s) * Real.exp ((a + b) / 2 * s)
          * Real.sinh (ν * s)
        - n s * Real.exp ((a + b) / 2 * s) * ν * Real.cosh (ν * s)) 0 u := by
    intro u hu hu'
    have h1 := ((hp u hu hu').mul (hsinh u)).fun_sub ((((hm u hu hu').mul_const ν)).mul (hcosh u))
    exact h1.congr_deriv (by ring)
  have hW2 : ∀ u, 0 ≤ u → u ≤ t → HasDerivAt
      (fun s => (b * d * r s - b * n s + (a + b) / 2 * n s) * Real.exp ((a + b) / 2 * s)
          * Real.cosh (ν * s)
        - n s * Real.exp ((a + b) / 2 * s) * ν * Real.sinh (ν * s)) 0 u := by
    intro u hu hu'
    have h1 := ((hp u hu hu').mul (hcosh u)).fun_sub ((((hm u hu hu').mul_const ν)).mul (hsinh u))
    exact h1.congr_deriv (by ring)
  have const_of_deriv_zero : ∀ F : ℝ → ℝ, (∀ u, 0 ≤ u → u ≤ t → HasDerivAt F 0 u) → F t = F 0 := by
    intro F hF
    have hmono : MonotoneOn F (Icc 0 t) := by
      apply monotoneOn_of_deriv_nonneg (convex_Icc 0 t)
      · exact fun v hv => (hF v hv.1 hv.2).continuousAt.continuousWithinAt
      · exact fun v hv => (hF v (interior_subset hv).1
          (interior_subset hv).2).differentiableAt.differentiableWithinAt
      · intro v hv
        rw [(hF v (interior_subset hv).1 (interior_subset hv).2).deriv]
    have hanti : AntitoneOn F (Icc 0 t) := by
      apply antitoneOn_of_deriv_nonpos (convex_Icc 0 t)
      · exact fun v hv => (hF v hv.1 hv.2).continuousAt.continuousWithinAt
      · exact fun v hv => (hF v (interior_subset hv).1
          (interior_subset hv).2).differentiableAt.differentiableWithinAt
      · intro v hv
        rw [(hF v (interior_subset hv).1 (interior_subset hv).2).deriv]
    exact le_antisymm (hanti (left_mem_Icc.mpr ht) (right_mem_Icc.mpr ht) ht)
      (hmono (left_mem_Icc.mpr ht) (right_mem_Icc.mpr ht) ht)
  have e1 := const_of_deriv_zero _ hW1
  have e2 := const_of_deriv_zero _ hW2
  simp only [mul_zero, Real.sinh_zero, Real.cosh_zero, Real.exp_zero, mul_one, zero_sub, sub_zero]
    at e1 e2
  rw [hn0] at e1
  rw [hr0, hn0] at e2
  have hSC := Real.cosh_sq (ν * t)
  linear_combination
    (-(ν * (b * (d * r t - n t) * Real.exp ((a + b) / 2 * t)))) * hSC
    + ((a + b) / 2 * Real.cosh (ν * t) - ν * Real.sinh (ν * t)) * e1
    + (ν * Real.cosh (ν * t) - (a + b) / 2 * Real.sinh (ν * t)) * e2
    + (-(Real.sinh (ν * t) * (d * ρ))) * hν2

/-- **The time of the peak when the approach does not ring, in deviations.** A moment at which the crowd is
momentarily constant can exist only if `a + 2 ν < b`, and then it is `t = artanh (2 ν / (b - a)) / ν`. -/
theorem peak_time_no_ring_deviations (ha : 0 < a) (hb : 0 < b) (hc : 0 < c) (hd : 0 < d) (hρ : 0 < ρ)
    (hT0 : T0 < 0)
    (hr : ∀ t, T0 < t → HasDerivAt r (a * (-c * n t - r t)) t)
    (hn : ∀ t, T0 < t → HasDerivAt n (b * (phi d ρ (r t) - n t)) t)
    (hr0 : r 0 = c * (d * ρ)) (hn0 : n 0 = -(d * ρ)) {ν : ℝ} (hν0 : 0 < ν)
    (hν2 : ν ^ 2 = ((a + b) / 2) ^ 2 - a * b * (1 + c * d)) {t : ℝ} (ht : 0 ≤ t)
    (hreg : ∀ u, 0 ≤ u → u ≤ t → 0 ≤ r u + ρ) (hcrit : d * r t = n t) :
    a + 2 * ν < b ∧ ν * t = Real.artanh (2 * ν / (b - a)) := by
  have hK : 0 < d * ρ * b * (1 + c * d) := by positivity
  have h1 := growth_rate_no_ring hT0 hr hn hr0 hn0 hν2 ht hreg
  have h2 : b * (d * r t - n t) = 0 := by rw [hcrit]; ring
  rw [h2, zero_mul, mul_zero] at h1
  have h3 : ν * Real.cosh (ν * t) - (b - a) / 2 * Real.sinh (ν * t) = 0 := by
    rcases mul_eq_zero.mp h1.symm with h | h
    · exact absurd h hK.ne'
    · exact h
  have hch : 0 < Real.cosh (ν * t) := Real.cosh_pos _
  have hsh : 0 ≤ Real.sinh (ν * t) := Real.sinh_nonneg_iff.mpr (mul_nonneg hν0.le ht)
  have hprod : 0 < (b - a) / 2 * Real.sinh (ν * t) := by
    have : 0 < ν * Real.cosh (ν * t) := mul_pos hν0 hch
    linarith
  have hk : 0 < (b - a) / 2 := by
    by_contra hcon
    have : (b - a) / 2 * Real.sinh (ν * t) ≤ 0 :=
      mul_nonpos_of_nonpos_of_nonneg (not_lt.mp hcon) hsh
    linarith
  -- ((b - a)/2)² - ν² = a b G > 0
  have hdiff : ((b - a) / 2) ^ 2 - ν ^ 2 = a * b * (c * d) := by rw [hν2]; ring
  have hpos : 0 < a * b * (c * d) := by positivity
  have hlt : ν < (b - a) / 2 := by
    by_contra hcon
    have h4 : (b - a) / 2 ≤ ν := not_lt.mp hcon
    have : ((b - a) / 2) ^ 2 ≤ ν ^ 2 := by nlinarith
    linarith
  refine ⟨by linarith, ?_⟩
  have hba : b - a ≠ 0 := by linarith
  have htanh : Real.tanh (ν * t) = 2 * ν / (b - a) := by
    rw [Real.tanh_eq_sinh_div_cosh, div_eq_div_iff hch.ne' hba]
    linarith
  rw [← htanh, Real.artanh_tanh]

end PeakTimeReal

/-- **Proposition 4, the time of the peak when the approach does not ring.** From a fresh start, if
`(a - b)² > 4 a b G`, a first moment `t` at which the crowd stops growing can exist only if `a + 2 ν < b`, and
then `ν t = artanh (2 ν / (b - a))`, where `ν = √(σ² - a b (1 + G))` and `σ = (a + b)/2`. -/
theorem first_peak_time_no_ring {a b c d q0 u0 T0 : ℝ} {R N : ℝ → ℝ} (ha : 0 < a) (hb : 0 < b)
    (hc : 0 < c) (hd : 0 < d) (hq : u0 < q0) (hT0 : T0 < 0)
    (hR : ∀ t, T0 < t → HasDerivAt R (a * (q0 - c * N t - R t)) t)
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (d * max (R t - u0) 0 - N t)) t)
    (hN0 : N 0 = 0) (hR0 : R 0 = q0) (hnoring : 4 * a * b * (c * d) < (a - b) ^ 2) {t : ℝ} (ht : 0 ≤ t)
    (hrise : ∀ u, 0 ≤ u → u < t → N u < d * max (R u - u0) 0)
    (hcrit : d * max (R t - u0) 0 = N t) :
    a + 2 * Real.sqrt (((a + b) / 2) ^ 2 - a * b * (1 + c * d)) < b ∧
    Real.sqrt (((a + b) / 2) ^ 2 - a * b * (1 + c * d)) * t
      = Real.artanh (2 * Real.sqrt (((a + b) / 2) ^ 2 - a * b * (1 + c * d)) / (b - a)) := by
  set ρ : ℝ := (q0 - u0) / (1 + c * d) with hρdef
  have hpos : 0 < 1 + c * d := by positivity
  have hρ : 0 < ρ := div_pos (sub_pos.mpr hq) hpos
  have hρeq : ρ * (1 + c * d) = q0 - u0 := by rw [hρdef]; field_simp
  have hreg := regime_before_first_peak hb hq hT0 hN hN0 hR0 ht hrise hcrit
  have hr : ∀ t, T0 < t → HasDerivAt (fun s => R s - (u0 + ρ))
      (a * (-c * (fun s => N s - d * ρ) t - (fun s => R s - (u0 + ρ)) t)) t := by
    intro t ht
    refine ((hR t ht).sub_const (u0 + ρ)).congr_deriv ?_
    show a * (q0 - c * N t - R t) = a * (-c * (N t - d * ρ) - (R t - (u0 + ρ)))
    linear_combination (-a) * hρeq
  have hn : ∀ t, T0 < t → HasDerivAt (fun s => N s - d * ρ)
      (b * (phi d ρ ((fun s => R s - (u0 + ρ)) t) - (fun s => N s - d * ρ) t)) t := by
    intro t ht
    refine ((hN t ht).sub_const (d * ρ)).congr_deriv ?_
    show b * (d * max (R t - u0) 0 - N t) = b * (phi d ρ (R t - (u0 + ρ)) - (N t - d * ρ))
    unfold phi
    have e : R t - (u0 + ρ) + ρ = R t - u0 := by ring
    rw [e]; ring
  have hr0 : (fun s => R s - (u0 + ρ)) 0 = c * (d * ρ) := by
    show R 0 - (u0 + ρ) = c * (d * ρ)
    rw [hR0]; linear_combination (-1 : ℝ) * hρeq
  have hn0 : (fun s => N s - d * ρ) 0 = -(d * ρ) := by
    show N 0 - d * ρ = -(d * ρ)
    rw [hN0]; ring
  have hpos2 : 0 < ((a + b) / 2) ^ 2 - a * b * (1 + c * d) := by nlinarith
  have hν0 : 0 < Real.sqrt (((a + b) / 2) ^ 2 - a * b * (1 + c * d)) := Real.sqrt_pos.mpr hpos2
  have hν2 : Real.sqrt (((a + b) / 2) ^ 2 - a * b * (1 + c * d)) ^ 2
      = ((a + b) / 2) ^ 2 - a * b * (1 + c * d) := Real.sq_sqrt hpos2.le
  have hRt : u0 ≤ R t := hreg t ht le_rfl
  refine peak_time_no_ring_deviations (r := fun s => R s - (u0 + ρ)) (n := fun s => N s - d * ρ)
    ha hb hc hd hρ hT0 hr hn hr0 hn0 hν0 hν2 ht ?_ ?_
  · intro u hu hu'
    show 0 ≤ R u - (u0 + ρ) + ρ
    linarith [hreg u hu hu']
  · show d * (R t - (u0 + ρ)) = N t - d * ρ
    rw [max_eq_left (by linarith)] at hcrit
    linarith

section PeakTimeBorder

variable {a b c d ρ T0 : ℝ} {r n : ℝ → ℝ}

/-- **The growth rate in the linear regime on the borderline**, `σ² = a b (1 + G)`: as long as reputation has
stayed at or above the alternative, `n'(t) e^{σ t} = d ρ b (1 + G) (1 - (b - a)/2 · t)`. -/
theorem growth_rate_border (hT0 : T0 < 0)
    (hr : ∀ t, T0 < t → HasDerivAt r (a * (-c * n t - r t)) t)
    (hn : ∀ t, T0 < t → HasDerivAt n (b * (phi d ρ (r t) - n t)) t)
    (hr0 : r 0 = c * (d * ρ)) (hn0 : n 0 = -(d * ρ))
    (hσ2 : ((a + b) / 2) ^ 2 = a * b * (1 + c * d)) {t : ℝ} (ht : 0 ≤ t)
    (hreg : ∀ u, 0 ≤ u → u ≤ t → 0 ≤ r u + ρ) :
    b * (d * r t - n t) * Real.exp ((a + b) / 2 * t)
      = d * ρ * b * (1 + c * d) * (1 - (b - a) / 2 * t) := by
  have hlin : ∀ u, 0 ≤ u → u ≤ t → HasDerivAt n (b * (d * r u - n u)) u := by
    intro u hu hu'
    refine (hn u (lt_of_lt_of_le hT0 hu)).congr_deriv ?_
    unfold phi
    rw [max_eq_left (hreg u hu hu')]; ring
  have hE : ∀ u : ℝ, HasDerivAt (fun s => Real.exp ((a + b) / 2 * s))
      (Real.exp ((a + b) / 2 * u) * ((a + b) / 2)) u := fun u =>
    (hasDerivAt_const_mul ((a + b) / 2)).exp
  have hm : ∀ u, 0 ≤ u → u ≤ t → HasDerivAt (fun s => n s * Real.exp ((a + b) / 2 * s))
      ((b * d * r u - b * n u + (a + b) / 2 * n u) * Real.exp ((a + b) / 2 * u)) u := by
    intro u hu hu'
    exact ((hlin u hu hu').mul (hE u)).congr_deriv (by ring)
  have hp : ∀ u, 0 ≤ u → u ≤ t → HasDerivAt
      (fun s => (b * d * r s - b * n s + (a + b) / 2 * n s) * Real.exp ((a + b) / 2 * s)) 0 u := by
    intro u hu hu'
    have h1 := (((hr u (lt_of_lt_of_le hT0 hu)).const_mul (b * d)).fun_sub
      ((hlin u hu hu').const_mul b)).fun_add ((hlin u hu hu').const_mul ((a + b) / 2))
    refine (h1.mul (hE u)).congr_deriv ?_
    linear_combination (Real.exp ((a + b) / 2 * u) * n u) * hσ2
  have hW2 : ∀ u, 0 ≤ u → u ≤ t → HasDerivAt
      (fun s => n s * Real.exp ((a + b) / 2 * s)
        - (b * d * r s - b * n s + (a + b) / 2 * n s) * Real.exp ((a + b) / 2 * s) * s) 0 u := by
    intro u hu hu'
    have h1 := (hm u hu hu').fun_sub ((hp u hu hu').mul (hasDerivAt_id u))
    refine h1.congr_deriv ?_
    simp
  have const_of_deriv_zero : ∀ F : ℝ → ℝ, (∀ u, 0 ≤ u → u ≤ t → HasDerivAt F 0 u) → F t = F 0 := by
    intro F hF
    have hmono : MonotoneOn F (Icc 0 t) := by
      apply monotoneOn_of_deriv_nonneg (convex_Icc 0 t)
      · exact fun v hv => (hF v hv.1 hv.2).continuousAt.continuousWithinAt
      · exact fun v hv => (hF v (interior_subset hv).1
          (interior_subset hv).2).differentiableAt.differentiableWithinAt
      · intro v hv
        rw [(hF v (interior_subset hv).1 (interior_subset hv).2).deriv]
    have hanti : AntitoneOn F (Icc 0 t) := by
      apply antitoneOn_of_deriv_nonpos (convex_Icc 0 t)
      · exact fun v hv => (hF v hv.1 hv.2).continuousAt.continuousWithinAt
      · exact fun v hv => (hF v (interior_subset hv).1
          (interior_subset hv).2).differentiableAt.differentiableWithinAt
      · intro v hv
        rw [(hF v (interior_subset hv).1 (interior_subset hv).2).deriv]
    exact le_antisymm (hanti (left_mem_Icc.mpr ht) (right_mem_Icc.mpr ht) ht)
      (hmono (left_mem_Icc.mpr ht) (right_mem_Icc.mpr ht) ht)
  have e1 := const_of_deriv_zero _ hp
  have e2 := const_of_deriv_zero _ hW2
  simp only [mul_zero, Real.exp_zero, mul_one, sub_zero] at e1 e2
  rw [hr0, hn0] at e1
  rw [hn0] at e2
  linear_combination (1 - (a + b) / 2 * t) * e1 - (a + b) / 2 * e2 + (t * d * ρ) * hσ2

/-- **The time of the peak on the borderline, in deviations.** A moment at which the crowd is momentarily
constant can exist only if `a < b`, and then it is `t = 2 / (b - a)`. -/
theorem peak_time_border_deviations (hb : 0 < b) (hc : 0 < c) (hd : 0 < d) (hρ : 0 < ρ)
    (hT0 : T0 < 0)
    (hr : ∀ t, T0 < t → HasDerivAt r (a * (-c * n t - r t)) t)
    (hn : ∀ t, T0 < t → HasDerivAt n (b * (phi d ρ (r t) - n t)) t)
    (hr0 : r 0 = c * (d * ρ)) (hn0 : n 0 = -(d * ρ))
    (hσ2 : ((a + b) / 2) ^ 2 = a * b * (1 + c * d)) {t : ℝ} (ht : 0 ≤ t)
    (hreg : ∀ u, 0 ≤ u → u ≤ t → 0 ≤ r u + ρ) (hcrit : d * r t = n t) :
    a < b ∧ t = 2 / (b - a) := by
  have hK : 0 < d * ρ * b * (1 + c * d) := by positivity
  have h1 := growth_rate_border hT0 hr hn hr0 hn0 hσ2 ht hreg
  have h2 : b * (d * r t - n t) = 0 := by rw [hcrit]; ring
  rw [h2, zero_mul] at h1
  have h3 : 1 - (b - a) / 2 * t = 0 := by
    rcases mul_eq_zero.mp h1.symm with h | h
    · exact absurd h hK.ne'
    · exact h
  have hab : a < b := by
    by_contra hcon
    have h4 : (b - a) / 2 ≤ 0 := by linarith [not_lt.mp hcon]
    have : (b - a) / 2 * t ≤ 0 := mul_nonpos_of_nonpos_of_nonneg h4 ht
    linarith
  refine ⟨hab, ?_⟩
  have hba : b - a ≠ 0 := by linarith
  rw [eq_div_iff hba]
  linarith

end PeakTimeBorder

/-- **Proposition 4, the time of the peak on the borderline.** From a fresh start, if `(a - b)² = 4 a b G`, a
first moment `t` at which the crowd stops growing can exist only if `a < b`, and then `t = 2 / (b - a)`. -/
theorem first_peak_time_border {a b c d q0 u0 T0 : ℝ} {R N : ℝ → ℝ} (hb : 0 < b)
    (hc : 0 < c) (hd : 0 < d) (hq : u0 < q0) (hT0 : T0 < 0)
    (hR : ∀ t, T0 < t → HasDerivAt R (a * (q0 - c * N t - R t)) t)
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (d * max (R t - u0) 0 - N t)) t)
    (hN0 : N 0 = 0) (hR0 : R 0 = q0) (hborder : (a - b) ^ 2 = 4 * a * b * (c * d)) {t : ℝ} (ht : 0 ≤ t)
    (hrise : ∀ u, 0 ≤ u → u < t → N u < d * max (R u - u0) 0)
    (hcrit : d * max (R t - u0) 0 = N t) :
    a < b ∧ t = 2 / (b - a) := by
  set ρ : ℝ := (q0 - u0) / (1 + c * d) with hρdef
  have hpos : 0 < 1 + c * d := by positivity
  have hρ : 0 < ρ := div_pos (sub_pos.mpr hq) hpos
  have hρeq : ρ * (1 + c * d) = q0 - u0 := by rw [hρdef]; field_simp
  have hreg := regime_before_first_peak hb hq hT0 hN hN0 hR0 ht hrise hcrit
  have hr : ∀ t, T0 < t → HasDerivAt (fun s => R s - (u0 + ρ))
      (a * (-c * (fun s => N s - d * ρ) t - (fun s => R s - (u0 + ρ)) t)) t := by
    intro t ht
    refine ((hR t ht).sub_const (u0 + ρ)).congr_deriv ?_
    show a * (q0 - c * N t - R t) = a * (-c * (N t - d * ρ) - (R t - (u0 + ρ)))
    linear_combination (-a) * hρeq
  have hn : ∀ t, T0 < t → HasDerivAt (fun s => N s - d * ρ)
      (b * (phi d ρ ((fun s => R s - (u0 + ρ)) t) - (fun s => N s - d * ρ) t)) t := by
    intro t ht
    refine ((hN t ht).sub_const (d * ρ)).congr_deriv ?_
    show b * (d * max (R t - u0) 0 - N t) = b * (phi d ρ (R t - (u0 + ρ)) - (N t - d * ρ))
    unfold phi
    have e : R t - (u0 + ρ) + ρ = R t - u0 := by ring
    rw [e]; ring
  have hr0 : (fun s => R s - (u0 + ρ)) 0 = c * (d * ρ) := by
    show R 0 - (u0 + ρ) = c * (d * ρ)
    rw [hR0]; linear_combination (-1 : ℝ) * hρeq
  have hn0 : (fun s => N s - d * ρ) 0 = -(d * ρ) := by
    show N 0 - d * ρ = -(d * ρ)
    rw [hN0]; ring
  have hσ2 : ((a + b) / 2) ^ 2 = a * b * (1 + c * d) := by linear_combination (1 / 4 : ℝ) * hborder
  have hRt : u0 ≤ R t := hreg t ht le_rfl
  refine peak_time_border_deviations (r := fun s => R s - (u0 + ρ)) (n := fun s => N s - d * ρ)
    hb hc hd hρ hT0 hr hn hr0 hn0 hσ2 ht ?_ ?_
  · intro u hu hu'
    show 0 ≤ R u - (u0 + ρ) + ρ
    linarith [hreg u hu hu']
  · show d * (R t - (u0 + ρ)) = N t - d * ρ
    rw [max_eq_left (by linarith)] at hcrit
    linarith

end Crowding.Overshoot
