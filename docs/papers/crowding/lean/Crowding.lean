/-
Crowding Out the Good: the algebra behind the paper's results, checked in Lean 4 with Mathlib.

What is here: for each numbered result of the paper, the algebraic or order-theoretic step on which it turns,
stated over the real numbers and proved. What is not here: the passage from the differential equations to
these steps (existence of solutions, limits of solutions, the Routh-Hurwitz criterion itself, and the theorems
on three-dimensional competitive systems used for Theorem 14). Those parts are argued in the paper and are
not formalized. See README.md in this folder.

Checked with Lean 4.36.0 and Mathlib v4.36.0:   lake env lean Crowding.lean
-/
import Mathlib.Analysis.Real.Sqrt
import Mathlib.Topology.Order.IntermediateValue
import Mathlib.Topology.Instances.Real.Lemmas
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Ring
import Mathlib.Tactic.LinearCombination
import Mathlib.Tactic.NormNum.Basic

namespace Crowding

/-! ## 1. The plateau (Proposition 1)

At rest, quality is `Q = q0 - c N` and the crowd is `N = d (Q - u0)`. -/

/-- The resting quality is `u0 + (q0 - u0) / (1 + G)` with `G = c d`. -/
theorem plateau_quality {q0 u0 c d N Q : ℝ} (hc : 0 < c) (hd : 0 < d)
    (hQ : Q = q0 - c * N) (hN : N = d * (Q - u0)) :
    Q = u0 + (q0 - u0) / (1 + c * d) := by
  have h : (1 + c * d) ≠ 0 := by positivity
  rw [hN] at hQ
  have key : (Q - u0) * (1 + c * d) = q0 - u0 := by linear_combination hQ
  have : Q - u0 = (q0 - u0) / (1 + c * d) := by rw [eq_div_iff h]; exact key
  linarith

/-- The resting crowd is `d (q0 - u0) / (1 + G)`. -/
theorem plateau_crowd {q0 u0 c d N Q : ℝ} (hc : 0 < c) (hd : 0 < d)
    (hQ : Q = q0 - c * N) (hN : N = d * (Q - u0)) :
    N = d * (q0 - u0) / (1 + c * d) := by
  have hq := plateau_quality hc hd hQ hN
  rw [hN, hq]; ring

/-- The linearization at the plateau has negative trace and positive determinant. -/
theorem plateau_locally_stable {a b G : ℝ} (ha : 0 < a) (hb : 0 < b) (hG : 0 < G) :
    -(a + b) < 0 ∧ 0 < a * b * (1 + G) := by
  constructor
  · linarith
  · positivity

/-! ## 2. Ringing and the overshoot rule (Propositions 2 and 3) -/

/-- Complex eigenvalues: trace squared below four times the determinant, in two forms. -/
theorem rings_iff {a b G : ℝ} : (a + b) ^ 2 < 4 * (a * b * (1 + G)) ↔ (a - b) ^ 2 < 4 * a * b * G := by
  constructor <;> intro h <;> nlinarith [h]

/-- "It rings or b(1 + 2G) > a" is the same as "it rings or b > a". -/
theorem overshoot_rule {a b G : ℝ} (ha : 0 < a) (hb : 0 < b) (hG : 0 < G) :
    ((a - b) ^ 2 < 4 * a * b * G ∨ a < b * (1 + 2 * G)) ↔ ((a - b) ^ 2 < 4 * a * b * G ∨ a < b) := by
  constructor
  · rintro (h | h)
    · exact Or.inl h
    · by_cases hr : (a - b) ^ 2 < 4 * a * b * G
      · exact Or.inl hr
      · right
        have hr' := not_lt.mp hr
        by_contra hba
        have hba' := not_lt.mp hba
        have h2 : 2 * a * a < 2 * a * (b * (1 + 2 * G)) :=
          mul_lt_mul_of_pos_left h (by positivity)
        nlinarith [mul_le_mul hba' hba' hb.le ha.le]
  · rintro (h | h)
    · exact Or.inl h
    · right
      nlinarith [mul_pos hb hG]

/-- The crowd can never exceed `1 + G` times its long-run level: `(1 + G) N* = d (q0 - u0)`. -/
theorem ceiling {q0 u0 c d : ℝ} (hc : 0 < c) (hd : 0 < d) :
    (1 + c * d) * (d * (q0 - u0) / (1 + c * d)) = d * (q0 - u0) := by
  have h : (1 + c * d) ≠ 0 := by positivity
  field_simp

/-! ## 3. The peak (Proposition 4)

With `σ = (a + b)/2` and `ω² = a b (1 + G) - σ²`, the oscillation has squared amplitude
`N*² (ω² + (b(1 + G) - σ)²) / ω²`, and its value where the derivative vanishes is the amplitude times
`ω / sqrt(a b (1 + G))`. The product of the two squared factors is `G b / a`. -/

theorem peak_amplitude_sq {a b G : ℝ} (ha : 0 < a) (hb : 0 < b) (hG : 0 < G) :
    ((a * b * (1 + G) - ((a + b) / 2) ^ 2) + (b * (1 + G) - (a + b) / 2) ^ 2) / (a * b * (1 + G))
      = G * b / a := by
  have h1 : a * b * (1 + G) ≠ 0 := by positivity
  have h2 : a ≠ 0 := ha.ne'
  rw [div_eq_div_iff h1 h2]
  ring

/-- Equal speeds: `ω² = a² G`, so `ω = a sqrt G` and the peak is `1 + sqrt G · exp(-π / (2 sqrt G))`. -/
theorem equal_speeds_omega_sq (a G : ℝ) : a * a * (1 + G) - ((a + a) / 2) ^ 2 = a ^ 2 * G := by ring

/-- Quality at the peak, relative to the alternative, when the crowd is `1 + ε` times its long-run level. -/
theorem quality_at_peak {q0 u0 c d ε : ℝ} (hc : 0 < c) (hd : 0 < d) :
    q0 - c * (d * (q0 - u0) / (1 + c * d) * (1 + ε)) - u0
      = (q0 - u0) * (1 - c * d * ε) / (1 + c * d) := by
  have h : (1 + c * d) ≠ 0 := by positivity
  field_simp
  ring

/-- Quality dips below the alternative exactly when the overshoot `ε` exceeds `1 / G`. -/
theorem dip_iff {q0 u0 c d ε : ℝ} (hc : 0 < c) (hd : 0 < d) (hq : u0 < q0) :
    q0 - c * (d * (q0 - u0) / (1 + c * d) * (1 + ε)) - u0 < 0 ↔ 1 / (c * d) < ε := by
  have hG : 0 < c * d := mul_pos hc hd
  have hpos : 0 < 1 + c * d := by positivity
  have hq' : 0 < q0 - u0 := sub_pos.mpr hq
  have hone : c * d * (1 / (c * d)) = 1 := by field_simp
  rw [quality_at_peak hc hd]
  constructor
  · intro h
    by_contra hε
    have hε' := not_lt.mp hε
    have h1 : c * d * ε ≤ c * d * (1 / (c * d)) := mul_le_mul_of_nonneg_left hε' hG.le
    have h2 : 0 ≤ (q0 - u0) * (1 - c * d * ε) / (1 + c * d) :=
      div_nonneg (mul_nonneg hq'.le (by linarith)) hpos.le
    linarith
  · intro h
    have h1 : c * d * (1 / (c * d)) < c * d * ε := mul_lt_mul_of_pos_left h hG
    exact div_neg_of_neg_of_pos (mul_neg_of_pos_of_neg hq' (by linarith)) hpos

/-! ## 4. The gain rule (Theorem 6)

`φ n = d · max (A - c n) 0` is the crowd that reputation `q0 - c n` would draw, with `A = q0 - u0`.
The upper and lower limits of the crowd, `Nhi` and `Nlo`, satisfy `Nhi ≤ φ Nlo` and `φ Nhi ≤ Nlo`
(this step uses the differential equation and is argued in the paper). -/

/-- The response is Lipschitz with constant `G = c d`. -/
theorem response_lipschitz {c d : ℝ} (A : ℝ) (hc : 0 ≤ c) (hd : 0 ≤ d) (x y : ℝ) :
    |d * max (A - c * x) 0 - d * max (A - c * y) 0| ≤ c * d * |x - y| := by
  have h := abs_max_sub_max_le_abs (A - c * x) (A - c * y) 0
  have h2 : |(A - c * x) - (A - c * y)| = c * |x - y| := by
    have e : (A - c * x) - (A - c * y) = c * (y - x) := by ring
    rw [e, abs_mul, abs_of_nonneg hc, abs_sub_comm]
  rw [← mul_sub, abs_mul, abs_of_nonneg hd]
  calc d * |max (A - c * x) 0 - max (A - c * y) 0| ≤ d * (c * |x - y|) := by
        apply mul_le_mul_of_nonneg_left _ hd
        rw [← h2]; exact h
    _ = c * d * |x - y| := by ring

/-- The heart of the gain rule: a response with gain below one leaves no room between the limits. -/
theorem gain_rule_core {G Nlo Nhi : ℝ} {φ : ℝ → ℝ} (hG : G < 1)
    (hlip : ∀ x y, |φ x - φ y| ≤ G * |x - y|) (hle : Nlo ≤ Nhi)
    (h1 : Nhi ≤ φ Nlo) (h2 : φ Nhi ≤ Nlo) : Nlo = Nhi := by
  have h := hlip Nlo Nhi
  have habs : |Nlo - Nhi| = Nhi - Nlo := by
    rw [abs_sub_comm]; exact abs_of_nonneg (by linarith)
  have h3 := le_abs_self (φ Nlo - φ Nhi)
  rw [habs] at h
  nlinarith

/-- A response with gain below one has at most one fixed point. -/
theorem fixed_point_unique {G x y : ℝ} {φ : ℝ → ℝ} (hG : G < 1)
    (hlip : ∀ x y, |φ x - φ y| ≤ G * |x - y|) (hx : φ x = x) (hy : φ y = y) : x = y := by
  have h := hlip x y
  rw [hx, hy] at h
  have h0 := abs_nonneg (x - y)
  have : |x - y| = 0 := by nlinarith
  exact sub_eq_zero.mp (abs_eq_zero.mp this)

/-- The plateau is a fixed point of the response. -/
theorem plateau_fixed {q0 u0 c d : ℝ} (hc : 0 < c) (hd : 0 < d) (hq : u0 < q0) :
    d * max ((q0 - u0) - c * (d * (q0 - u0) / (1 + c * d))) 0 = d * (q0 - u0) / (1 + c * d) := by
  have h : (1 + c * d) ≠ 0 := by positivity
  have hpos : 0 < 1 + c * d := by positivity
  have hq' : 0 < q0 - u0 := sub_pos.mpr hq
  have hA : (q0 - u0) - c * (d * (q0 - u0) / (1 + c * d)) = (q0 - u0) / (1 + c * d) := by
    field_simp
    ring
  rw [hA, max_eq_left (div_nonneg hq'.le hpos.le)]
  ring

/-- The gain rule: if `G = c d < 1`, the upper and lower limits of the crowd both equal the plateau. -/
theorem gain_rule {q0 u0 c d Nlo Nhi : ℝ} (hc : 0 < c) (hd : 0 < d) (hq : u0 < q0) (hG : c * d < 1)
    (hle : Nlo ≤ Nhi)
    (h1 : Nhi ≤ d * max ((q0 - u0) - c * Nlo) 0) (h2 : d * max ((q0 - u0) - c * Nhi) 0 ≤ Nlo) :
    Nlo = d * (q0 - u0) / (1 + c * d) ∧ Nhi = d * (q0 - u0) / (1 + c * d) := by
  have hlip : ∀ x y, |(fun n => d * max ((q0 - u0) - c * n) 0) x - (fun n => d * max ((q0 - u0) - c * n) 0) y|
      ≤ c * d * |x - y| := fun x y => response_lipschitz (q0 - u0) hc.le hd.le x y
  have heq : Nlo = Nhi := gain_rule_core (φ := fun n => d * max ((q0 - u0) - c * n) 0) hG hlip hle h1 h2
  have hfix : (fun n => d * max ((q0 - u0) - c * n) 0) Nlo = Nlo := by
    apply le_antisymm
    · have := h2; rw [← heq] at this; exact this
    · have := h1; rw [← heq] at this; exact this
  have hstar := fixed_point_unique (φ := fun n => d * max ((q0 - u0) - c * n) 0) hG hlip hfix
    (plateau_fixed hc hd hq)
  exact ⟨hstar, heq ▸ hstar⟩

/-! ## 5. Old news (Propositions 5 and 7) -/

/-- With a gain below one, the crossing condition `cos(ωτ) = -1/G` cannot hold: `-1/G < -1`. -/
theorem no_crossing_below_one {G x : ℝ} (hG0 : 0 < G) (hG : G < 1) (hx : -1 ≤ x) : x ≠ -1 / G := by
  intro h
  have h1 : 1 < 1 / G := by
    rw [lt_div_iff₀ hG0]; linarith
  have h2 : -1 / G = -(1 / G) := by ring
  rw [h, h2] at hx
  linarith

/-- The secant bound for three equal lags: `sec³(π/3) = 8`, since `cos(π/3) = 1/2`. -/
theorem secant_three : (1 / (1 / 2 : ℝ)) ^ 3 = 8 := by norm_num

/-- The secant bound for four equal lags: `sec⁴(π/4) = 4`, since `cos(π/4) = √2/2`. -/
theorem secant_four : (1 / (Real.sqrt 2 / 2)) ^ 4 = 4 := by
  have h : Real.sqrt 2 ^ 2 = 2 := Real.sq_sqrt (by norm_num)
  have h4 : Real.sqrt 2 ^ 4 = 4 := by
    have : Real.sqrt 2 ^ 4 = (Real.sqrt 2 ^ 2) ^ 2 := by ring
    rw [this, h]; norm_num
  have h0 : Real.sqrt 2 ≠ 0 := by positivity
  have e : (1 / (Real.sqrt 2 / 2)) ^ 4 = 16 / Real.sqrt 2 ^ 4 := by
    field_simp
    ring
  rw [e, h4]; norm_num

/-! ## 6. The composition channel (Proposition 9)

The characteristic polynomial at a working state is `λ³ + c2 λ² + c1 λ + c0` with
`c2 = a + bH + bL`, `c1 = a bH (1 - P) + a bL (2 - R) + bH bL`, `c0 = a bH bL (2 - R - P)`.
Below, `u = 1 - P` and `v = 2 - R`. -/

/-- If `P ≤ 1` the Routh-Hurwitz inequality `c0 < c2 c1` holds at all speeds. -/
theorem working_state_stable {a bH bL u v : ℝ} (ha : 0 < a) (hbH : 0 < bH) (hbL : 0 < bL)
    (hu : 0 ≤ u) (hv : 0 < v) :
    a * bH * bL * (u + v - 1) < (a + bH + bL) * (a * bH * u + a * bL * v + bH * bL) := by
  have key : (a + bH + bL) * (a * bH * u + a * bL * v + bH * bL) - a * bH * bL * (u + v - 1)
      = a ^ 2 * bH * u + a ^ 2 * bL * v + 2 * (a * bH * bL) + a * bH ^ 2 * u + bH ^ 2 * bL
        + a * bL ^ 2 * v + bH * bL ^ 2 := by ring
  have pos : 0 < a ^ 2 * bH * u + a ^ 2 * bL * v + 2 * (a * bH * bL) + a * bH ^ 2 * u + bH ^ 2 * bL
        + a * bL ^ 2 * v + bH * bL ^ 2 := by positivity
  linarith

/-- The same in the paper's variables: `P ≤ 1` and `R < 1` give `c0 < c2 c1`, and all coefficients are positive. -/
theorem working_state_stable' {a bH bL P R : ℝ} (ha : 0 < a) (hbH : 0 < bH) (hbL : 0 < bL)
    (hP : P ≤ 1) (hR : R < 1) :
    a * bH * bL * (2 - R - P) < (a + bH + bL) * (a * bH * (1 - P) + a * bL * (2 - R) + bH * bL) := by
  have h := working_state_stable (u := 1 - P) (v := 2 - R) ha hbH hbL (by linarith) (by linarith)
  have e : (1 - P) + (2 - R) - 1 = 2 - R - P := by ring
  rw [e] at h
  exact h

/-- If `P > 1`, slow enough unwanted users make `c1` negative: the working state is unstable. -/
theorem slow_unwanted_unstable {a bH P R : ℝ} (ha : 0 < a) (hbH : 0 < bH) (hP : 1 < P) (hR : R < 1) :
    ∃ ε > 0, ∀ bL, 0 < bL → bL < ε → a * bH * (1 - P) + a * bL * (2 - R) + bH * bL < 0 := by
  have hY : 0 < a * (2 - R) + bH := by nlinarith
  refine ⟨a * bH * (P - 1) / (a * (2 - R) + bH), by
    apply div_pos _ hY
    have : 0 < P - 1 := by linarith
    positivity, ?_⟩
  intro bL _ hlt
  have h1 := mul_lt_mul_of_pos_right hlt hY
  have e : a * bH * (P - 1) / (a * (2 - R) + bH) * (a * (2 - R) + bH) = a * bH * (P - 1) := by
    field_simp
  rw [e] at h1
  nlinarith

/-- For the example curve (`k = 4`, `h = 1/2`) the line `P = 1` is exactly `R = 1/2`. -/
theorem safe_line_example : (1 - (1 / 2 : ℝ)) * (4 * (1 / 2) ^ 4 / ((1 / 2) ^ 4 + (1 / 2) ^ 4)) = 1 := by
  norm_num

/-! ## 7. The chase (Propositions 12 and 13, Theorem 14) -/

/-- The characteristic polynomial at the even mix, expanded. -/
theorem mix_charpoly (l A a bF K : ℝ) :
    (l - A) * (l + a) * (l + bF) + K
      = l ^ 3 + (a + bF - A) * l ^ 2 + (a * bF - A * (a + bF)) * l + (K - A * a * bF) := by ring

/-- Its value at `-a` and at `-bF` is `K`. -/
theorem mix_charpoly_at (A a bF K : ℝ) :
    ((-a) - A) * ((-a) + a) * ((-a) + bF) + K = K ∧ ((-bF) - A) * ((-bF) + a) * ((-bF) + bF) + K = K := by
  constructor <;> ring

/-- The characteristic polynomial at the even mix has a real root below both `-a` and `-bF`. -/
theorem mix_real_root {A a bF K : ℝ} (hA : 0 < A) (ha : 0 < a) (hb : 0 < bF) (hK : 0 < K) :
    ∃ l : ℝ, l < -a ∧ l < -bF ∧ (l - A) * (l + a) * (l + bF) + K = 0 := by
  set f : ℝ → ℝ := fun l => (l - A) * (l + a) * (l + bF) + K with hf
  have hcont : Continuous f := by
    rw [hf]; fun_prop
  -- a point far to the left where the polynomial is negative
  set l0 : ℝ := -(a + bF + K + 1) with hl0
  -- the right end: minus the larger of a and bF
  set m : ℝ := -(max a bF) with hm
  have hfm : f m = K := by
    rw [hf, hm]
    rcases max_cases a bF with ⟨h, _⟩ | ⟨h, _⟩ <;> simp [h]
  have hl0m : l0 ≤ m := by
    rw [hl0, hm]
    have : max a bF ≤ a + bF := max_le (by linarith) (by linarith)
    linarith
  have hfl0 : f l0 < 0 := by
    rw [hf, hl0]
    have e : (-(a + bF + K + 1) - A) * (-(a + bF + K + 1) + a) * (-(a + bF + K + 1) + bF) + K
        = -((a + bF + K + 1 + A) * (bF + K + 1) * (a + K + 1)) + K := by ring
    simp only [e]
    have h1 : K + 1 ≤ a + bF + K + 1 + A := by linarith
    have h2 : (1 : ℝ) ≤ bF + K + 1 := by linarith
    have h3 : (1 : ℝ) ≤ a + K + 1 := by linarith
    have h4 : (K + 1) * 1 ≤ (a + bF + K + 1 + A) * (bF + K + 1) :=
      mul_le_mul h1 h2 (by norm_num) (by linarith)
    have h5 : (K + 1) * 1 * 1 ≤ (a + bF + K + 1 + A) * (bF + K + 1) * (a + K + 1) :=
      mul_le_mul h4 h3 (by norm_num) (by positivity)
    linarith
  have h0 : (0 : ℝ) ∈ Set.Icc (f l0) (f m) := ⟨hfl0.le, by rw [hfm]; exact hK.le⟩
  obtain ⟨c, hc, hfc⟩ := intermediate_value_Icc hl0m hcont.continuousOn h0
  have hcm : c ≠ m := by
    intro h; rw [h, hfm] at hfc; linarith
  have hclt : c < m := lt_of_le_of_ne hc.2 hcm
  refine ⟨c, ?_, ?_, hfc⟩
  · have : a ≤ max a bF := le_max_left _ _
    rw [hm] at hclt; linarith
  · have : bF ≤ max a bF := le_max_right _ _
    rw [hm] at hclt; linarith

/-- The constant coefficient is `a bF bI β βF (γ - γ0)` with `γ0 = (βκ - 1)/(β βF)`. -/
theorem mix_c0 {a bF bI β βF κ γ : ℝ} (hβ : 0 < β) (hβF : 0 < βF) :
    a * bF * bI * β * βF * γ - bI * (β * κ - 1) * a * bF
      = a * bF * bI * β * βF * (γ - (β * κ - 1) / (β * βF)) := by
  have h1 : β ≠ 0 := hβ.ne'
  have h2 : βF ≠ 0 := hβF.ne'
  field_simp

/-- `c1 > 0` already forces `c2 > 0`. -/
theorem c1_pos_imp_c2_pos {A a bF : ℝ} (ha : 0 < a) (hb : 0 < bF)
    (h : 0 < a * bF - A * (a + bF)) : 0 < a + bF - A := by
  by_contra hc
  have hc' : a + bF ≤ A := by linarith [not_lt.mp hc]
  have h1 : (a + bF) * (a + bF) ≤ A * (a + bF) :=
    mul_le_mul_of_nonneg_right hc' (by linarith)
  nlinarith [mul_pos ha hb, sq_nonneg (a - bF)]

/-- The Routh-Hurwitz conditions at the even mix, in the form stated in Proposition 13. -/
theorem mix_stable_iff {A a bF c0 : ℝ} (ha : 0 < a) (hb : 0 < bF) :
    (0 < a + bF - A ∧ 0 < c0 ∧ c0 < (a + bF - A) * (a * bF - A * (a + bF)))
      ↔ (0 < a * bF - A * (a + bF) ∧ 0 < c0 ∧ c0 < (a + bF - A) * (a * bF - A * (a + bF))) := by
  constructor
  · rintro ⟨h2, h0, h⟩
    refine ⟨?_, h0, h⟩
    by_contra hc
    have hc' := not_lt.mp hc
    nlinarith [mul_nonneg h2.le (neg_nonneg.mpr hc')]
  · rintro ⟨h1, h0, h⟩
    exact ⟨c1_pos_imp_c2_pos ha hb h1, h0, h⟩

/-- The upper end of the stable range, `γ_mix`. -/
theorem gamma_mix_iff {K X γ γ0 : ℝ} (hK : 0 < K) : K * (γ - γ0) < X ↔ γ < γ0 + X / K := by
  have e : K * (X / K) = X := by field_simp
  constructor
  · intro h
    by_contra hc
    have h1 : X / K ≤ γ - γ0 := by linarith [not_lt.mp hc]
    have h2 := mul_le_mul_of_nonneg_left h1 hK.le
    linarith
  · intro h
    have h1 : γ - γ0 < X / K := by linarith
    have h2 := mul_lt_mul_of_pos_left h1 hK
    linarith

/-- The direction of the curve `W`: followers' belief has the sign opposite to insiders, followers the same sign. -/
theorem stable_direction {a bF βF l vx : ℝ} (ha : 0 < a) (hb : 0 < bF) (hβF : 0 < βF)
    (hla : l < -a) (hlb : l < -bF) (hv : 0 < vx) :
    a * vx / (a + l) < 0 ∧ 0 < bF * βF * (a * vx / (a + l)) / (bF + l) := by
  have h1 : a * vx / (a + l) < 0 := div_neg_of_pos_of_neg (by positivity) (by linarith)
  refine ⟨h1, ?_⟩
  apply div_pos_of_neg_of_neg _ (by linarith)
  have : 0 < bF * βF := by positivity
  nlinarith

/-- Theorem 14 (iii): on a periodic orbit insiders cannot stay on one side. If `x` had a positive minimum
`m`, the followers there would have `γ y = φ(m)` and `y ≥ T(m)`; but past the threshold `φ(m) < γ T(m)`. -/
theorem no_one_sided_cycle {γ φm Tm y : ℝ} (hγ : 0 < γ) (hlt : φm < γ * Tm) (hmin : γ * y = φm)
    (hy : Tm ≤ y) : False := by
  nlinarith [mul_le_mul_of_nonneg_left hy hγ.le]

/-! ## 8. Sharp switching (Proposition 16)

With `E = exp(-r T)` and equal follower speeds, the equation for the time in a venue is
`κ/γ = 1 - 4E/(1 + E)²`. Since `tanh(rT/2) = (1 - E)/(1 + E)`, this is `κ/γ = tanh²(rT/2)`. -/

theorem sharp_equal_speeds {E : ℝ} (hE : 0 < E) : 1 - 4 * E / (1 + E) ^ 2 = ((1 - E) / (1 + E)) ^ 2 := by
  have h : (1 + E) ≠ 0 := by positivity
  field_simp
  ring

/-- `4E/(1 + E)²` increases with `E` on `(0, 1]`, so the time in a venue is uniquely determined. -/
theorem sharp_monotone {E1 E2 : ℝ} (h1 : 0 < E1) (h12 : E1 < E2) (h2 : E2 ≤ 1) :
    4 * E1 / (1 + E1) ^ 2 < 4 * E2 / (1 + E2) ^ 2 := by
  have hE2 : 0 < E2 := lt_trans h1 h12
  have hp1 : 0 < (1 + E1) ^ 2 := by positivity
  have hp2 : 0 < (1 + E2) ^ 2 := by positivity
  have hprod : E1 * E2 < 1 := by nlinarith
  rw [div_lt_div_iff₀ hp1 hp2]
  nlinarith [mul_pos (sub_pos.mpr h12) (sub_pos.mpr hprod)]

end Crowding
