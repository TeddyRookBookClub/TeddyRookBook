/-
Crowding Out the Good: old news (Proposition 5), at the level of the characteristic equation.

Near the plateau, with news that is late by a fixed delay τ, the crowd's deviation n obeys
    n'(t) = -b n(t) - b G n(t - τ),
and n = e^{λ t} is a solution exactly when   λ + b + b G e^{-λ τ} = 0.

  * If G < 1, every root λ has negative real part, for every delay τ ≥ 0  (`delay_roots_left`).
  * If G > 1, then at the delay τc = arccos(-1/G) / (b √(G² - 1)) there is a root i ω on the imaginary axis,
    with ω = b √(G² - 1)  (`critical_delay_root`): this is where the swing is born.

  * If G > 1 and the delay is shorter than τc, every root still has negative real part
    (`delay_roots_left_below_critical`).

Not proved here: that for G > 1 and a delay longer than τc some root has positive real part (the paper cites
the classical result), and the step from the roots to the behaviour of the full equation.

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

/-- Real and imaginary parts of the characteristic equation, for `λ = u + i v`. -/
theorem delay_parts {b G τ : ℝ} (z : ℂ)
    (hz : z + (b : ℂ) + (b : ℂ) * (G : ℂ) * Complex.exp (-z * (τ : ℂ)) = 0) :
    z.re + b + b * G * (Real.exp (-(z.re * τ)) * Real.cos (z.im * τ)) = 0 ∧
      z.im - b * G * (Real.exp (-(z.re * τ)) * Real.sin (z.im * τ)) = 0 := by
  have hwre : (-z * (τ : ℂ)).re = -(z.re * τ) := by simp [Complex.mul_re]
  have hwim : (-z * (τ : ℂ)).im = -(z.im * τ) := by simp [Complex.mul_im]
  have hre := congrArg Complex.re hz
  have him := congrArg Complex.im hz
  simp only [Complex.add_re, Complex.add_im, Complex.mul_re, Complex.mul_im, Complex.ofReal_re,
    Complex.ofReal_im, Complex.exp_re, Complex.exp_im, Complex.zero_re, Complex.zero_im, hwre, hwim,
    Real.cos_neg, Real.sin_neg] at hre him
  exact ⟨by linear_combination hre, by linear_combination him⟩

/-- **Above a gain of one, every delay shorter than the critical delay leaves the plateau stable.** For
`G > 1` and `0 ≤ τ < τc = arccos(-1/G) / (b √(G² - 1))`, every root of the characteristic equation has
negative real part. -/
theorem delay_roots_left_below_critical {b G τ : ℝ} (hb : 0 < b) (hG : 1 < G) (hτ0 : 0 ≤ τ)
    (hτ : τ < Real.arccos (-1 / G) / (b * Real.sqrt (G ^ 2 - 1))) (z : ℂ)
    (hz : z + (b : ℂ) + (b : ℂ) * (G : ℂ) * Complex.exp (-z * (τ : ℂ)) = 0) : z.re < 0 := by
  by_contra hre
  have hu : 0 ≤ z.re := not_lt.mp hre
  have hG0 : 0 < G := by linarith
  have hpos : 0 < G ^ 2 - 1 := by nlinarith
  set s : ℝ := Real.sqrt (G ^ 2 - 1) with hs
  have hs0 : 0 < s := Real.sqrt_pos.mpr hpos
  have hs2 : s ^ 2 = G ^ 2 - 1 := Real.sq_sqrt hpos.le
  set θ : ℝ := Real.arccos (-1 / G) with hθ
  obtain ⟨h1, h2⟩ := delay_parts z hz
  set u := z.re with hudef
  set v := z.im with hvdef
  set e : ℝ := Real.exp (-(u * τ)) with he
  have he0 : 0 < e := Real.exp_pos _
  have he1 : e ≤ 1 := Real.exp_le_one_iff.mpr (by have := mul_nonneg hu hτ0; linarith)
  set C := Real.cos (v * τ) with hC
  set S := Real.sin (v * τ) with hS
  have hCS : C ^ 2 + S ^ 2 = 1 := by rw [hC, hS]; exact Real.cos_sq_add_sin_sq (v * τ)
  -- (u + b)² + v² = (b G e)²
  have hmod : (u + b) ^ 2 + v ^ 2 = (b * G * e) ^ 2 := by
    have e1 : u + b = -(b * G * (e * C)) := by linarith
    have e2 : v = b * G * (e * S) := by linarith
    rw [e1, e2]
    have : (-(b * G * (e * C))) ^ 2 + (b * G * (e * S)) ^ 2 = (b * G * e) ^ 2 * (C ^ 2 + S ^ 2) := by ring
    rw [this, hCS, mul_one]
  -- so |v| ≤ b s
  have hbGe : b * G * e ≤ b * G := by
    have := mul_le_mul_of_nonneg_left he1 (mul_pos hb hG0).le
    linarith
  have hbGe0 : 0 < b * G * e := by positivity
  have hv2 : v ^ 2 ≤ (b * s) ^ 2 := by
    have h3 : (b * G * e) ^ 2 ≤ (b * G) ^ 2 := pow_le_pow_left₀ hbGe0.le hbGe 2
    have h4 : b ^ 2 ≤ (u + b) ^ 2 := pow_le_pow_left₀ hb.le (by linarith) 2
    have h5 : (b * s) ^ 2 = (b * G) ^ 2 - b ^ 2 := by rw [mul_pow, hs2]; ring
    linarith
  have hvabs : |v| ≤ b * s := abs_le_of_sq_le_sq hv2 (by positivity)
  -- cos(v τ) ≤ -1/G
  have hcos : C ≤ -1 / G := by
    have e1 : b * G * e * C = -(u + b) := by linarith
    have h3 : b * G * e * C ≤ -b := by linarith
    have h4 : b * G * e * (-1 / G) = -(b * e) := by field_simp
    have h5 : -b ≤ -(b * e) := by
      have := mul_le_mul_of_nonneg_left he1 hb.le
      linarith
    have h6 : b * G * e * C ≤ b * G * e * (-1 / G) := by linarith
    exact le_of_mul_le_mul_left h6 hbGe0
  -- but |v| τ < θ ≤ π, where cos is decreasing
  have hφ0 : 0 ≤ |v| * τ := mul_nonneg (abs_nonneg _) hτ0
  have hφlt : |v| * τ < θ := by
    have hbs : 0 < b * s := mul_pos hb hs0
    have h3 : τ * (b * s) < θ := (lt_div_iff₀ hbs).mp hτ
    have h4 : |v| * τ ≤ b * s * τ := mul_le_mul_of_nonneg_right hvabs hτ0
    linarith
  have hθπ : θ ≤ Real.pi := Real.arccos_le_pi _
  have hrange1 : (-1 : ℝ) ≤ -1 / G := by rw [le_div_iff₀ hG0]; linarith
  have hrange2 : -1 / G ≤ (1 : ℝ) := by rw [div_le_iff₀ hG0]; linarith
  have hcosθ : Real.cos θ = -1 / G := Real.cos_arccos hrange1 hrange2
  have hgt : Real.cos θ < Real.cos (|v| * τ) := Real.cos_lt_cos_of_nonneg_of_le_pi hφ0 hθπ hφlt
  have habs : Real.cos (|v| * τ) = C := by
    have : |v| * τ = |v * τ| := by rw [abs_mul, abs_of_nonneg hτ0]
    rw [this, Real.cos_abs]
  rw [hcosθ, habs] at hgt
  linarith

end Crowding
