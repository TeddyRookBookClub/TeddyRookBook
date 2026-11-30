/-
Crowding Out the Good: hands as well as age (Proposition 7), for any number of stages.

With n equal first-order lags in the loop, deviations from the plateau grow or die like e^{λ t} where
    (λ + b)ⁿ + G bⁿ = 0.
Write the gain as G = gⁿ with g > 0. Main result (`stages_stable_iff`): every root has negative real part if
and only if   g cos(π / n) < 1,   that is, G < secⁿ(π / n) when n ≥ 3. For n = 1 and n = 2 the condition
always holds. And for every G > 1 some number of stages gives a root that does not decay
(`stages_unstable_of_gain_gt_one`).

Checked with Lean 4.36.0 and Mathlib v4.36.0:   lake env lean Stages.lean
-/
import Mathlib.Analysis.SpecialFunctions.Complex.Log
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Ring
import Mathlib.Tactic.LinearCombination

namespace Crowding

open Complex in
/-- The root nearest the right half-plane: `λ = b g e^{iπ/n} - b`. -/
theorem stages_root {n : ℕ} (hn : 0 < n) (b g : ℝ) :
    ((((b * g : ℝ) : ℂ) * Complex.exp (((Real.pi / n : ℝ) : ℂ) * Complex.I) - (b : ℂ)) + (b : ℂ)) ^ n
      + ((g ^ n : ℝ) : ℂ) * (b : ℂ) ^ n = 0 := by
  have hnC : (n : ℂ) ≠ 0 := Nat.cast_ne_zero.mpr hn.ne'
  have hexp : Complex.exp (((Real.pi / n : ℝ) : ℂ) * Complex.I) ^ n = -1 := by
    rw [← Complex.exp_nat_mul]
    have e : (n : ℂ) * (((Real.pi / n : ℝ) : ℂ) * Complex.I) = (Real.pi : ℂ) * Complex.I := by
      push_cast
      field_simp
    rw [e, Complex.exp_pi_mul_I]
  rw [sub_add_cancel, mul_pow, hexp]
  push_cast
  ring

/-- Its real part is `b (g cos(π/n) - 1)`. -/
theorem stages_root_re {n : ℕ} (b g : ℝ) :
    (((b * g : ℝ) : ℂ) * Complex.exp (((Real.pi / n : ℝ) : ℂ) * Complex.I) - (b : ℂ)).re
      = b * (g * Real.cos (Real.pi / n) - 1) := by
  rw [Complex.sub_re, Complex.re_ofReal_mul, Complex.exp_ofReal_mul_I_re, Complex.ofReal_re]
  ring

/-- Any `w` with `wⁿ = -(g b)ⁿ` has real part at most `g b cos(π/n)`. -/
theorem re_le_of_pow_eq {n : ℕ} (hn : 0 < n) {b g : ℝ} (hb : 0 < b) (hg : 0 < g) {w : ℂ}
    (hw : w ^ n = -(((g * b : ℝ) : ℂ) ^ n)) : w.re ≤ g * b * Real.cos (Real.pi / n) := by
  have hgb : 0 < g * b := mul_pos hg hb
  have hnR : (0 : ℝ) < n := Nat.cast_pos.mpr hn
  -- the size of w
  have hnorm : ‖w‖ = g * b := by
    have h1 : ‖w‖ ^ n = (g * b) ^ n := by
      rw [← norm_pow, hw, norm_neg, norm_pow, Complex.norm_real, Real.norm_of_nonneg hgb.le]
    exact (pow_left_inj₀ (norm_nonneg w) hgb.le hn.ne').mp h1
  -- polar form
  set θ : ℝ := Complex.arg w with hθ
  have hpolar : ((g * b : ℝ) : ℂ) * Complex.exp ((θ : ℂ) * Complex.I) = w := by
    have := Complex.norm_mul_exp_arg_mul_I w
    rw [hnorm] at this
    exact this
  -- e^{i n θ} = -1 = e^{i π}
  have hexp : Complex.exp ((n : ℂ) * ((θ : ℂ) * Complex.I)) = Complex.exp ((Real.pi : ℂ) * Complex.I) := by
    rw [Complex.exp_pi_mul_I, Complex.exp_nat_mul]
    have h2 : (((g * b : ℝ) : ℂ) * Complex.exp ((θ : ℂ) * Complex.I)) ^ n
        = -(((g * b : ℝ) : ℂ) ^ n) := by rw [hpolar]; exact hw
    rw [mul_pow] at h2
    have hne : (((g * b : ℝ) : ℂ)) ^ n ≠ 0 :=
      pow_ne_zero _ (Complex.ofReal_ne_zero.mpr hgb.ne')
    have h3 : ((g * b : ℝ) : ℂ) ^ n * Complex.exp ((θ : ℂ) * Complex.I) ^ n
        = ((g * b : ℝ) : ℂ) ^ n * (-1) := by rw [h2]; ring
    exact mul_left_cancel₀ hne h3
  obtain ⟨k, hk⟩ := Complex.exp_eq_exp_iff_exists_int.mp hexp
  -- n θ = π + 2 π k
  have hreal : (n : ℝ) * θ = Real.pi + k * (2 * Real.pi) := by
    have him := congrArg Complex.im hk
    simpa using him
  -- so |θ| ≥ π / n
  have habs : Real.pi / n ≤ |θ| := by
    rcases le_or_gt 0 k with hk0 | hk0
    · have hkR : (0 : ℝ) ≤ k := by exact_mod_cast hk0
      have h1 : Real.pi ≤ (n : ℝ) * θ := by
        rw [hreal]; nlinarith [Real.pi_pos]
      have h2 : Real.pi / n ≤ θ := by
        rw [div_le_iff₀ hnR]; linarith
      exact le_trans h2 (le_abs_self θ)
    · have hk1 : k ≤ -1 := by omega
      have hkR : (k : ℝ) ≤ -1 := by exact_mod_cast hk1
      have h1 : (n : ℝ) * θ ≤ -Real.pi := by
        rw [hreal]; nlinarith [Real.pi_pos]
      have h2 : Real.pi / n ≤ -θ := by
        rw [div_le_iff₀ hnR]; linarith
      exact le_trans h2 (neg_le_abs θ)
  have hcos : Real.cos θ ≤ Real.cos (Real.pi / n) := by
    rw [← Real.cos_abs θ]
    exact Real.cos_le_cos_of_nonneg_of_le_pi (by positivity) (Complex.abs_arg_le_pi w) habs
  -- the real part
  have hre : w.re = g * b * Real.cos θ := by
    rw [← hpolar, Complex.re_ofReal_mul, Complex.exp_ofReal_mul_I_re]
  rw [hre]
  exact mul_le_mul_of_nonneg_left hcos hgb.le

/-- **Proposition 7 for any number of stages.** With gain `G = gⁿ`, every root of `(λ + b)ⁿ + G bⁿ` has negative
real part if and only if `g cos(π / n) < 1`. -/
theorem stages_stable_iff {n : ℕ} (hn : 0 < n) {b g : ℝ} (hb : 0 < b) (hg : 0 < g) :
    (∀ z : ℂ, (z + (b : ℂ)) ^ n + ((g ^ n : ℝ) : ℂ) * (b : ℂ) ^ n = 0 → z.re < 0) ↔
      g * Real.cos (Real.pi / n) < 1 := by
  constructor
  · intro hst
    have h := hst _ (stages_root hn b g)
    rw [stages_root_re] at h
    by_contra hc
    have : 0 ≤ b * (g * Real.cos (Real.pi / n) - 1) := mul_nonneg hb.le (by linarith [not_lt.mp hc])
    linarith
  · intro hlt z hz
    have hw : (z + (b : ℂ)) ^ n = -(((g * b : ℝ) : ℂ) ^ n) := by
      push_cast
      rw [mul_pow]
      push_cast at hz
      linear_combination hz
    have h1 := re_le_of_pow_eq hn hb hg hw
    have h2 : (z + (b : ℂ)).re = z.re + b := by simp
    rw [h2] at h1
    have h3 : g * b * Real.cos (Real.pi / n) < b := by
      have := mul_lt_mul_of_pos_left hlt hb
      linarith
    linarith

/-- For one or two stages the condition always holds: no gain can destabilize them. -/
theorem stages_one_two_always_stable {b g : ℝ} (hb : 0 < b) (hg : 0 < g) :
    (∀ z : ℂ, (z + (b : ℂ)) ^ 1 + ((g ^ 1 : ℝ) : ℂ) * (b : ℂ) ^ 1 = 0 → z.re < 0) ∧
      (∀ z : ℂ, (z + (b : ℂ)) ^ 2 + ((g ^ 2 : ℝ) : ℂ) * (b : ℂ) ^ 2 = 0 → z.re < 0) := by
  constructor
  · rw [stages_stable_iff one_pos hb hg]
    have : Real.cos (Real.pi / (1 : ℕ)) = -1 := by simp
    rw [this]; linarith
  · rw [stages_stable_iff two_pos hb hg]
    have : Real.cos (Real.pi / (2 : ℕ)) = 0 := by simp
    rw [this]; linarith

/-- **Above a gain of one, enough stages always destabilize the plateau** (Theorem 6 (ii), in the form with
stages): for every `G > 1` there is a number `n` of equal stages for which `(λ + b)ⁿ + G bⁿ` has a root whose
real part is zero or positive. -/
theorem stages_unstable_of_gain_gt_one {b G : ℝ} (hb : 0 < b) (hG : 1 < G) :
    ∃ n : ℕ, 0 < n ∧ ∃ z : ℂ, (z + (b : ℂ)) ^ n + (G : ℂ) * (b : ℂ) ^ n = 0 ∧ 0 ≤ z.re := by
  set L : ℝ := Real.log G with hL
  have hL0 : 0 < L := Real.log_pos hG
  obtain ⟨n, hn⟩ := exists_nat_ge (16 * (1 + L) / L)
  have hc16 : (16 : ℝ) < 16 * (1 + L) / L := by
    rw [lt_div_iff₀ hL0]; linarith
  have hnR : (16 : ℝ) < n := lt_of_lt_of_le hc16 hn
  have hnpos : (0 : ℝ) < n := by linarith
  have hn0 : 0 < n := by exact_mod_cast hnpos
  refine ⟨n, hn0, ?_⟩
  set x : ℝ := 1 / n with hx
  have hx0 : 0 < x := by rw [hx]; positivity
  have hx16 : x ≤ 1 / 16 := by
    rw [hx]; exact one_div_le_one_div_of_le (by norm_num) hnR.le
  -- 16 x (1 + L) ≤ L
  have hxL : 16 * x * (1 + L) ≤ L := by
    have h1 : 16 * (1 + L) ≤ n * L := (div_le_iff₀ hL0).mp hn
    have h2 : x * n = 1 := by rw [hx]; field_simp
    have h3 : x * (16 * (1 + L)) ≤ x * (n * L) := mul_le_mul_of_nonneg_left h1 hx0.le
    have h4 : x * (n * L) = L := by rw [← mul_assoc, h2, one_mul]
    linarith
  -- g = e^{L/n}, so gⁿ = G
  set g : ℝ := Real.exp (L * x) with hg
  have hgn : g ^ n = G := by
    rw [hg, ← Real.exp_nat_mul]
    have : (n : ℝ) * (L * x) = L := by rw [hx]; field_simp
    rw [this, hL, Real.exp_log (by linarith)]
  have hg1 : 1 + L * x ≤ g := by rw [hg]; linarith [Real.add_one_le_exp (L * x)]
  -- cos(π/n) ≥ 1 - 16 x²
  have hcos : 1 - 16 * x ^ 2 ≤ Real.cos (Real.pi / n) := by
    have e : Real.pi / n = Real.pi * x := by rw [hx]; ring
    rw [e]
    have hpi : Real.pi ≤ 4 := Real.pi_le_four
    have hpi0 : 0 < Real.pi := Real.pi_pos
    set u : ℝ := Real.pi * x with hu
    have hu0 : 0 ≤ u := by rw [hu]; positivity
    have hu4 : u ≤ 1 / 4 := by
      have : Real.pi * x ≤ 4 * (1 / 16) := mul_le_mul hpi hx16 hx0.le (by norm_num)
      rw [hu]; linarith
    have habs : |u| ≤ 1 := by rw [abs_of_nonneg hu0]; linarith
    have hb1 := Real.cos_bound habs
    rw [abs_of_nonneg hu0] at hb1
    have hlow := (abs_le.mp hb1).1
    have hu2 : u ^ 2 ≤ 1 / 16 := by nlinarith
    have hu4' : u ^ 4 ≤ u ^ 2 * (1 / 16) := by
      have : u ^ 4 = u ^ 2 * u ^ 2 := by ring
      rw [this]
      exact mul_le_mul_of_nonneg_left hu2 (by positivity)
    have hux : u ^ 2 ≤ 16 * x ^ 2 := by
      have : Real.pi ^ 2 ≤ 16 := by nlinarith
      have hx2 : 0 ≤ x ^ 2 := by positivity
      calc u ^ 2 = Real.pi ^ 2 * x ^ 2 := by rw [hu]; ring
        _ ≤ 16 * x ^ 2 := mul_le_mul_of_nonneg_right this hx2
    have hu2nn : 0 ≤ u ^ 2 := by positivity
    nlinarith
  -- so g cos(π/n) ≥ 1
  have hpos : 0 ≤ 1 - 16 * x ^ 2 := by nlinarith
  have hprod : (1 + L * x) * (1 - 16 * x ^ 2) ≤ g * Real.cos (Real.pi / n) :=
    mul_le_mul hg1 hcos hpos (by rw [hg]; exact (Real.exp_pos _).le)
  have hge : 1 ≤ (1 + L * x) * (1 - 16 * x ^ 2) := by
    have h1 : L * x ≤ L := by nlinarith
    have h2 : 16 * x * (1 + L * x) ≤ 16 * x * (1 + L) :=
      mul_le_mul_of_nonneg_left (by linarith) (by positivity)
    have h3 : 16 * x * (1 + L * x) ≤ L := le_trans h2 hxL
    have h4 : x * (16 * x * (1 + L * x)) ≤ x * L := mul_le_mul_of_nonneg_left h3 hx0.le
    have e : (1 + L * x) * (1 - 16 * x ^ 2) = 1 + (x * L - x * (16 * x * (1 + L * x))) := by ring
    rw [e]; linarith
  refine ⟨((b * g : ℝ) : ℂ) * Complex.exp (((Real.pi / n : ℝ) : ℂ) * Complex.I) - (b : ℂ), ?_, ?_⟩
  · have := stages_root hn0 b g
    rw [hgn] at this
    exact this
  · rw [stages_root_re]
    exact mul_nonneg hb.le (by linarith)

end Crowding
