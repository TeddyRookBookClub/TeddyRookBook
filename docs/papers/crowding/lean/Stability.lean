/-
Crowding Out the Good: the stability rule for three equations, proved from scratch.

For a real cubic  p(λ) = λ³ + c2 λ² + c1 λ + c0  (the characteristic polynomial of three linked equations):

  every complex root has negative real part   ⇔   c2 > 0,  c0 > 0  and  c0 < c2 c1      (Routh-Hurwitz).

Also: what happens on each way the test can fail, the characteristic polynomials of the two linearizations in
the paper computed as determinants, the paper's stability statements (Propositions 9 and 13) as statements
about the roots, the same test for two equations with the ringing rule (Proposition 2), and three and four
equal stages (Proposition 7; `Stages.lean` treats any number).

Not proved here: that the roots decide the stability of the full (nonlinear) equations near a resting point.
That is the linearization theorem of the textbooks.

Checked with Lean 4.36.0 and Mathlib v4.36.0:   lake env lean Stability.lean
-/
import Mathlib.Analysis.Real.Sqrt
import Mathlib.Analysis.Complex.Basic
import Mathlib.Topology.Order.IntermediateValue
import Mathlib.Topology.Instances.Real.Lemmas
import Mathlib.LinearAlgebra.Matrix.Determinant.Basic
import Mathlib.LinearAlgebra.Matrix.Notation
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Ring
import Mathlib.Tactic.LinearCombination
import Mathlib.Tactic.NormNum.Basic

namespace Crowding

/-- The cubic, over the complex numbers. -/
def cubicC (c2 c1 c0 : ℝ) (z : ℂ) : ℂ := z ^ 3 + (c2 : ℂ) * z ^ 2 + (c1 : ℂ) * z + (c0 : ℂ)

/-- The cubic, over the real numbers. -/
def cubicR (c2 c1 c0 : ℝ) (x : ℝ) : ℝ := x ^ 3 + c2 * x ^ 2 + c1 * x + c0

/-! ## Real and imaginary parts -/

/-- A complex number is a root exactly when the real and imaginary parts of the cubic both vanish. -/
theorem cubicC_eq_zero_iff (c2 c1 c0 : ℝ) (z : ℂ) :
    cubicC c2 c1 c0 z = 0 ↔
      (z.re ^ 3 - 3 * z.re * z.im ^ 2 + c2 * (z.re ^ 2 - z.im ^ 2) + c1 * z.re + c0 = 0 ∧
        3 * z.re ^ 2 * z.im - z.im ^ 3 + 2 * c2 * z.re * z.im + c1 * z.im = 0) := by
  unfold cubicC
  rw [Complex.ext_iff]
  simp only [pow_succ, pow_zero, one_mul, Complex.add_re, Complex.add_im, Complex.mul_re, Complex.mul_im,
    Complex.ofReal_re, Complex.ofReal_im, Complex.zero_re, Complex.zero_im]
  constructor
  · rintro ⟨h1, h2⟩
    exact ⟨by linear_combination h1, by linear_combination h2⟩
  · rintro ⟨h1, h2⟩
    exact ⟨by linear_combination h1, by linear_combination h2⟩

/-- A real number is a complex root exactly when it is a real root. -/
theorem cubicC_ofReal (c2 c1 c0 x : ℝ) : cubicC c2 c1 c0 (x : ℂ) = 0 ↔ cubicR c2 c1 c0 x = 0 := by
  rw [cubicC_eq_zero_iff]
  simp only [Complex.ofReal_re, Complex.ofReal_im, cubicR]
  constructor
  · rintro ⟨h1, _⟩
    linear_combination h1
  · intro h
    exact ⟨by linear_combination h, by ring⟩

/-! ## Routh-Hurwitz, the "if" direction -/

/-- If `c2 > 0`, `c0 > 0` and `c0 < c2 c1`, every root lies in the open left half-plane. -/
theorem cubic_roots_left {c2 c1 c0 : ℝ} (h2 : 0 < c2) (h0 : 0 < c0) (h : c0 < c2 * c1) (z : ℂ)
    (hz : cubicC c2 c1 c0 z = 0) : z.re < 0 := by
  obtain ⟨hre, him⟩ := (cubicC_eq_zero_iff c2 c1 c0 z).mp hz
  set x := z.re
  set y := z.im
  have h1 : 0 < c1 := by
    by_contra hc
    have : c2 * c1 ≤ 0 := mul_nonpos_of_nonneg_of_nonpos h2.le (not_lt.mp hc)
    linarith
  by_contra hx
  have hx0 : 0 ≤ x := not_lt.mp hx
  by_cases hy : y = 0
  · -- a real root that is not negative: every term is nonnegative and c0 is positive
    rw [hy] at hre
    have e1 : 0 ≤ x ^ 3 := by positivity
    have e2 : 0 ≤ c2 * x ^ 2 := by positivity
    have e3 : 0 ≤ c1 * x := by positivity
    nlinarith
  · -- a complex pair: y² = 3x² + 2 c2 x + c1
    have hq : y ^ 2 = 3 * x ^ 2 + 2 * c2 * x + c1 := by
      have hfac : y * (3 * x ^ 2 - y ^ 2 + 2 * c2 * x + c1) = 0 := by linear_combination him
      rcases mul_eq_zero.mp hfac with h' | h'
      · exact absurd h' hy
      · linarith
    have key : 8 * x ^ 3 + 8 * c2 * x ^ 2 + 2 * (c1 + c2 ^ 2) * x + (c2 * c1 - c0) = 0 := by
      linear_combination (-1 : ℝ) * hre + (-(3 * x + c2)) * hq
    have e1 : 0 ≤ 8 * x ^ 3 := by positivity
    have e2 : 0 ≤ 8 * c2 * x ^ 2 := by positivity
    have e3 : 0 ≤ 2 * (c1 + c2 ^ 2) * x := by positivity
    linarith

/-! ## Real roots -/

/-- A real cubic has a real root. -/
theorem cubic_real_root (c2 c1 c0 : ℝ) : ∃ r : ℝ, cubicR c2 c1 c0 r = 0 := by
  set M : ℝ := 1 + |c2| + |c1| + |c0| with hM
  have hM1 : 1 ≤ M := by rw [hM]; linarith [abs_nonneg c2, abs_nonneg c1, abs_nonneg c0]
  have hM0 : 0 < M := by linarith
  have hMM : M ≤ M ^ 2 := by nlinarith
  have a2 := abs_nonneg c2
  have a1 := abs_nonneg c1
  have a0 := abs_nonneg c0
  have hcont : Continuous (cubicR c2 c1 c0) := by unfold cubicR; fun_prop
  -- the size of the lower-order terms at ±M is at most (M - 1) M²
  have b2 : |c2| * M ^ 2 ≤ |c2| * M ^ 2 := le_rfl
  have b1 : |c1| * M ≤ |c1| * M ^ 2 := mul_le_mul_of_nonneg_left hMM a1
  have b0 : |c0| ≤ |c0| * M ^ 2 := by nlinarith
  have hsum : |c2| * M ^ 2 + |c1| * M ^ 2 + |c0| * M ^ 2 = (M - 1) * M ^ 2 := by rw [hM]; ring
  have hhi : 0 ≤ cubicR c2 c1 c0 M := by
    unfold cubicR
    have t2 : -(|c2| * M ^ 2) ≤ c2 * M ^ 2 := by nlinarith [neg_abs_le c2, sq_nonneg M]
    have t1 : -(|c1| * M) ≤ c1 * M := by nlinarith [neg_abs_le c1]
    have t0 : -|c0| ≤ c0 := neg_abs_le c0
    have e : M ^ 3 = (M - 1) * M ^ 2 + M ^ 2 := by ring
    nlinarith [sq_nonneg M]
  have hlo : cubicR c2 c1 c0 (-M) ≤ 0 := by
    unfold cubicR
    have t2 : c2 * (-M) ^ 2 ≤ |c2| * M ^ 2 := by nlinarith [le_abs_self c2, sq_nonneg M]
    have t1 : c1 * (-M) ≤ |c1| * M := by nlinarith [neg_abs_le c1]
    have t0 : c0 ≤ |c0| := le_abs_self c0
    have e : (-M) ^ 3 = -((M - 1) * M ^ 2 + M ^ 2) := by ring
    nlinarith [sq_nonneg M]
  have hmem : (0 : ℝ) ∈ Set.Icc (cubicR c2 c1 c0 (-M)) (cubicR c2 c1 c0 M) := ⟨hlo, hhi⟩
  obtain ⟨r, _, hr⟩ := intermediate_value_Icc (by linarith : -M ≤ M) hcont.continuousOn hmem
  exact ⟨r, hr⟩

/-- If the constant term is negative there is a positive real root (one direction grows without swinging). -/
theorem cubic_pos_root_of_neg {c2 c1 c0 : ℝ} (h0 : c0 < 0) : ∃ r : ℝ, 0 < r ∧ cubicR c2 c1 c0 r = 0 := by
  set M : ℝ := 1 + |c2| + |c1| + |c0| with hM
  have hM1 : 1 ≤ M := by rw [hM]; linarith [abs_nonneg c2, abs_nonneg c1, abs_nonneg c0]
  have hMM : M ≤ M ^ 2 := by nlinarith
  have a2 := abs_nonneg c2
  have a1 := abs_nonneg c1
  have a0 := abs_nonneg c0
  have hcont : Continuous (cubicR c2 c1 c0) := by unfold cubicR; fun_prop
  have b1 : |c1| * M ≤ |c1| * M ^ 2 := mul_le_mul_of_nonneg_left hMM a1
  have b0 : |c0| ≤ |c0| * M ^ 2 := by nlinarith
  have hsum : |c2| * M ^ 2 + |c1| * M ^ 2 + |c0| * M ^ 2 = (M - 1) * M ^ 2 := by rw [hM]; ring
  have hhi : 0 ≤ cubicR c2 c1 c0 M := by
    unfold cubicR
    have t2 : -(|c2| * M ^ 2) ≤ c2 * M ^ 2 := by nlinarith [neg_abs_le c2, sq_nonneg M]
    have t1 : -(|c1| * M) ≤ c1 * M := by nlinarith [neg_abs_le c1]
    have t0 : -|c0| ≤ c0 := neg_abs_le c0
    have e : M ^ 3 = (M - 1) * M ^ 2 + M ^ 2 := by ring
    nlinarith [sq_nonneg M]
  have hlo : cubicR c2 c1 c0 0 ≤ 0 := by unfold cubicR; simp; exact h0.le
  have hmem : (0 : ℝ) ∈ Set.Icc (cubicR c2 c1 c0 0) (cubicR c2 c1 c0 M) := ⟨hlo, hhi⟩
  obtain ⟨r, hr0, hr⟩ := intermediate_value_Icc (by linarith : (0 : ℝ) ≤ M) hcont.continuousOn hmem
  refine ⟨r, lt_of_le_of_ne hr0.1 ?_, hr⟩
  intro h
  rw [← h] at hr
  unfold cubicR at hr
  simp at hr
  linarith

/-! ## Factoring out a real root -/

/-- If `r` is a real root, the cubic is `(z - r)(z² + (c2 + r) z + (c1 + (c2 + r) r))`. -/
theorem cubic_factor {c2 c1 c0 r : ℝ} (hr : cubicR c2 c1 c0 r = 0) (z : ℂ) :
    cubicC c2 c1 c0 z
      = (z - r) * (z ^ 2 + ((c2 + r : ℝ) : ℂ) * z + ((c1 + (c2 + r) * r : ℝ) : ℂ)) := by
  have hrC : ((cubicR c2 c1 c0 r : ℝ) : ℂ) = 0 := by rw [hr]; simp
  unfold cubicR at hrC
  unfold cubicC
  push_cast at hrC ⊢
  linear_combination hrC

/-- Real and imaginary parts of a quadratic. -/
theorem quad_eq_zero_iff (p q : ℝ) (z : ℂ) :
    z ^ 2 + (p : ℂ) * z + (q : ℂ) = 0 ↔
      (z.re ^ 2 - z.im ^ 2 + p * z.re + q = 0 ∧ 2 * z.re * z.im + p * z.im = 0) := by
  rw [Complex.ext_iff]
  simp only [pow_succ, pow_zero, one_mul, Complex.add_re, Complex.add_im, Complex.mul_re, Complex.mul_im,
    Complex.ofReal_re, Complex.ofReal_im, Complex.zero_re, Complex.zero_im]
  constructor
  · rintro ⟨h1, h2⟩
    exact ⟨by linear_combination h1, by linear_combination h2⟩
  · rintro ⟨h1, h2⟩
    exact ⟨by linear_combination h1, by linear_combination h2⟩

/-- A real quadratic `z² + p z + q` has a complex root with real part at least `-p/2`; and if `q ≤ 0` it has
a real root that is not negative. -/
theorem quad_root (p q : ℝ) :
    ∃ z : ℂ, z ^ 2 + (p : ℂ) * z + (q : ℂ) = 0 ∧ -p / 2 ≤ z.re ∧ (q ≤ 0 → 0 ≤ z.re) := by
  by_cases hd : 0 ≤ p ^ 2 - 4 * q
  · -- real roots
    set s := Real.sqrt (p ^ 2 - 4 * q) with hs
    have hs0 : 0 ≤ s := Real.sqrt_nonneg _
    have hs2 : s ^ 2 = p ^ 2 - 4 * q := Real.sq_sqrt hd
    refine ⟨(((-p + s) / 2 : ℝ) : ℂ), ?_, ?_, ?_⟩
    · rw [quad_eq_zero_iff]
      simp only [Complex.ofReal_re, Complex.ofReal_im]
      exact ⟨by linear_combination (1 / 4 : ℝ) * hs2, by ring⟩
    · simp only [Complex.ofReal_re]; linarith
    · intro hq
      simp only [Complex.ofReal_re]
      have : p ^ 2 ≤ s ^ 2 := by rw [hs2]; linarith
      have : |p| ≤ |s| := sq_le_sq.mp this
      rw [abs_of_nonneg hs0] at this
      linarith [le_abs_self p]
  · -- a complex pair
    have hd' : 0 < 4 * q - p ^ 2 := by linarith [not_le.mp hd]
    set s := Real.sqrt (4 * q - p ^ 2) with hs
    have hs2 : s ^ 2 = 4 * q - p ^ 2 := Real.sq_sqrt hd'.le
    refine ⟨⟨-p / 2, s / 2⟩, ?_, ?_, ?_⟩
    · rw [quad_eq_zero_iff]
      exact ⟨by linear_combination (-1 / 4 : ℝ) * hs2, by ring⟩
    · exact le_rfl
    · intro hq
      nlinarith [sq_nonneg p]

/-! ## Routh-Hurwitz, the "only if" direction -/

/-- If every root lies in the open left half-plane then `c2 > 0`, `c0 > 0` and `c0 < c2 c1`. -/
theorem cubic_coeffs_of_roots_left {c2 c1 c0 : ℝ}
    (hst : ∀ z : ℂ, cubicC c2 c1 c0 z = 0 → z.re < 0) : 0 < c2 ∧ 0 < c0 ∧ c0 < c2 * c1 := by
  obtain ⟨r, hr⟩ := cubic_real_root c2 c1 c0
  have hr0 : r < 0 := by
    have := hst (r : ℂ) ((cubicC_ofReal c2 c1 c0 r).mpr hr)
    simpa using this
  set α : ℝ := c2 + r with hα
  set β : ℝ := c1 + (c2 + r) * r with hβ
  -- c0 = - r β
  have hc0 : c0 = -(r * β) := by
    unfold cubicR at hr
    rw [hβ]; linear_combination hr
  -- a root of the quadratic factor
  obtain ⟨z, hz, hzre, hzq⟩ := quad_root α β
  have hzroot : cubicC c2 c1 c0 z = 0 := by
    rw [cubic_factor hr z, hz, mul_zero]
  have hzneg : z.re < 0 := hst z hzroot
  have hαpos : 0 < α := by linarith
  have hβpos : 0 < β := by
    by_contra hb
    have := hzq (not_lt.mp hb)
    linarith
  refine ⟨by rw [hα] at hαpos; linarith, by rw [hc0]; nlinarith, ?_⟩
  -- c2 c1 - c0 = α (r² - α r + β)
  have e : c2 * c1 - c0 = α * (r ^ 2 - α * r + β) := by
    rw [hc0, hα, hβ]; ring
  have hpos : 0 < α * (r ^ 2 - α * r + β) := by
    apply mul_pos hαpos
    nlinarith [sq_nonneg r, mul_pos hαpos (neg_pos.mpr hr0)]
  linarith

/-- **The Routh-Hurwitz test for three equations.** -/
theorem routh_hurwitz_cubic (c2 c1 c0 : ℝ) :
    (∀ z : ℂ, cubicC c2 c1 c0 z = 0 → z.re < 0) ↔ (0 < c2 ∧ 0 < c0 ∧ c0 < c2 * c1) :=
  ⟨cubic_coeffs_of_roots_left, fun ⟨h2, h0, h⟩ z hz => cubic_roots_left h2 h0 h z hz⟩

/-- If the test fails, some root has a real part that is zero or positive. -/
theorem cubic_unstable_of_not {c2 c1 c0 : ℝ} (h : ¬(0 < c2 ∧ 0 < c0 ∧ c0 < c2 * c1)) :
    ∃ z : ℂ, cubicC c2 c1 c0 z = 0 ∧ 0 ≤ z.re := by
  by_contra hne
  apply h
  apply cubic_coeffs_of_roots_left
  intro z hz
  by_contra hre
  exact hne ⟨z, hz, not_lt.mp hre⟩

/-! ## The ways the test can fail -/

/-- On the boundary `c0 = c2 c1` with `c1 > 0` there is a pair of roots `± i √c1` on the imaginary axis:
this is where a swing is born. -/
theorem cubic_boundary_pair {c2 c1 c0 : ℝ} (h1 : 0 < c1) (h : c0 = c2 * c1) :
    cubicC c2 c1 c0 ⟨0, Real.sqrt c1⟩ = 0 ∧ cubicC c2 c1 c0 ⟨0, -Real.sqrt c1⟩ = 0 := by
  have hs : Real.sqrt c1 ^ 2 = c1 := Real.sq_sqrt h1.le
  constructor
  · rw [cubicC_eq_zero_iff]
    constructor
    · show (0 : ℝ) ^ 3 - 3 * 0 * Real.sqrt c1 ^ 2 + c2 * (0 ^ 2 - Real.sqrt c1 ^ 2) + c1 * 0 + c0 = 0
      rw [hs, h]; ring
    · show 3 * (0 : ℝ) ^ 2 * Real.sqrt c1 - Real.sqrt c1 ^ 3 + 2 * c2 * 0 * Real.sqrt c1
          + c1 * Real.sqrt c1 = 0
      linear_combination (-Real.sqrt c1) * hs
  · rw [cubicC_eq_zero_iff]
    constructor
    · show (0 : ℝ) ^ 3 - 3 * 0 * (-Real.sqrt c1) ^ 2 + c2 * (0 ^ 2 - (-Real.sqrt c1) ^ 2) + c1 * 0 + c0 = 0
      rw [h]; linear_combination (-c2) * hs
    · show 3 * (0 : ℝ) ^ 2 * (-Real.sqrt c1) - (-Real.sqrt c1) ^ 3 + 2 * c2 * 0 * (-Real.sqrt c1)
          + c1 * (-Real.sqrt c1) = 0
      linear_combination (Real.sqrt c1) * hs

/-- If `c0 > 0` and the test fails strictly (`c2 ≤ 0`, or `c2 c1 < c0`), there is one negative real root,
every other root has positive real part, and there is such an other root: one direction dies away and the
other two grow, swinging or not. -/
theorem cubic_one_stable_two_unstable {c2 c1 c0 : ℝ} (h0 : 0 < c0) (h : c2 ≤ 0 ∨ c2 * c1 < c0) :
    ∃ r : ℝ, r < 0 ∧ cubicR c2 c1 c0 r = 0 ∧
      (∀ z : ℂ, cubicC c2 c1 c0 z = 0 → z = (r : ℂ) ∨ 0 < z.re) ∧
      ∃ z : ℂ, cubicC c2 c1 c0 z = 0 ∧ 0 < z.re := by
  -- a negative real root: the cubic is positive at 0 and negative far to the left
  obtain ⟨r, hr⟩ : ∃ r : ℝ, r < 0 ∧ cubicR c2 c1 c0 r = 0 := by
    -- reflect: -p(-x) = x³ - c2 x² + c1 x - c0 has negative constant term
    obtain ⟨s, hs0, hs⟩ := cubic_pos_root_of_neg (c2 := -c2) (c1 := c1) (c0 := -c0) (by linarith)
    refine ⟨-s, by linarith, ?_⟩
    unfold cubicR at hs ⊢
    linear_combination (-1 : ℝ) * hs
  obtain ⟨hr0, hrr⟩ := hr
  set α : ℝ := c2 + r with hα
  set β : ℝ := c1 + (c2 + r) * r with hβ
  have hc0 : c0 = -(r * β) := by
    unfold cubicR at hrr
    rw [hβ]; linear_combination hrr
  have hβpos : 0 < β := by
    by_contra hb
    have : r * β ≥ 0 := mul_nonneg_of_nonpos_of_nonpos hr0.le (not_lt.mp hb)
    linarith
  have e : c2 * c1 - c0 = α * (r ^ 2 - α * r + β) := by
    rw [hc0, hα, hβ]; ring
  have hαneg : α < 0 := by
    rcases h with hc2 | hlt
    · rw [hα]; linarith
    · by_contra ha
      have ha' : 0 ≤ α := not_lt.mp ha
      have : 0 ≤ α * (r ^ 2 - α * r + β) := by
        apply mul_nonneg ha'
        nlinarith [sq_nonneg r, mul_nonneg ha' (neg_nonneg.mpr hr0.le)]
      linarith
  -- every root of the quadratic factor has positive real part
  have hquad : ∀ z : ℂ, z ^ 2 + (α : ℂ) * z + (β : ℂ) = 0 → 0 < z.re := by
    intro z h1
    obtain ⟨hre, him⟩ := (quad_eq_zero_iff α β z).mp h1
    by_cases hy : z.im = 0
    · rw [hy] at hre
      by_contra hx
      have hx' : z.re ≤ 0 := not_lt.mp hx
      nlinarith [sq_nonneg z.re, mul_nonneg_of_nonpos_of_nonpos hαneg.le hx']
    · have hfac : z.im * (2 * z.re + α) = 0 := by linear_combination him
      rcases mul_eq_zero.mp hfac with h' | h'
      · exact absurd h' hy
      · linarith
  refine ⟨r, hr0, hrr, ?_, ?_⟩
  · intro z hz
    rw [cubic_factor hrr z] at hz
    rcases mul_eq_zero.mp hz with h1 | h1
    · left; exact sub_eq_zero.mp h1
    · right; exact hquad z h1
  · obtain ⟨z, hz, _, _⟩ := quad_root α β
    exact ⟨z, by rw [cubic_factor hrr z, hz, mul_zero], hquad z hz⟩

/-! ## The two characteristic polynomials of the paper, as determinants -/

/-- The composition channel at a resting point. Variables `(R, H, L)`; `qH`, `qL` are the partial derivatives of
quality `Q = H / (H + L)`, `F'` the slope of `F`, `m` the pressure. The determinant of `λ I - J`: -/
theorem composition_charpoly (l a bH bL qH qL F' m : ℝ) :
    Matrix.det !![l + a, -(a * qH), -(a * qL); -(bH * F'), l + bH, 0; -(bL * m), 0, l + bL]
      = (l + a) * (l + bH) * (l + bL) - a * bH * (qH * F') * (l + bL) - a * bL * (qL * m) * (l + bH) := by
  rw [Matrix.det_fin_three]
  simp
  ring

/-- At a resting point `H = F`, `L = m R`, `m R² = F (1 - R)`, the partial derivatives of quality are
`qH = (1 - R) R / F` and `qL = -R² / F`. -/
theorem composition_partials {F R m H L : ℝ} (hF : 0 < F) (hR : 0 < R) (hH : H = F) (hL : L = m * R)
    (hrest : m * R ^ 2 = F * (1 - R)) :
    L / (H + L) ^ 2 = (1 - R) * R / F ∧ -H / (H + L) ^ 2 = -R ^ 2 / F := by
  have hm : m * R = F * (1 - R) / R := by
    field_simp
    linear_combination hrest
  have hsum : H + L = F / R := by
    rw [hH, hL, hm]; field_simp; ring
  rw [hsum, hL, hm, hH]
  constructor <;> field_simp

/-- **Proposition 8, first part.** With `H = F` and `L = m R` at rest, trust equals quality, `R = H / (H + L)`,
exactly when `m R² = F (1 - R)`. -/
theorem composition_rest_iff {F m R H L : ℝ} (hH : H = F) (hL : L = m * R) (hpos : 0 < H + L) :
    R = H / (H + L) ↔ m * R ^ 2 = F * (1 - R) := by
  rw [eq_div_iff hpos.ne', hH, hL]
  constructor <;> intro h <;> linear_combination h

/-- **Proposition 8, second part.** Write `h R = F(R) (1 - R) / R²`, so that a working state at trust `R` needs
pressure `m = h R`. If `h` is continuous, vanishes at `R = 1`, and has its largest value `m*` on `(0, 1)` at
some `R0`, then for `m > 0` a working state exists if and only if `m ≤ m*`. -/
theorem working_state_exists_iff {h : ℝ → ℝ} {R0 mstar m : ℝ} (hR0 : R0 ∈ Set.Ioo (0 : ℝ) 1)
    (hc : ContinuousOn h (Set.Icc R0 1)) (h1 : h 1 = 0)
    (hmax : ∀ R ∈ Set.Ioo (0 : ℝ) 1, h R ≤ mstar) (hatt : h R0 = mstar) (hm : 0 < m) :
    (∃ R ∈ Set.Ioo (0 : ℝ) 1, h R = m) ↔ m ≤ mstar := by
  constructor
  · rintro ⟨R, hR, hRm⟩
    rw [← hRm]; exact hmax R hR
  · intro hle
    have hmem : m ∈ Set.Icc (h 1) (h R0) := ⟨by rw [h1]; exact hm.le, by rw [hatt]; exact hle⟩
    obtain ⟨R, hR, hRm⟩ := intermediate_value_Icc' hR0.2.le hc hmem
    refine ⟨R, ⟨lt_of_lt_of_le hR0.1 hR.1, lt_of_le_of_ne hR.2 ?_⟩, hRm⟩
    intro heq
    rw [heq, h1] at hRm
    linarith

/-- With `P = (1 - R) R F' / F`, the determinant is the cubic of Proposition 9. -/
theorem composition_cubic (l a bH bL P R qH qL F' m : ℝ) (hP : qH * F' = P) (hL : qL * m = -(1 - R)) :
    Matrix.det !![l + a, -(a * qH), -(a * qL); -(bH * F'), l + bH, 0; -(bL * m), 0, l + bL]
      = cubicR (a + bH + bL) (a * bH * (1 - P) + a * bL * (2 - R) + bH * bL) (a * bH * bL * (2 - R - P)) l := by
  rw [composition_charpoly, hP, hL]
  unfold cubicR
  ring

/-- **Proposition 9 (i), as a statement about roots.** If `P ≤ 1` (and `R < 1`), every root of the
characteristic polynomial has negative real part, at all speeds. -/
theorem composition_stable {a bH bL P R : ℝ} (ha : 0 < a) (hbH : 0 < bH) (hbL : 0 < bL) (hP : P ≤ 1)
    (hR : R < 1) (z : ℂ)
    (hz : cubicC (a + bH + bL) (a * bH * (1 - P) + a * bL * (2 - R) + bH * bL)
      (a * bH * bL * (2 - R - P)) z = 0) : z.re < 0 := by
  refine cubic_roots_left (by positivity) ?_ ?_ z hz
  · have : 0 < 2 - R - P := by linarith
    positivity
  · have hu : 0 ≤ 1 - P := by linarith
    have hv : 0 < 2 - R := by linarith
    have key : (a + bH + bL) * (a * bH * (1 - P) + a * bL * (2 - R) + bH * bL) - a * bH * bL * (2 - R - P)
        = a ^ 2 * bH * (1 - P) + a ^ 2 * bL * (2 - R) + 2 * (a * bH * bL) + a * bH ^ 2 * (1 - P)
          + bH ^ 2 * bL + a * bL ^ 2 * (2 - R) + bH * bL ^ 2 := by ring
    have pos : 0 < a ^ 2 * bH * (1 - P) + a ^ 2 * bL * (2 - R) + 2 * (a * bH * bL) + a * bH ^ 2 * (1 - P)
          + bH ^ 2 * bL + a * bL ^ 2 * (2 - R) + bH * bL ^ 2 := by positivity
    linarith

/-- **Proposition 9 (iii).** Beyond the tipping point (`P > 2 - R`) there is a positive real root. -/
theorem composition_tipped {a bH bL P R : ℝ} (ha : 0 < a) (hbH : 0 < bH) (hbL : 0 < bL) (hP : 2 - R < P) :
    ∃ r : ℝ, 0 < r ∧ cubicR (a + bH + bL) (a * bH * (1 - P) + a * bL * (2 - R) + bH * bL)
      (a * bH * bL * (2 - R - P)) r = 0 := by
  apply cubic_pos_root_of_neg
  have : 2 - R - P < 0 := by linarith
  have h : 0 < a * bH * bL := by positivity
  nlinarith

/-- **Proposition 9 (ii), the unstable half.** If the unwanted users are slow enough,
`bL (a (2 - R) + bH) ≤ a bH (P - 1)` (possible only when `P > 1`), then a root has zero or positive real
part: the working channel is not stable, even below the tipping point `P = 2 - R`. -/
theorem composition_slow_unwanted {a bH bL P R : ℝ}
    (hslow : bL * (a * (2 - R) + bH) ≤ a * bH * (P - 1)) :
    ∃ z : ℂ, cubicC (a + bH + bL) (a * bH * (1 - P) + a * bL * (2 - R) + bH * bL)
      (a * bH * bL * (2 - R - P)) z = 0 ∧ 0 ≤ z.re := by
  apply cubic_unstable_of_not
  rintro ⟨h2, h0, h⟩
  have hc1 : a * bH * (1 - P) + a * bL * (2 - R) + bH * bL ≤ 0 := by nlinarith
  have : (a + bH + bL) * (a * bH * (1 - P) + a * bL * (2 - R) + bH * bL) ≤ 0 :=
    mul_nonpos_of_nonneg_of_nonpos h2.le hc1
  linarith

/-- **Proposition 9 (ii), the stable half.** If `1 < P < 2 - R` and the unwanted users are fast enough,
`(a + bH) a bH (P - 1) ≤ bL (a² (2 - R) + 2 a bH + bH²)`, every root has negative real part. -/
theorem composition_fast_unwanted {a bH bL P R : ℝ} (ha : 0 < a) (hbH : 0 < bH) (hbL : 0 < bL)
    (hPR : P < 2 - R) (hR : R < 1)
    (hfast : (a + bH) * a * bH * (P - 1) ≤ bL * (a ^ 2 * (2 - R) + 2 * a * bH + bH ^ 2)) (z : ℂ)
    (hz : cubicC (a + bH + bL) (a * bH * (1 - P) + a * bL * (2 - R) + bH * bL)
      (a * bH * bL * (2 - R - P)) z = 0) : z.re < 0 := by
  refine cubic_roots_left (by positivity) ?_ ?_ z hz
  · have : 0 < 2 - R - P := by linarith
    positivity
  · have hK : 0 < a * (2 - R) + bH := by
      have : 0 < 2 - R := by linarith
      positivity
    have key : (a + bH + bL) * (a * bH * (1 - P) + a * bL * (2 - R) + bH * bL)
        - a * bH * bL * (2 - R - P)
        = (a * (2 - R) + bH) * bL ^ 2
          + (bL * (a ^ 2 * (2 - R) + 2 * a * bH + bH ^ 2) - (a + bH) * a * bH * (P - 1)) := by ring
    have h1 : 0 < (a * (2 - R) + bH) * bL ^ 2 := by positivity
    linarith

/-- The even mix of the chase model. Variables `(x, z, y)`; `A = bI (βκ - 1)`, `g = bI β γ`, `h = bF βF`.
The determinant of `λ I - J`: -/
theorem mix_charpoly_det (l A a bF g h : ℝ) :
    Matrix.det !![l - A, 0, g; -a, l + a, 0; 0, -h, l + bF]
      = cubicR (a + bF - A) (a * bF - A * (a + bF)) (a * g * h - A * a * bF) l := by
  rw [Matrix.det_fin_three]
  simp
  unfold cubicR
  ring

/-- The constant term in the paper's variables: `a bF bI β βF (γ - γ0)` with `γ0 = (βκ - 1) / (β βF)`. -/
theorem mix_constant_term {a bF bI β βF κ γ : ℝ} (hβ : 0 < β) (hβF : 0 < βF) :
    a * (bI * β * γ) * (bF * βF) - bI * (β * κ - 1) * a * bF
      = a * bF * bI * β * βF * (γ - (β * κ - 1) / (β * βF)) := by
  field_simp

/-- **Proposition 13, as a statement about roots.** Every root at the even mix has negative real part if and
only if `A (a + bF) < a bF` and `0 < c0 < (a + bF - A)(a bF - A (a + bF))`. -/
theorem mix_stable_roots {A a bF c0 : ℝ} (ha : 0 < a) (hb : 0 < bF) :
    (∀ z : ℂ, cubicC (a + bF - A) (a * bF - A * (a + bF)) c0 z = 0 → z.re < 0) ↔
      (A * (a + bF) < a * bF ∧ 0 < c0 ∧ c0 < (a + bF - A) * (a * bF - A * (a + bF))) := by
  rw [routh_hurwitz_cubic]
  constructor
  · rintro ⟨h2, h0, h⟩
    refine ⟨?_, h0, h⟩
    by_contra hc
    have : a * bF - A * (a + bF) ≤ 0 := by linarith [not_lt.mp hc]
    have : (a + bF - A) * (a * bF - A * (a + bF)) ≤ 0 := mul_nonpos_of_nonneg_of_nonpos h2.le this
    linarith
  · rintro ⟨h1, h0, h⟩
    refine ⟨?_, h0, h⟩
    -- A < a bF / (a + bF) < a + bF
    have hab : 0 < a + bF := by positivity
    by_contra hc
    have hA' : a + bF ≤ A := by linarith [not_lt.mp hc]
    have : (a + bF) * (a + bF) ≤ A * (a + bF) := mul_le_mul_of_nonneg_right hA' hab.le
    nlinarith [mul_pos ha hb]

/-- **Proposition 13, second half.** If the even mix is past `γ0` (`c0 > 0`) and either `A ≥ a bF / (a + bF)`
or the constant term exceeds `(a + bF - A)(a bF - A (a + bF))` (that is, `γ > γ_mix`), there is one negative
real root, every other root has positive real part, and such a root exists. -/
theorem mix_unstable_roots {A a bF c0 : ℝ} (h0 : 0 < c0)
    (h : a * bF ≤ A * (a + bF) ∨ (a + bF - A) * (a * bF - A * (a + bF)) < c0) :
    ∃ r : ℝ, r < 0 ∧ cubicR (a + bF - A) (a * bF - A * (a + bF)) c0 r = 0 ∧
      (∀ z : ℂ, cubicC (a + bF - A) (a * bF - A * (a + bF)) c0 z = 0 → z = (r : ℂ) ∨ 0 < z.re) ∧
      ∃ z : ℂ, cubicC (a + bF - A) (a * bF - A * (a + bF)) c0 z = 0 ∧ 0 < z.re := by
  apply cubic_one_stable_two_unstable h0
  rcases h with h1 | h2
  · rcases le_or_gt (a + bF - A) 0 with hc2 | hc2
    · exact Or.inl hc2
    · right
      have : (a + bF - A) * (a * bF - A * (a + bF)) ≤ 0 :=
        mul_nonpos_of_nonneg_of_nonpos hc2.le (by linarith)
      linarith
  · exact Or.inr h2

/-! ## Three equal stages (Proposition 7 with n = 3) -/

/-- With three equal first-order lags in the loop the characteristic polynomial is `(λ + b)³ + G b³`. -/
theorem three_stages_poly (b G : ℝ) (z : ℂ) :
    (z + (b : ℂ)) ^ 3 + (G : ℂ) * (b : ℂ) ^ 3 = cubicC (3 * b) (3 * b ^ 2) (b ^ 3 * (1 + G)) z := by
  unfold cubicC
  push_cast
  ring

/-- **The secant bound for three stages.** All its roots have negative real part if and only if `G < 8`. -/
theorem three_stages_stable_iff {b G : ℝ} (hb : 0 < b) (hG : 0 < G) :
    (∀ z : ℂ, (z + (b : ℂ)) ^ 3 + (G : ℂ) * (b : ℂ) ^ 3 = 0 → z.re < 0) ↔ G < 8 := by
  have hb3 : 0 < b ^ 3 := by positivity
  have key : (∀ z : ℂ, (z + (b : ℂ)) ^ 3 + (G : ℂ) * (b : ℂ) ^ 3 = 0 → z.re < 0) ↔
      (∀ z : ℂ, cubicC (3 * b) (3 * b ^ 2) (b ^ 3 * (1 + G)) z = 0 → z.re < 0) := by
    constructor
    · intro h z hz; exact h z (by rw [three_stages_poly]; exact hz)
    · intro h z hz; exact h z (by rw [← three_stages_poly]; exact hz)
  rw [key, routh_hurwitz_cubic]
  constructor
  · rintro ⟨_, _, h⟩
    have e : 3 * b * (3 * b ^ 2) = b ^ 3 * 9 := by ring
    rw [e] at h
    have := lt_of_mul_lt_mul_left h hb3.le
    linarith
  · intro h
    refine ⟨by positivity, by positivity, ?_⟩
    have e : 3 * b * (3 * b ^ 2) = b ^ 3 * 9 := by ring
    rw [e]
    exact mul_lt_mul_of_pos_left (by linarith) hb3

/-! ## Four equal stages (Proposition 7 with n = 4) -/

/-- **The secant bound for four stages.** With four equal first-order lags the characteristic polynomial is
`(λ + b)⁴ + G b⁴`, and all its roots have negative real part if and only if `G < 4`. -/
theorem four_stages_stable_iff {b G : ℝ} (hb : 0 < b) (hG : 0 < G) :
    (∀ z : ℂ, (z + (b : ℂ)) ^ 4 + (G : ℂ) * (b : ℂ) ^ 4 = 0 → z.re < 0) ↔ G < 4 := by
  -- real and imaginary parts of w⁴ + G b⁴ with w = u + i v
  have parts : ∀ w : ℂ, w ^ 4 + (G : ℂ) * (b : ℂ) ^ 4 = 0 ↔
      (w.re ^ 4 - 6 * w.re ^ 2 * w.im ^ 2 + w.im ^ 4 + G * b ^ 4 = 0 ∧
        4 * w.re * w.im * (w.re ^ 2 - w.im ^ 2) = 0) := by
    intro w
    rw [Complex.ext_iff]
    simp only [pow_succ, pow_zero, one_mul, Complex.add_re, Complex.add_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.zero_re, Complex.zero_im]
    constructor
    · rintro ⟨h1, h2⟩
      exact ⟨by linear_combination h1, by linear_combination h2⟩
    · rintro ⟨h1, h2⟩
      exact ⟨by linear_combination h1, by linear_combination h2⟩
  have hGb : 0 < G * b ^ 4 := by positivity
  constructor
  · -- if every root is on the left then G < 4: otherwise exhibit a root with real part ≥ 0
    intro hst
    by_contra hG4
    have hG4' : 4 ≤ G := not_lt.mp hG4
    set r : ℝ := Real.sqrt (Real.sqrt (G / 4)) with hr
    have hr0 : 0 ≤ r := Real.sqrt_nonneg _
    have hr2 : r ^ 2 = Real.sqrt (G / 4) := Real.sq_sqrt (Real.sqrt_nonneg _)
    have hr4 : r ^ 4 = G / 4 := by
      have : r ^ 4 = (r ^ 2) ^ 2 := by ring
      rw [this, hr2, Real.sq_sqrt (by positivity)]
    have hr1 : 1 ≤ r := by
      by_contra hc
      have hlt : r < 1 := not_le.mp hc
      have : r ^ 4 < 1 := by nlinarith [pow_nonneg hr0 2, pow_nonneg hr0 3, mul_nonneg hr0 hr0]
      rw [hr4] at this
      linarith
    -- w = b r (1 + i), z = w - b
    have hroot : (((⟨b * r - b, b * r⟩ : ℂ)) + (b : ℂ)) ^ 4 + (G : ℂ) * (b : ℂ) ^ 4 = 0 := by
      rw [parts]
      have e1 : ((⟨b * r - b, b * r⟩ : ℂ) + (b : ℂ)).re = b * r := by simp
      have e2 : ((⟨b * r - b, b * r⟩ : ℂ) + (b : ℂ)).im = b * r := by simp
      rw [e1, e2]
      refine ⟨?_, by ring⟩
      have : (b * r) ^ 4 - 6 * (b * r) ^ 2 * (b * r) ^ 2 + (b * r) ^ 4 + G * b ^ 4
          = b ^ 4 * (G - 4 * r ^ 4) := by ring
      rw [this, hr4]; ring
    have := hst _ hroot
    simp only at this
    nlinarith
  · -- if G < 4 every root is on the left
    intro hG4 z hz
    obtain ⟨hre, him⟩ := (parts (z + (b : ℂ))).mp hz
    have e1 : (z + (b : ℂ)).re = z.re + b := by simp
    have e2 : (z + (b : ℂ)).im = z.im := by simp
    rw [e1, e2] at hre him
    set u := z.re + b with hu
    set v := z.im with hv
    -- u ≠ 0, v ≠ 0, so u² = v²
    have hu0 : u ≠ 0 := by
      intro h
      rw [h] at hre
      have : 0 ≤ v ^ 4 := by positivity
      nlinarith
    have hv0 : v ≠ 0 := by
      intro h
      rw [h] at hre
      have : 0 ≤ u ^ 4 := by positivity
      nlinarith
    have huv : u ^ 2 = v ^ 2 := by
      have h4 : (4 * u * v) * (u ^ 2 - v ^ 2) = 0 := him
      rcases mul_eq_zero.mp h4 with h | h
      · exact absurd h (by positivity)
      · linarith
    -- so 4 u⁴ = G b⁴ < 4 b⁴
    have h4u : 4 * u ^ 4 = G * b ^ 4 := by
      have e : v ^ 4 = (v ^ 2) ^ 2 := by ring
      rw [e, ← huv] at hre
      nlinarith
    have hlt : u ^ 4 < b ^ 4 := by
      have : G * b ^ 4 < 4 * b ^ 4 := mul_lt_mul_of_pos_right hG4 (by positivity)
      linarith
    have hub : u < b := by
      by_contra hc
      have hbu : b ≤ u := not_lt.mp hc
      have : b ^ 4 ≤ u ^ 4 := pow_le_pow_left₀ hb.le hbu 4
      linarith
    rw [hu] at hub
    linarith

/-! ## Two equations: the plateau of the headcount model (Propositions 1 and 2) -/

/-- **The stability test for two equations.** Every root of `z² + p z + q` has negative real part if and only
if `p > 0` and `q > 0`. -/
theorem quad_roots_left_iff (p q : ℝ) :
    (∀ z : ℂ, z ^ 2 + (p : ℂ) * z + (q : ℂ) = 0 → z.re < 0) ↔ (0 < p ∧ 0 < q) := by
  constructor
  · intro hst
    obtain ⟨z, hz, hzre, hzq⟩ := quad_root p q
    have hneg := hst z hz
    refine ⟨by linarith, ?_⟩
    by_contra hq
    have := hzq (not_lt.mp hq)
    linarith
  · rintro ⟨hp, hq⟩ z hz
    obtain ⟨hre, him⟩ := (quad_eq_zero_iff p q z).mp hz
    by_cases hy : z.im = 0
    · rw [hy] at hre
      by_contra hx
      have hx' : 0 ≤ z.re := not_lt.mp hx
      nlinarith [sq_nonneg z.re, mul_nonneg hp.le hx']
    · have hfac : z.im * (2 * z.re + p) = 0 := by linear_combination him
      rcases mul_eq_zero.mp hfac with h' | h'
      · exact absurd h' hy
      · linarith

/-- The quadratic has a root that is not real if and only if `p² < 4 q`. -/
theorem quad_nonreal_iff (p q : ℝ) :
    (∃ z : ℂ, z ^ 2 + (p : ℂ) * z + (q : ℂ) = 0 ∧ z.im ≠ 0) ↔ p ^ 2 < 4 * q := by
  constructor
  · rintro ⟨z, hz, hy⟩
    obtain ⟨hre, him⟩ := (quad_eq_zero_iff p q z).mp hz
    have hfac : z.im * (2 * z.re + p) = 0 := by linear_combination him
    have hx : 2 * z.re + p = 0 := by
      rcases mul_eq_zero.mp hfac with h' | h'
      · exact absurd h' hy
      · exact h'
    have hx' : z.re = -p / 2 := by linarith
    rw [hx'] at hre
    have hpos : 0 < z.im ^ 2 := by positivity
    nlinarith
  · intro h
    have hd : 0 < 4 * q - p ^ 2 := by linarith
    set s := Real.sqrt (4 * q - p ^ 2) with hs
    have hs0 : 0 < s := Real.sqrt_pos.mpr hd
    have hs2 : s ^ 2 = 4 * q - p ^ 2 := Real.sq_sqrt hd.le
    refine ⟨⟨-p / 2, s / 2⟩, ?_, ?_⟩
    · rw [quad_eq_zero_iff]
      exact ⟨by linear_combination (-1 / 4 : ℝ) * hs2, by ring⟩
    · show s / 2 ≠ 0
      positivity

/-- The characteristic polynomial of the headcount model at the plateau, as a 2 by 2 determinant. Deviations
obey `r' = -a r - a c n`, `n' = b d r - b n`. -/
theorem plateau_charpoly (l a b c d : ℝ) :
    Matrix.det !![l + a, a * c; -(b * d), l + b] = l ^ 2 + (a + b) * l + a * b * (1 + c * d) := by
  rw [Matrix.det_fin_two]
  simp
  ring

/-- **Proposition 1, the local part, as a statement about roots:** at the plateau every root has negative
real part, for all positive speeds and gains. -/
theorem plateau_roots_left {a b G : ℝ} (ha : 0 < a) (hb : 0 < b) (hG : 0 < G) (z : ℂ)
    (hz : z ^ 2 + ((a + b : ℝ) : ℂ) * z + ((a * b * (1 + G) : ℝ) : ℂ) = 0) : z.re < 0 :=
  (quad_roots_left_iff (a + b) (a * b * (1 + G))).mpr ⟨by positivity, by positivity⟩ z hz

/-- **Proposition 2 (ringing), as a statement about roots:** the roots are not real exactly when
`(a - b)² < 4 a b G`. -/
theorem plateau_rings_iff (a b G : ℝ) :
    (∃ z : ℂ, z ^ 2 + ((a + b : ℝ) : ℂ) * z + ((a * b * (1 + G) : ℝ) : ℂ) = 0 ∧ z.im ≠ 0) ↔
      (a - b) ^ 2 < 4 * a * b * G := by
  rw [quad_nonreal_iff]
  constructor <;> intro h <;> nlinarith

end Crowding
