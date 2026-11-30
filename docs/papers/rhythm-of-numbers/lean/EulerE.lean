/-
The Rhythm of Numbers: Euler's theorem, that the continued fraction of e is [2; 1, 2, 1, 1, 4, 1, 1, 6, …].

`EConvergents.lean` works with the fractions p_n / q_n built from those terms. This file proves that they belong
to e.

- `tendsto_e`: the fractions p_n / q_n tend to e. `e_close`: |e − p_n/q_n| ≤ e / ((n/3)! q_n).
- `e_head`, `e_terms`: for Mathlib's own definition of the continued fraction of a real number
  (`GenContFract.of`), the whole-number part of e is 2 and the terms after it are a 1, a 2, a 3, …
- `e_nums_dens`, `e_convs`: p_n and q_n are the top and bottom numbers of that continued fraction.

How: Hermite's integrals, as in Cohn's short proof (H. Cohn, "A short proof of the simple continued fraction
expansion of e", 2006). With J a b = ∫₀¹ x^a (x−1)^b e^x dx, the errors q_n e − p_n are ±J/n! (`err_closed`,
`err_closed_two`), by one integration by parts (`J_parts`) and x − (x−1) = 1 (`J_split`). The integrals are at
most e in size (`J_bound`) and have a known sign (`J_sign`), so the errors tend to 0 and alternate in sign, and
that fixes every term.
-/
import EConvergents
import Mathlib.Analysis.SpecialFunctions.Integrals.Basic
import Mathlib.Analysis.SpecificLimits.Basic
import Mathlib.Topology.Algebra.Order.Floor
import Mathlib.Algebra.ContinuedFractions.Computation.Translations
import Mathlib.Algebra.ContinuedFractions.ContinuantsRecurrence

namespace Rhythm.E

open Finset Filter Topology intervalIntegral

/-- J a b = ∫₀¹ x^a (x-1)^b e^x dx. -/
noncomputable def J (a b : ℕ) : ℝ := ∫ x in (0:ℝ)..1, x ^ a * (x - 1) ^ b * Real.exp x

theorem J_cont (a b : ℕ) : Continuous fun x : ℝ => x ^ a * (x - 1) ^ b * Real.exp x :=
  ((continuous_id.pow a).mul ((continuous_id.sub continuous_const).pow b)).mul Real.continuous_exp

/-- x − (x − 1) = 1 under the integral. -/
theorem J_split (a b : ℕ) : J (a + 1) b = J a (b + 1) + J a b := by
  unfold J
  rw [← integral_add ((J_cont _ _).intervalIntegrable _ _) ((J_cont _ _).intervalIntegrable _ _)]
  refine integral_congr fun x _ => ?_
  ring

/-- Integration by parts. -/
theorem J_parts (a b : ℕ) :
    J (a + 1) (b + 1) + (a + 1) * J a (b + 1) + (b + 1) * J (a + 1) b = 0 := by
  have hd : ∀ x ∈ Set.uIcc (0:ℝ) 1, HasDerivAt (fun x : ℝ => x ^ (a + 1) * (x - 1) ^ (b + 1) * Real.exp x)
      (x ^ (a + 1) * (x - 1) ^ (b + 1) * Real.exp x + (a + 1) * (x ^ a * (x - 1) ^ (b + 1) * Real.exp x)
        + (b + 1) * (x ^ (a + 1) * (x - 1) ^ b * Real.exp x)) x := by
    intro x _
    have h1 := (hasDerivAt_id' x).fun_pow (a + 1)
    have h2 := ((hasDerivAt_id' x).sub_const 1).fun_pow (b + 1)
    have h3 := (h1.fun_mul h2).fun_mul (Real.hasDerivAt_exp x)
    refine h3.congr_deriv ?_
    simp only [Nat.add_sub_cancel]; push_cast; ring
  have hc : Continuous fun x : ℝ => x ^ (a + 1) * (x - 1) ^ (b + 1) * Real.exp x
        + (a + 1) * (x ^ a * (x - 1) ^ (b + 1) * Real.exp x)
        + (b + 1) * (x ^ (a + 1) * (x - 1) ^ b * Real.exp x) := by
    have := J_cont (a + 1) (b + 1); have := J_cont a (b + 1); have := J_cont (a + 1) b
    fun_prop
  have h := integral_eq_sub_of_hasDerivAt hd (hc.intervalIntegrable _ _)
  have i1 := (J_cont (a + 1) (b + 1)).intervalIntegrable (μ := MeasureTheory.volume) 0 1
  have i2 := ((J_cont a (b + 1)).const_mul ((a : ℝ) + 1)).intervalIntegrable (μ := MeasureTheory.volume) 0 1
  have i3 := ((J_cont (a + 1) b).const_mul ((b : ℝ) + 1)).intervalIntegrable (μ := MeasureTheory.volume) 0 1
  rw [integral_add (i1.add i2) i3, integral_add i1 i2, integral_const_mul, integral_const_mul] at h
  unfold J; rw [h]; simp

theorem J_bound (a b : ℕ) : |J a b| ≤ Real.exp 1 := by
  have := norm_integral_le_of_norm_le_const (a := (0:ℝ)) (b := 1) (C := Real.exp 1)
    (f := fun x : ℝ => x ^ a * (x - 1) ^ b * Real.exp x) (by
      intro x hx
      rw [Set.uIoc_of_le zero_le_one] at hx
      rw [Real.norm_eq_abs, abs_mul, abs_mul, abs_pow, abs_pow, abs_of_pos (Real.exp_pos x)]
      have h1 : |x| ^ a ≤ 1 := pow_le_one₀ (abs_nonneg _) (by rw [abs_le]; constructor <;> linarith [hx.1, hx.2])
      have h2 : |x - 1| ^ b ≤ 1 :=
        pow_le_one₀ (abs_nonneg _) (by rw [abs_le]; constructor <;> linarith [hx.1, hx.2])
      have h3 : Real.exp x ≤ Real.exp 1 := Real.exp_le_exp.mpr hx.2
      calc |x| ^ a * |x - 1| ^ b * Real.exp x ≤ 1 * 1 * Real.exp 1 := by
            gcongr
        _ = Real.exp 1 := by ring)
  unfold J; simpa using this

theorem J_zero_one : J 0 1 = 2 - Real.exp 1 := by
  have hd : ∀ x ∈ Set.uIcc (0:ℝ) 1, HasDerivAt (fun x : ℝ => (x - 2) * Real.exp x)
      (x ^ 0 * (x - 1) ^ 1 * Real.exp x) x := by
    intro x _
    have h := ((hasDerivAt_id' x).sub_const 2).fun_mul (Real.hasDerivAt_exp x)
    refine h.congr_deriv ?_
    ring
  have h := integral_eq_sub_of_hasDerivAt hd ((J_cont 0 1).intervalIntegrable _ _)
  unfold J; rw [h]; simp only [Real.exp_zero]; ring

theorem J_zero_zero : J 0 0 = Real.exp 1 - 1 := by
  unfold J; simp

theorem J_one_one : J 1 1 = Real.exp 1 - 3 := by
  have h1 := J_parts 0 0
  have h2 := J_split 0 0
  have h3 := J_zero_one
  have h4 := J_zero_zero
  simp only [zero_add, Nat.cast_zero] at h1 h2
  linarith

/-- The error q_n e − p_n. -/
noncomputable def err (n : ℕ) : ℝ := q n * Real.exp 1 - p n

theorem err_step (n : ℕ) : err (n + 2) = a (n + 2) * err (n + 1) + err n := by
  unfold err; rw [q_step, p_step]; push_cast; ring

/-- Hermite's integrals: the errors are integrals. -/
theorem err_closed (n : ℕ) :
    err (3 * n) = -(J n (n + 1) / n.factorial)
      ∧ err (3 * n + 1) = J (n + 1) (n + 1) / (n + 1).factorial := by
  induction n with
  | zero =>
    constructor
    · simp only [err, q, p]; simp; rw [J_zero_one]; ring
    · simp only [err, q, p]; simp; rw [J_one_one]
  | succ n ih =>
    obtain ⟨h0, h1⟩ := ih
    have f1 : ((n + 1).factorial : ℝ) = (n + 1) * n.factorial := by
      rw [Nat.factorial_succ]; push_cast; ring
    have f2 : ((n + 2).factorial : ℝ) = (n + 2) * ((n + 1) * n.factorial) := by
      rw [Nat.factorial_succ, Nat.factorial_succ]; push_cast; ring
    have hf : (n.factorial : ℝ) ≠ 0 := by positivity
    have hn1 : (n : ℝ) + 1 ≠ 0 := by positivity
    have hn2 : (n : ℝ) + 2 ≠ 0 := by positivity
    have s1 := J_split (n + 1) n
    have s2 := J_split n n
    have s3 := J_split (n + 1) (n + 1)
    have p1 := J_parts n n
    have p2 := J_parts (n + 1) n
    have p3 := J_parts (n + 1) (n + 1)
    have e2 : err (3 * n + 2) = -(J (n + 2) (n + 1) / (n + 1).factorial) := by
      have := err_step (3 * n)
      rw [a_two] at this
      rw [this, h0, h1, f1]; push_cast
      field_simp
      push_cast at p2
      linear_combination p2 - p1 - ((n : ℝ) + 1) * s1
    have e3 : err (3 * n + 3) = -(J (n + 1) (n + 2) / (n + 1).factorial) := by
      have := err_step (3 * n + 1)
      rw [a_three] at this
      rw [this, e2, h1]; push_cast
      field_simp
      linear_combination -s3
    refine ⟨by rw [show 3 * (n + 1) = 3 * n + 3 by ring]; exact e3, ?_⟩
    have := err_step (3 * n + 2)
    rw [show 3 * n + 2 + 2 = 3 * (n + 1) + 1 by ring, a_one] at this
    rw [this, show 3 * n + 2 + 1 = 3 * n + 3 by ring, e3, e2, show n + 1 + 1 = n + 2 by ring, f2, f1]
    push_cast
    field_simp
    push_cast at p3
    linear_combination -p3

theorem err_closed_two (n : ℕ) :
    err (3 * n + 2) = -(J (n + 2) (n + 1) / (n + 1).factorial) := by
  have h3 := (err_closed (n + 1)).1
  have h1 := (err_closed n).2
  have hs := err_step (3 * n + 1)
  rw [a_three] at hs
  rw [show 3 * (n + 1) = 3 * n + 1 + 2 by ring, hs, h1] at h3
  have s3 := J_split (n + 1) (n + 1)
  have hf : ((n + 1).factorial : ℝ) ≠ 0 := by positivity
  rw [show 3 * n + 2 = 3 * n + 1 + 1 by ring]
  push_cast at h3
  field_simp at h3 ⊢
  linarith

/-- The error is at most e divided by a factorial. -/
theorem err_bound (k : ℕ) : |err k| ≤ Real.exp 1 / (k / 3).factorial := by
  obtain ⟨n, rfl | rfl | rfl⟩ : ∃ n, k = 3 * n ∨ k = 3 * n + 1 ∨ k = 3 * n + 2 := ⟨k / 3, by omega⟩
  · rw [(err_closed n).1, abs_neg, abs_div, Nat.abs_cast, show 3 * n / 3 = n by omega]
    gcongr; exact J_bound _ _
  · rw [(err_closed n).2, abs_div, Nat.abs_cast, show (3 * n + 1) / 3 = n by omega]
    refine le_trans (div_le_div_of_nonneg_right (J_bound _ _) (by positivity)) ?_
    gcongr
    omega
  · rw [err_closed_two, abs_neg, abs_div, Nat.abs_cast, show (3 * n + 2) / 3 = n by omega]
    refine le_trans (div_le_div_of_nonneg_right (J_bound _ _) (by positivity)) ?_
    gcongr
    omega

theorem err_tendsto : Tendsto err atTop (𝓝 0) := by
  have hdiv : Tendsto (fun k : ℕ => k / 3) atTop atTop :=
    tendsto_atTop.2 fun b => eventually_atTop.2 ⟨3 * b, fun k hk => by omega⟩
  have h1 := (FloorSemiring.tendsto_pow_div_factorial_atTop (1 : ℝ)).comp hdiv
  have h2 : Tendsto (fun k : ℕ => Real.exp 1 / ((k / 3).factorial : ℝ)) atTop (𝓝 0) := by
    have := h1.const_mul (Real.exp 1)
    simpa [div_eq_mul_inv] using this
  exact squeeze_zero_norm (fun k => by rw [Real.norm_eq_abs]; exact err_bound k) h2

theorem q_pos (n : ℕ) : 1 ≤ q n := by
  rcases n with _ | _ | n
  · decide
  · decide
  · have := (lt_q n).1; show 1 ≤ q (n + 2); omega

/-- Euler's theorem: the fractions built from the terms 2; 1, 2, 1, 1, 4, 1, 1, 6, … tend to e. -/
theorem tendsto_e : Tendsto (fun n => (p n : ℝ) / q n) atTop (𝓝 (Real.exp 1)) := by
  have h : ∀ n, (p n : ℝ) / q n = Real.exp 1 - err n / q n := by
    intro n
    have : (q n : ℝ) ≠ 0 := by have := q_pos n; positivity
    unfold err; field_simp; ring
  have h2 : Tendsto (fun n => err n / q n) atTop (𝓝 0) := by
    refine squeeze_zero_norm (fun n => ?_) (tendsto_norm_zero.comp err_tendsto)
    rw [norm_div, Function.comp]
    refine div_le_self (norm_nonneg _) ?_
    rw [Real.norm_natCast]; exact_mod_cast q_pos n
  simp only [h]
  simpa using tendsto_const_nhds.sub h2

/-- How close: |e − p_n/q_n| ≤ e / ((n/3)! q_n). -/
theorem e_close (n : ℕ) : |Real.exp 1 - (p n : ℝ) / q n| ≤ Real.exp 1 / ((n / 3).factorial * q n) := by
  have hq : (0 : ℝ) < q n := by have := q_pos n; positivity
  have : Real.exp 1 - (p n : ℝ) / q n = err n / q n := by unfold err; field_simp
  rw [this, abs_div, abs_of_pos hq, ← div_div]
  exact div_le_div_of_nonneg_right (err_bound n) hq.le

/-! ### The terms are the ones Mathlib's own definition gives for e -/

theorem J_sign (a b : ℕ) : 0 < (-1) ^ b * J a b := by
  have h : (-1) ^ b * J a b = ∫ x in (0:ℝ)..1, x ^ a * (1 - x) ^ b * Real.exp x := by
    unfold J; rw [← integral_const_mul]
    refine integral_congr fun x _ => ?_
    show (-1) ^ b * (x ^ a * (x - 1) ^ b * Real.exp x) = x ^ a * (1 - x) ^ b * Real.exp x
    rw [show (1 - x) = (-1) * (x - 1) by ring, mul_pow]; ring
  rw [h]
  have hc : Continuous fun x : ℝ => x ^ a * (1 - x) ^ b * Real.exp x := by fun_prop
  refine intervalIntegral_pos_of_pos_on (hc.intervalIntegrable _ _) (fun x hx => ?_) zero_lt_one
  have h1 : 0 < x := hx.1
  have h2 : 0 < 1 - x := by linarith [hx.2]
  positivity

/-- The size of the error: d k = (-1)^k (q_k e − p_k). -/
noncomputable def d (k : ℕ) : ℝ := (-1) ^ k * err k

theorem d_pos (k : ℕ) : 0 < d k := by
  unfold d
  obtain ⟨n, rfl | rfl | rfl⟩ : ∃ n, k = 3 * n ∨ k = 3 * n + 1 ∨ k = 3 * n + 2 := ⟨k / 3, by omega⟩
  · have h3 : ((-1 : ℝ)) ^ (3 * n) = (-1) ^ n := by rw [pow_mul]; norm_num
    have := J_sign n (n + 1)
    rw [h3, (err_closed n).1]
    have e : (-1 : ℝ) ^ n * -(J n (n + 1) / n.factorial) = ((-1) ^ (n + 1) * J n (n + 1)) / n.factorial := by
      rw [pow_succ]; ring
    rw [e]; positivity
  · have h3 : ((-1 : ℝ)) ^ (3 * n + 1) = (-1) ^ (n + 1) := by
      rw [pow_succ, pow_mul, pow_succ (-1 : ℝ) n]; norm_num
    have := J_sign (n + 1) (n + 1)
    rw [h3, (err_closed n).2, ← mul_div_assoc]; positivity
  · have h3 : ((-1 : ℝ)) ^ (3 * n + 2) = (-1) ^ n := by rw [pow_add, pow_mul]; norm_num
    have := J_sign (n + 2) (n + 1)
    rw [h3, err_closed_two]
    have e : (-1 : ℝ) ^ n * -(J (n + 2) (n + 1) / (n + 1).factorial)
        = ((-1) ^ (n + 1) * J (n + 2) (n + 1)) / (n + 1).factorial := by
      rw [pow_succ]; ring
    rw [e]; positivity

theorem d_zero : d 0 = Real.exp 1 - 2 := by simp [d, err, q, p]
theorem d_one : d 1 = 3 - Real.exp 1 := by simp [d, err, q, p]

theorem d_step (k : ℕ) : d (k + 2) = d k - a (k + 2) * d (k + 1) := by
  unfold d; rw [err_step, pow_succ, pow_succ]; ring

theorem d_lt (k : ℕ) : d (k + 1) < d k := by
  have h := d_step k
  have h2 := d_pos (k + 2)
  have h1 := d_pos (k + 1)
  have ha : (1 : ℝ) ≤ a (k + 2) := by exact_mod_cast a_pos (k + 2)
  nlinarith

/-- The complete quotients: θ k = d k / d (k+1). -/
noncomputable def θ (k : ℕ) : ℝ := d k / d (k + 1)

theorem θ_gt (k : ℕ) : 1 < θ k := by
  unfold θ; rw [one_lt_div (d_pos _)]; exact d_lt k

theorem θ_step (k : ℕ) : θ k = a (k + 2) + (θ (k + 1))⁻¹ := by
  unfold θ
  have h := d_step k
  have h1 := (d_pos (k + 1)).ne'
  rw [inv_div, show k + 1 + 1 = k + 2 by ring, h]; field_simp; ring

theorem θ_floor (k : ℕ) : ⌊θ k⌋ = a (k + 2) := by
  have h := θ_step k
  have h1 := θ_gt (k + 1)
  have h2 : 0 < (θ (k + 1))⁻¹ := by positivity
  have h3 : (θ (k + 1))⁻¹ < 1 := inv_lt_one_of_one_lt₀ h1
  rw [Int.floor_eq_iff]; push_cast; constructor <;> linarith

theorem θ_fract (k : ℕ) : Int.fract (θ k) = (θ (k + 1))⁻¹ := by
  have h := θ_step k
  rw [Int.fract, θ_floor]; push_cast; linarith

open GenContFract in
theorem θ_terms (n : ℕ) : ∀ k, (GenContFract.of (θ k)).s.get? n = some ⟨1, (a (k + n + 3) : ℝ)⟩ := by
  induction n with
  | zero =>
    intro k
    have hf : Int.fract (θ k) ≠ 0 := by
      rw [θ_fract]; have := θ_gt (k + 1); positivity
    have := of_s_head hf
    rw [θ_fract, inv_inv, θ_floor] at this
    simpa [Stream'.Seq.head] using this
  | succ n ih =>
    intro k
    rw [of_s_succ, θ_fract, inv_inv, ih (k + 1)]
    rw [show k + 1 + n + 3 = k + (n + 1) + 3 by ring]

open GenContFract in
/-- The whole-number part of e is 2. -/
theorem e_head : (GenContFract.of (Real.exp 1)).h = 2 := by
  rw [of_h_eq_floor]
  have h0 := d_pos 0
  have h1 := d_pos 1
  rw [d_zero] at h0; rw [d_one] at h1
  have : ⌊Real.exp 1⌋ = 2 := by
    rw [Int.floor_eq_iff]; push_cast; constructor <;> linarith
  rw [this]; norm_num

open GenContFract in
/-- Euler's theorem, for Mathlib's own definition of the continued fraction of a number: the terms of e after
the 2 are a 1, a 2, a 3, …, that is 1, 2, 1, 1, 4, 1, 1, 6, … -/
theorem e_terms (n : ℕ) : (GenContFract.of (Real.exp 1)).s.get? n = some ⟨1, (a (n + 1) : ℝ)⟩ := by
  have h0 := d_pos 0
  have h1 := d_pos 1
  have e0 := d_zero
  have e1 := d_one
  have hfl : ⌊Real.exp 1⌋ = 2 := by
    rw [Int.floor_eq_iff]; push_cast; constructor <;> linarith
  have hfr : Int.fract (Real.exp 1) = d 0 := by rw [Int.fract, hfl, e0]; norm_num
  -- the first complete quotient t₁ = 1 / d 0
  have ht : (d 0)⁻¹ = 1 + (θ 0)⁻¹ := by
    unfold θ; rw [inv_div]; field_simp; linarith
  have hθ := θ_gt 0
  have hi0 : 0 < (θ 0)⁻¹ := by positivity
  have hi1 : (θ 0)⁻¹ < 1 := inv_lt_one_of_one_lt₀ hθ
  have hfl1 : ⌊(d 0)⁻¹⌋ = 1 := by
    rw [Int.floor_eq_iff]; push_cast; constructor <;> linarith
  have hfr1 : Int.fract (d 0)⁻¹ = (θ 0)⁻¹ := by rw [Int.fract, hfl1, ht]; norm_num
  rcases n with _ | n
  · have := of_s_head (v := Real.exp 1) (by rw [hfr]; exact h0.ne')
    rw [hfr, hfl1] at this
    simpa [Stream'.Seq.head, a] using this
  rw [of_s_succ, hfr]
  rcases n with _ | n
  · have := of_s_head (v := (d 0)⁻¹) (by rw [hfr1]; positivity)
    rw [hfr1, inv_inv, θ_floor] at this
    simpa [Stream'.Seq.head] using this
  · rw [of_s_succ, hfr1, inv_inv, θ_terms n 0]
    rw [show 0 + n + 3 = n + 1 + 1 + 1 by ring]

open GenContFract in
/-- The top and bottom numbers p and q are the ones Mathlib's definition gives for e. -/
theorem e_nums_dens (n : ℕ) :
    ((GenContFract.of (Real.exp 1)).nums n = p n ∧ (GenContFract.of (Real.exp 1)).dens n = q n)
    ∧ ((GenContFract.of (Real.exp 1)).nums (n + 1) = p (n + 1)
      ∧ (GenContFract.of (Real.exp 1)).dens (n + 1) = q (n + 1)) := by
  induction n with
  | zero =>
    have h0 := e_terms 0
    refine ⟨⟨?_, ?_⟩, ?_, ?_⟩
    · rw [zeroth_num_eq_h, e_head]; simp [p]
    · simp [q]
    · rw [first_num_eq h0, e_head]; simp [p, a]; norm_num
    · rw [first_den_eq h0]; simp [q, a]
  | succ n ih =>
    refine ⟨ih.2, ?_, ?_⟩
    · rw [nums_recurrence (e_terms (n + 1)) ih.1.1 ih.2.1, p_step]; push_cast; ring
    · rw [dens_recurrence (e_terms (n + 1)) ih.1.2 ih.2.2, q_step]; push_cast; ring

/-- The fractions p_n / q_n are the convergents of e. -/
theorem e_convs (n : ℕ) : (GenContFract.of (Real.exp 1)).convs n = (p n : ℝ) / q n := by
  rw [GenContFract.conv_eq_num_div_den, (e_nums_dens n).1.1, (e_nums_dens n).1.2]

end Rhythm.E
