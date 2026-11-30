/-
Crowding Out the Good: old news (Proposition 5), at the level of the characteristic equation.

Near the plateau, with news that is late by a fixed delay τ, the crowd's deviation n obeys
    n'(t) = -b n(t) - b G n(t - τ),
and n = e^{λ t} is a solution exactly when   λ + b + b G e^{-λ τ} = 0.

  * If G < 1, every root λ has negative real part, for every delay τ ≥ 0  (`delay_roots_left`).
  * If G > 1, then at the delay τc = arccos(-1/G) / (b √(G² - 1)) there is a root i ω on the imaginary axis,
    with ω = b √(G² - 1)  (`critical_delay_root`): this is where the swing is born.

Not proved here: that for G > 1 the plateau is stable for every delay below τc and unstable above it (the paper
cites the classical result), and the step from the roots to the behaviour of the full equation.

Checked with Lean 4.36.0 and Mathlib v4.36.0:   lake env lean Delay.lean
-/
import Mathlib.Analysis.Real.Sqrt
import Mathlib.Analysis.Complex.Trigonometric
import Mathlib.Analysis.Complex.Norm
import Mathlib.Analysis.SpecialFunctions.Trigonometric.Inverse
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Ring
import Mathlib.Tactic.LinearCombination

namespace Crowding

/-- **Below a gain of one, no delay can destabilize the plateau.** Every root of the characteristic equation
`λ + b + b G e^{-λ τ} = 0` has negative real part, whatever the delay `τ ≥ 0`. -/
theorem delay_roots_left {b G τ : ℝ} (hb : 0 < b) (hG0 : 0 ≤ G) (hG : G < 1) (hτ : 0 ≤ τ) (z : ℂ)
    (hz : z + (b : ℂ) + (b : ℂ) * (G : ℂ) * Complex.exp (-z * (τ : ℂ)) = 0) : z.re < 0 := by
  by_contra hre
  have hre0 : 0 ≤ z.re := not_lt.mp hre
  have h1 : z + (b : ℂ) = -((b : ℂ) * (G : ℂ) * Complex.exp (-z * (τ : ℂ))) := by
    linear_combination hz
  have hexp : ‖Complex.exp (-z * (τ : ℂ))‖ = Real.exp (-(z.re * τ)) := by
    rw [Complex.norm_exp]
    congr 1
    simp [Complex.mul_re]
  have h2 : ‖z + (b : ℂ)‖ = b * G * Real.exp (-(z.re * τ)) := by
    rw [h1, norm_neg, norm_mul, norm_mul, hexp, Complex.norm_real, Complex.norm_real,
      Real.norm_of_nonneg hb.le, Real.norm_of_nonneg hG0]
  have h3 : z.re + b ≤ ‖z + (b : ℂ)‖ := by
    have := Complex.re_le_norm (z + (b : ℂ))
    simpa using this
  have h4 : Real.exp (-(z.re * τ)) ≤ 1 :=
    Real.exp_le_one_iff.mpr (by have := mul_nonneg hre0 hτ; linarith)
  have h5 : b * G * Real.exp (-(z.re * τ)) ≤ b * G * 1 :=
    mul_le_mul_of_nonneg_left h4 (mul_nonneg hb.le hG0)
  have h6 : b * G < b := by
    have := mul_lt_mul_of_pos_left hG hb
    linarith
  linarith

/-- **Above a gain of one, some delay puts a root on the imaginary axis.** With `ω = b √(G² - 1)` and
`τc = arccos(-1/G) / ω`, the number `i ω` solves the characteristic equation. -/
theorem critical_delay_root {b G : ℝ} (hb : 0 < b) (hG : 1 < G) :
    ((b * Real.sqrt (G ^ 2 - 1) : ℝ) : ℂ) * Complex.I + (b : ℂ)
      + (b : ℂ) * (G : ℂ) * Complex.exp (-(((b * Real.sqrt (G ^ 2 - 1) : ℝ) : ℂ) * Complex.I)
          * ((Real.arccos (-1 / G) / (b * Real.sqrt (G ^ 2 - 1)) : ℝ) : ℂ)) = 0 := by
  have hG0 : 0 < G := by linarith
  have hpos : 0 < G ^ 2 - 1 := by nlinarith
  set s : ℝ := Real.sqrt (G ^ 2 - 1) with hs
  have hs0 : 0 < s := Real.sqrt_pos.mpr hpos
  have hs2 : s ^ 2 = G ^ 2 - 1 := Real.sq_sqrt hpos.le
  set ω : ℝ := b * s with hω
  have hω0 : 0 < ω := mul_pos hb hs0
  set θ : ℝ := Real.arccos (-1 / G) with hθ
  -- the exponent is -θ i
  have harg : -((ω : ℂ) * Complex.I) * ((θ / ω : ℝ) : ℂ) = ((-θ : ℝ) : ℂ) * Complex.I := by
    have hωC : (ω : ℂ) ≠ 0 := Complex.ofReal_ne_zero.mpr hω0.ne'
    push_cast
    field_simp
  rw [harg]
  -- cos θ = -1/G and sin θ = s/G
  have hrange1 : (-1 : ℝ) ≤ -1 / G := by
    rw [le_div_iff₀ hG0]; linarith
  have hrange2 : -1 / G ≤ (1 : ℝ) := by
    rw [div_le_iff₀ hG0]; linarith
  have hcos : Real.cos θ = -1 / G := Real.cos_arccos hrange1 hrange2
  have hsin : Real.sin θ = s / G := by
    rw [hθ, Real.sin_arccos]
    have e : 1 - (-1 / G) ^ 2 = (s / G) ^ 2 := by
      have e1 : (s / G) ^ 2 = (G ^ 2 - 1) / G ^ 2 := by rw [div_pow, hs2]
      rw [e1]
      field_simp
    rw [e, Real.sqrt_sq (by positivity)]
  have hGs : b * G * (s / G) = b * s := by field_simp
  have hGc : b * G * (-1 / G) = -b := by field_simp
  apply Complex.ext
  · simp only [Complex.add_re, Complex.mul_re, Complex.mul_im, Complex.ofReal_re,
      Complex.ofReal_im, Complex.I_re, Complex.I_im, Complex.exp_ofReal_mul_I_re,
      Complex.exp_ofReal_mul_I_im, Complex.zero_re, Real.cos_neg, Real.sin_neg, hcos, hsin]
    linear_combination hGc
  · simp only [Complex.add_im, Complex.mul_re, Complex.mul_im, Complex.ofReal_re,
      Complex.ofReal_im, Complex.I_re, Complex.I_im, Complex.exp_ofReal_mul_I_re,
      Complex.exp_ofReal_mul_I_im, Complex.zero_im, Real.cos_neg, Real.sin_neg, hcos, hsin]
    rw [hω]
    linear_combination (-1 : ℝ) * hGs

/-- The critical delay is positive, and the frequency of the swing born there is `b √(G² - 1)`. -/
theorem critical_delay_pos {b G : ℝ} (hb : 0 < b) (hG : 1 < G) :
    0 < Real.arccos (-1 / G) / (b * Real.sqrt (G ^ 2 - 1)) := by
  have hG0 : 0 < G := by linarith
  have hpos : 0 < G ^ 2 - 1 := by nlinarith
  have hs0 : 0 < Real.sqrt (G ^ 2 - 1) := Real.sqrt_pos.mpr hpos
  apply div_pos _ (mul_pos hb hs0)
  rw [Real.arccos_pos]
  rw [div_lt_iff₀ hG0]; linarith

end Crowding
