/-
Crowding Out the Good: a beginning on the outside theorems behind the chase (Theorem 14 (i), (ii), (iv)).

Parts (ii) and (iv) of Theorem 14 rest on two published theorems about three-dimensional systems (Katz,
Giordano and Margaliot 2024; Zhu and Smith 1994). Those theorems are not formalized here. What this file does:

  1. proves, for the chase equations, the conditions those theorems ask for: smoothness and analyticity, the
     sign pattern of the Jacobian, the resting points, uniqueness of solutions, the invariant box, and the
     sign of the determinant at the resting point;
  2. proves the first step of the first theorem directly: a solution outside both of two excluded octants
     stays outside both (`six_octants_invariant`);
  3. proves the order of moves: insiders reach the line first, then the followers' belief, then the
     followers (`insiders_move_first`, `belief_moves_second`, `followers_move_last`);
  4. proves the paper's own step in part (ii): a solution that never has insiders and the followers' belief
     strictly on the same side tends to the resting point (`trapped_tends_to_rest`);
  5. states exactly what is taken from the outside theorem (`OutsideTheorem`) and proves that part (ii)
     follows from that statement (`chase_dichotomy`).

The chase equations are
    x' = bI (tanh (β (κ x - γ y)) - x),     z' = a (x - z),     y' = bF (tanh (βF z) - y).
A solution is a triple of functions satisfying them at every time after some starting time T0.

Checked with Lean 4.36.0 and Mathlib v4.36.0:   lake env lean ChaseConditions.lean
-/
import Mathlib.Analysis.Calculus.Deriv.MeanValue
import Mathlib.Analysis.Calculus.ContDiff.Operations
import Mathlib.Analysis.SpecialFunctions.ExpDeriv
import Mathlib.Analysis.SpecialFunctions.Artanh
import Mathlib.Analysis.SpecialFunctions.Trigonometric.DerivHyp
import Mathlib.LinearAlgebra.Matrix.Determinant.Basic
import Mathlib.LinearAlgebra.Matrix.Notation
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Ring
import Mathlib.Tactic.LinearCombination

open Filter Topology Set

namespace Crowding.Conditions

/-! ## The hyperbolic tangent -/

theorem tanh_strictMono : StrictMono Real.tanh := by
  intro u v huv
  by_contra h
  have h' : Real.tanh v ≤ Real.tanh u := not_lt.mp h
  have := Real.artanh_le_artanh (Real.neg_one_lt_tanh v) (Real.tanh_lt_one u) h'
  rw [Real.artanh_tanh, Real.artanh_tanh] at this
  linarith

/-- The derivative of `tanh` is `1 - tanh²`. -/
theorem hasDerivAt_tanh (u : ℝ) : HasDerivAt Real.tanh (1 - Real.tanh u ^ 2) u := by
  have hc : Real.cosh u ≠ 0 := (Real.cosh_pos u).ne'
  have h : HasDerivAt (fun x => Real.sinh x / Real.cosh x)
      ((Real.cosh u * Real.cosh u - Real.sinh u * Real.sinh u) / Real.cosh u ^ 2) u :=
    (Real.hasDerivAt_sinh u).fun_div (Real.hasDerivAt_cosh u) hc
  have e : Real.tanh = fun x => Real.sinh x / Real.cosh x := funext Real.tanh_eq_sinh_div_cosh
  have h2 : HasDerivAt Real.tanh
      ((Real.cosh u * Real.cosh u - Real.sinh u * Real.sinh u) / Real.cosh u ^ 2) u := by
    rw [e]; exact h
  refine h2.congr_deriv ?_
  rw [Real.tanh_eq_sinh_div_cosh, div_pow]
  field_simp

/-- `1 - tanh² > 0`. -/
theorem one_sub_tanh_sq_pos (u : ℝ) : 0 < 1 - Real.tanh u ^ 2 := by
  have h1 : 0 < 1 - Real.tanh u := by linarith [Real.tanh_lt_one u]
  have h2 : 0 < 1 + Real.tanh u := by linarith [Real.neg_one_lt_tanh u]
  nlinarith [mul_pos h1 h2]

theorem tanh_le_two_mul {u : ℝ} (hu : 0 ≤ u) : Real.tanh u ≤ 2 * u := by
  have hE : 0 < Real.exp u := Real.exp_pos u
  have he : 0 < Real.exp (-u) := Real.exp_pos _
  have h1 : 1 - Real.exp (-u) ≤ u := by linarith [Real.add_one_le_exp (-u)]
  have hprod : Real.exp u * Real.exp (-u) = 1 := by rw [← Real.exp_add]; simp
  have he1 : Real.exp (-u) ≤ 1 := Real.exp_le_one_iff.mpr (by linarith)
  have h2 : (1 - Real.exp (-u)) * (1 + Real.exp (-u)) ≤ u * 2 :=
    mul_le_mul h1 (by linarith) (by linarith) hu
  have h3 : Real.exp u * ((1 - Real.exp (-u)) * (1 + Real.exp (-u))) ≤ Real.exp u * (u * 2) :=
    mul_le_mul_of_nonneg_left h2 hE.le
  have h4 : Real.exp u * ((1 - Real.exp (-u)) * (1 + Real.exp (-u))) = Real.exp u - Real.exp (-u) := by
    linear_combination (-Real.exp (-u)) * hprod
  have h5 : 0 ≤ 2 * u * Real.exp (-u) := by positivity
  rw [Real.tanh_eq, div_le_iff₀ (by positivity)]
  linarith

/-- `|tanh u| ≤ 2 |u|`. -/
theorem abs_tanh_le (u : ℝ) : |Real.tanh u| ≤ 2 * |u| := by
  rcases le_total 0 u with hu | hu
  · have h0 : 0 ≤ Real.tanh u := by
      have := tanh_strictMono.monotone hu
      rwa [Real.tanh_zero] at this
    rw [abs_of_nonneg h0, abs_of_nonneg hu]
    exact tanh_le_two_mul hu
  · have h0 : Real.tanh u ≤ 0 := by
      have := tanh_strictMono.monotone hu
      rwa [Real.tanh_zero] at this
    rw [abs_of_nonpos h0, abs_of_nonpos hu]
    have := tanh_le_two_mul (u := -u) (by linarith)
    rw [Real.tanh_neg] at this
    linarith

/-- `|tanh u| < 1`. -/
theorem abs_tanh_lt_one (u : ℝ) : |Real.tanh u| < 1 :=
  abs_lt.mpr ⟨Real.neg_one_lt_tanh u, Real.tanh_lt_one u⟩

/-! ## The right-hand sides and the sign pattern of the Jacobian -/

/-- The insiders' equation. -/
noncomputable def fx (bI β κ γ x y : ℝ) : ℝ := bI * (Real.tanh (β * (κ * x - γ * y)) - x)
/-- The equation for the followers' belief. -/
def fz (a x z : ℝ) : ℝ := a * (x - z)
/-- The followers' equation. -/
noncomputable def fy (bF βF z y : ℝ) : ℝ := bF * (Real.tanh (βF * z) - y)

/-- `∂x'/∂y = -bI β γ (1 - tanh²)`. -/
theorem fx_dy (bI β κ γ x y : ℝ) :
    HasDerivAt (fun y => fx bI β κ γ x y)
      (-(bI * β * γ * (1 - Real.tanh (β * (κ * x - γ * y)) ^ 2))) y := by
  have h1 : HasDerivAt (fun y : ℝ => γ * y) γ y := hasDerivAt_const_mul γ
  have hin : HasDerivAt (fun y => β * (κ * x - γ * y)) (β * -γ) y := (h1.const_sub (κ * x)).const_mul β
  have hc : HasDerivAt (Real.tanh ∘ fun y => β * (κ * x - γ * y))
      ((1 - Real.tanh (β * (κ * x - γ * y)) ^ 2) * (β * -γ)) y :=
    HasDerivAt.comp y (hasDerivAt_tanh (β * (κ * x - γ * y))) hin
  have h2 := (hc.sub_const x).const_mul bI
  exact h2.congr_deriv (by ring)

/-- `∂x'/∂x = bI (β κ (1 - tanh²) - 1)`. -/
theorem fx_dx (bI β κ γ x y : ℝ) :
    HasDerivAt (fun x => fx bI β κ γ x y)
      (bI * (β * κ * (1 - Real.tanh (β * (κ * x - γ * y)) ^ 2) - 1)) x := by
  have h1 : HasDerivAt (fun x : ℝ => κ * x) κ x := hasDerivAt_const_mul κ
  have hin : HasDerivAt (fun x => β * (κ * x - γ * y)) (β * κ) x := (h1.sub_const (γ * y)).const_mul β
  have hc : HasDerivAt (Real.tanh ∘ fun x => β * (κ * x - γ * y))
      ((1 - Real.tanh (β * (κ * x - γ * y)) ^ 2) * (β * κ)) x :=
    HasDerivAt.comp x (hasDerivAt_tanh (β * (κ * x - γ * y))) hin
  have h2 := (hc.fun_sub (hasDerivAt_id x)).const_mul bI
  exact h2.congr_deriv (by ring)

/-- `∂y'/∂z = bF βF (1 - tanh²)`. -/
theorem fy_dz (bF βF z y : ℝ) :
    HasDerivAt (fun z => fy bF βF z y) (bF * βF * (1 - Real.tanh (βF * z) ^ 2)) z := by
  have hin : HasDerivAt (fun z : ℝ => βF * z) βF z := hasDerivAt_const_mul βF
  have hc : HasDerivAt (Real.tanh ∘ fun z => βF * z) ((1 - Real.tanh (βF * z) ^ 2) * βF) z :=
    HasDerivAt.comp z (hasDerivAt_tanh (βF * z)) hin
  have h2 := (hc.sub_const y).const_mul bF
  exact h2.congr_deriv (by ring)

/-- `∂z'/∂x = a`. -/
theorem fz_dx (a x z : ℝ) : HasDerivAt (fun x => fz a x z) a x := by
  have h2 := ((hasDerivAt_id x).sub_const z).const_mul a
  exact h2.congr_deriv (by ring)

/-- **The sign pattern.** In the order `(x, z, y)`: `∂x'/∂y < 0`, `∂z'/∂x > 0`, `∂y'/∂z > 0`, and the other
three off-diagonal entries vanish because `x'` does not involve `z`, `z'` does not involve `y`, and `y'` does
not involve `x`. This is the pattern called strongly 2-cooperative; with `z` replaced by `-z` every
off-diagonal entry is `≤ 0`, the pattern called competitive. -/
theorem sign_pattern {a bI bF β βF γ : ℝ} (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β)
    (hβF : 0 < βF) (hγ : 0 < γ) (κ x z y : ℝ) :
    -(bI * β * γ * (1 - Real.tanh (β * (κ * x - γ * y)) ^ 2)) < 0 ∧ 0 < a ∧
      0 < bF * βF * (1 - Real.tanh (βF * z) ^ 2) := by
  refine ⟨?_, ha, ?_⟩
  · have := one_sub_tanh_sq_pos (β * (κ * x - γ * y))
    have h : 0 < bI * β * γ * (1 - Real.tanh (β * (κ * x - γ * y)) ^ 2) := by positivity
    linarith
  · have := one_sub_tanh_sq_pos (βF * z)
    positivity

/-- `tanh` is smooth. -/
theorem contDiff_tanh {n : WithTop ℕ∞} : ContDiff ℝ n Real.tanh := by
  have e : Real.tanh = fun x => Real.sinh x / Real.cosh x := funext Real.tanh_eq_sinh_div_cosh
  rw [e]
  exact Real.contDiff_sinh.div Real.contDiff_cosh fun x => (Real.cosh_pos x).ne'

/-- **The equations are smooth:** the right-hand side, as a map of `(x, z, y)`, has continuous derivatives
of every order. -/
theorem contDiff_field {n : WithTop ℕ∞} (a bI bF β βF κ γ : ℝ) :
    ContDiff ℝ n (fun p : ℝ × ℝ × ℝ =>
      (fx bI β κ γ p.1 p.2.2, fz a p.1 p.2.1, fy bF βF p.2.1 p.2.2)) := by
  have hx : ContDiff ℝ n (fun p : ℝ × ℝ × ℝ => p.1) := contDiff_fst
  have hz : ContDiff ℝ n (fun p : ℝ × ℝ × ℝ => p.2.1) := contDiff_fst.comp contDiff_snd
  have hy : ContDiff ℝ n (fun p : ℝ × ℝ × ℝ => p.2.2) := contDiff_snd.comp contDiff_snd
  have h1 : ContDiff ℝ n (fun p : ℝ × ℝ × ℝ => fx bI β κ γ p.1 p.2.2) := by
    unfold fx
    exact contDiff_const.mul ((contDiff_tanh.comp
      (contDiff_const.mul ((contDiff_const.mul hx).sub (contDiff_const.mul hy)))).sub hx)
  have h2 : ContDiff ℝ n (fun p : ℝ × ℝ × ℝ => fz a p.1 p.2.1) := by
    unfold fz
    exact contDiff_const.mul (hx.sub hz)
  have h3 : ContDiff ℝ n (fun p : ℝ × ℝ × ℝ => fy bF βF p.2.1 p.2.2) := by
    unfold fy
    exact contDiff_const.mul ((contDiff_tanh.comp (contDiff_const.mul hz)).sub hy)
  exact h1.prodMk (h2.prodMk h3)

/-- `tanh` is analytic. -/
theorem analyticAt_tanh (u : ℝ) : AnalyticAt ℝ Real.tanh u := by
  have e : Real.tanh = fun x => Real.sinh x / Real.cosh x := funext Real.tanh_eq_sinh_div_cosh
  rw [e]
  exact Real.analyticAt_sinh.div Real.analyticAt_cosh (Real.cosh_pos u).ne'

/-- **The equations are analytic:** near every point the right-hand side is the sum of a power series. -/
theorem analyticAt_field (a bI bF β βF κ γ : ℝ) (p : ℝ × ℝ × ℝ) :
    AnalyticAt ℝ (fun p : ℝ × ℝ × ℝ =>
      (fx bI β κ γ p.1 p.2.2, fz a p.1 p.2.1, fy bF βF p.2.1 p.2.2)) p := by
  have hx : AnalyticAt ℝ (fun p : ℝ × ℝ × ℝ => p.1) p := analyticAt_fst
  have hz : AnalyticAt ℝ (fun p : ℝ × ℝ × ℝ => p.2.1) p := analyticAt_fst.comp analyticAt_snd
  have hy : AnalyticAt ℝ (fun p : ℝ × ℝ × ℝ => p.2.2) p := analyticAt_snd.comp analyticAt_snd
  have h1 : AnalyticAt ℝ (fun p : ℝ × ℝ × ℝ => fx bI β κ γ p.1 p.2.2) p := by
    unfold fx
    have hin : AnalyticAt ℝ (fun p : ℝ × ℝ × ℝ => β * (κ * p.1 - γ * p.2.2)) p :=
      analyticAt_const.mul ((analyticAt_const.mul hx).sub (analyticAt_const.mul hy))
    have ht : AnalyticAt ℝ (fun p : ℝ × ℝ × ℝ => Real.tanh (β * (κ * p.1 - γ * p.2.2))) p :=
      (analyticAt_tanh _).comp hin
    exact analyticAt_const.mul (ht.sub hx)
  have h2 : AnalyticAt ℝ (fun p : ℝ × ℝ × ℝ => fz a p.1 p.2.1) p := by
    unfold fz
    exact analyticAt_const.mul (hx.sub hz)
  have h3 : AnalyticAt ℝ (fun p : ℝ × ℝ × ℝ => fy bF βF p.2.1 p.2.2) p := by
    unfold fy
    have hin : AnalyticAt ℝ (fun p : ℝ × ℝ × ℝ => βF * p.2.1) p := analyticAt_const.mul hz
    have ht : AnalyticAt ℝ (fun p : ℝ × ℝ × ℝ => Real.tanh (βF * p.2.1)) p :=
      (analyticAt_tanh _).comp hin
    exact analyticAt_const.mul (ht.sub hy)
  exact h1.prod (h2.prod h3)

/-! ## Resting points -/

/-- The resting points: `z = x`, `y = tanh (βF x)` and `x = tanh (β (κ x - γ tanh (βF x)))`. -/
theorem rest_iff {a bI bF β βF κ γ : ℝ} (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (x z y : ℝ) :
    (fx bI β κ γ x y = 0 ∧ fz a x z = 0 ∧ fy bF βF z y = 0) ↔
      (z = x ∧ y = Real.tanh (βF * x) ∧ x = Real.tanh (β * (κ * x - γ * Real.tanh (βF * x)))) := by
  unfold fx fz fy
  constructor
  · rintro ⟨h1, h2, h3⟩
    have hz : z = x := by
      rcases mul_eq_zero.mp h2 with h | h
      · exact absurd h ha.ne'
      · linarith
    have hy : y = Real.tanh (βF * x) := by
      rcases mul_eq_zero.mp h3 with h | h
      · exact absurd h hbF.ne'
      · rw [hz] at h; linarith
    refine ⟨hz, hy, ?_⟩
    rcases mul_eq_zero.mp h1 with h | h
    · exact absurd h hbI.ne'
    · rw [hy] at h; linarith
  · rintro ⟨hz, hy, hx⟩
    refine ⟨?_, ?_, ?_⟩
    · rw [hy, ← hx]; ring
    · rw [hz]; ring
    · rw [hz, hy]; ring

/-- No settled state with insiders on the positive side. -/
theorem no_settled_pos {β βF κ γ : ℝ} (hγ : 0 < γ)
    (hΓ : ∀ m, 0 < m → m < 1 → κ * m - Real.artanh m / β < γ * Real.tanh (βF * m)) (hβ : 0 < β) :
    ∀ m, 0 < m → ∀ w, Real.tanh (β * (κ * m - γ * w)) = m → w < Real.tanh (βF * m) := by
  intro m hm w hw
  have hm1 : m < 1 := by rw [← hw]; exact Real.tanh_lt_one _
  have hart : Real.artanh m = β * (κ * m - γ * w) := by
    have := Real.artanh_tanh (β * (κ * m - γ * w))
    rw [hw] at this
    exact this
  have h := hΓ m hm hm1
  rw [hart] at h
  have e : β * (κ * m - γ * w) / β = κ * m - γ * w := by field_simp
  rw [e] at h
  have h2 : γ * w < γ * Real.tanh (βF * m) := by linarith
  exact lt_of_mul_lt_mul_left h2 hγ.le

/-- **The resting point is unique.** If `γ` exceeds `Γ(m)` for every `0 < m < 1`, the even mix is the only
resting point. -/
theorem rest_unique {a bI bF β βF κ γ : ℝ} (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β)
    (hγ : 0 < γ) (hΓ : ∀ m, 0 < m → m < 1 → κ * m - Real.artanh m / β < γ * Real.tanh (βF * m))
    {x z y : ℝ} (h : fx bI β κ γ x y = 0 ∧ fz a x z = 0 ∧ fy bF βF z y = 0) : x = 0 ∧ z = 0 ∧ y = 0 := by
  obtain ⟨hz, hy, hx⟩ := (rest_iff ha hbI hbF x z y).mp h
  have hno := no_settled_pos hγ hΓ hβ
  have hx0 : x = 0 := by
    rcases lt_trichotomy x 0 with hneg | h0 | hpos
    · -- mirror image
      have e1 : β * (κ * (-x) - γ * (-Real.tanh (βF * x))) = -(β * (κ * x - γ * Real.tanh (βF * x))) := by
        ring
      have hx' : Real.tanh (β * (κ * (-x) - γ * (-Real.tanh (βF * x)))) = -x := by
        rw [e1, Real.tanh_neg, ← hx]
      have := hno (-x) (by linarith) (-Real.tanh (βF * x)) hx'
      have e2 : βF * (-x) = -(βF * x) := by ring
      rw [e2, Real.tanh_neg] at this
      linarith
    · exact h0
    · have := hno x hpos (Real.tanh (βF * x)) hx.symm
      linarith
  refine ⟨hx0, by rw [hz, hx0], ?_⟩
  rw [hy, hx0]; simp

/-- **Settled states (Proposition 12).** For `0 < |x| < 1`, the point `(x, x, tanh (βF x))` is a resting point
exactly when `γ = Γ(x) = (κ x - artanh x / β) / tanh (βF x)`. -/
theorem settled_iff_Gamma {β βF κ γ x : ℝ} (hβ : 0 < β) (hβF : 0 < βF) (hx0 : x ≠ 0) (hx1 : |x| < 1) :
    x = Real.tanh (β * (κ * x - γ * Real.tanh (βF * x))) ↔
      γ = (κ * x - Real.artanh x / β) / Real.tanh (βF * x) := by
  have hT : Real.tanh (βF * x) ≠ 0 := by
    intro h
    have h0 : βF * x = 0 := tanh_strictMono.injective (by rw [h, Real.tanh_zero])
    rcases mul_eq_zero.mp h0 with h' | h'
    · exact hβF.ne' h'
    · exact hx0 h'
  have hmem : x ∈ Ioo (-1 : ℝ) 1 := abs_lt.mp hx1
  constructor
  · intro h
    have hart : Real.artanh x = β * (κ * x - γ * Real.tanh (βF * x)) := by
      have := Real.artanh_tanh (β * (κ * x - γ * Real.tanh (βF * x)))
      rw [← h] at this
      exact this
    rw [hart, eq_div_iff hT]
    field_simp
    ring
  · intro h
    have h1 : γ * Real.tanh (βF * x) = κ * x - Real.artanh x / β := by
      rw [h, div_mul_cancel₀ _ hT]
    have h2 : β * (κ * x - γ * Real.tanh (βF * x)) = Real.artanh x := by
      rw [h1]; field_simp; ring
    rw [h2, Real.tanh_artanh hmem]

/-- The even mix is a resting point. -/
theorem origin_rest (a bI bF β βF κ γ : ℝ) :
    fx bI β κ γ 0 0 = 0 ∧ fz a 0 0 = 0 ∧ fy bF βF 0 0 = 0 := by
  unfold fx fz fy
  simp

/-! ## The linearization at the even mix -/

/-- The Jacobian at the even mix has entries `A = bI (βκ - 1)`, `-bI β γ`, `a`, `-a`, `bF βF`, `-bF`. -/
theorem jacobian_at_origin (a bI bF β βF κ γ : ℝ) :
    HasDerivAt (fun x => fx bI β κ γ x 0) (bI * (β * κ - 1)) 0 ∧
      HasDerivAt (fun y => fx bI β κ γ 0 y) (-(bI * β * γ)) 0 ∧
      HasDerivAt (fun x => fz a x 0) a 0 ∧
      HasDerivAt (fun z => fy bF βF z 0) (bF * βF) 0 := by
  refine ⟨?_, ?_, fz_dx a 0 0, ?_⟩
  · exact (fx_dx bI β κ γ 0 0).congr_deriv (by simp)
  · exact (fx_dy bI β κ γ 0 0).congr_deriv (by simp)
  · exact (fy_dz bF βF 0 0).congr_deriv (by simp)

/-- The determinant of the Jacobian at the even mix. -/
theorem det_at_origin (a bI bF β βF κ γ : ℝ) :
    Matrix.det !![bI * (β * κ - 1), 0, -(bI * β * γ); a, -a, 0; 0, bF * βF, -bF]
      = -(a * bF * bI * (β * βF * γ - (β * κ - 1))) := by
  rw [Matrix.det_fin_three]
  simp
  ring

/-- **The determinant is negative** exactly when `γ > γ0 = (βκ - 1) / (β βF)`. -/
theorem det_at_origin_neg {a bI bF β βF κ γ : ℝ} (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β)
    (hβF : 0 < βF) :
    Matrix.det !![bI * (β * κ - 1), 0, -(bI * β * γ); a, -a, 0; 0, bF * βF, -bF] < 0 ↔
      (β * κ - 1) / (β * βF) < γ := by
  rw [det_at_origin, div_lt_iff₀ (by positivity)]
  have hpos : 0 < a * bF * bI := by positivity
  constructor
  · intro h
    have : 0 < a * bF * bI * (β * βF * γ - (β * κ - 1)) := by linarith
    have := (mul_pos_iff_of_pos_left hpos).mp this
    linarith
  · intro h
    have : 0 < a * bF * bI * (β * βF * γ - (β * κ - 1)) := mul_pos hpos (by linarith)
    linarith

/-! ## A first-order lag follows its input -/

theorem lag_upper {b : ℝ} (hb : 0 < b) {u N : ℝ → ℝ} {T0 : ℝ}
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (u t - N t)) t) {M : ℝ} (hu : ∀ᶠ t in atTop, u t ≤ M)
    {ε : ℝ} (hε : 0 < ε) : ∀ᶠ t in atTop, N t ≤ M + ε := by
  obtain ⟨T', hT'⟩ := eventually_atTop.mp hu
  set T : ℝ := max T' (T0 + 1) with hTdef
  have hT : ∀ t, T ≤ t → u t ≤ M := fun t ht => hT' t (le_trans (le_max_left _ _) ht)
  have hT0 : T0 < T := lt_of_lt_of_le (by linarith) (le_max_right T' (T0 + 1))
  have hg : ∀ t, T0 < t → HasDerivAt (fun s => (N s - M) * Real.exp (b * s))
      (b * Real.exp (b * t) * (u t - M)) t := by
    intro t ht
    have h1 : HasDerivAt (fun s => N s - M) (b * (u t - N t)) t := (hN t ht).sub_const M
    have h2 : HasDerivAt (fun s => Real.exp (b * s)) (Real.exp (b * t) * b) t :=
      (hasDerivAt_const_mul b).exp
    exact (h1.mul h2).congr_deriv (by ring)
  have hmono : AntitoneOn (fun s => (N s - M) * Real.exp (b * s)) (Set.Ici T) := by
    apply antitoneOn_of_deriv_nonpos (convex_Ici T)
    · exact fun t ht => (hg t (lt_of_lt_of_le hT0 ht)).continuousAt.continuousWithinAt
    · exact fun t ht =>
        (hg t (lt_of_lt_of_le hT0 (interior_subset ht))).differentiableAt.differentiableWithinAt
    · intro x hx
      rw [interior_Ici] at hx
      rw [(hg x (lt_trans hT0 hx)).deriv]
      have hux : u x - M ≤ 0 := by linarith [hT x (le_of_lt hx)]
      have hpos : 0 ≤ b * Real.exp (b * x) := by positivity
      exact mul_nonpos_of_nonneg_of_nonpos hpos hux
  set K : ℝ := max (N T - M) 0 with hK
  have hK0 : 0 ≤ K := le_max_right _ _
  have hKN : N T - M ≤ K := le_max_left _ _
  refine eventually_atTop.mpr ⟨max T (T + K / (ε * b)), fun t ht => ?_⟩
  have htT : T ≤ t := le_trans (le_max_left _ _) ht
  have ht2 : T + K / (ε * b) ≤ t := le_trans (le_max_right _ _) ht
  have hgt : (N t - M) * Real.exp (b * t) ≤ (N T - M) * Real.exp (b * T) :=
    hmono (Set.mem_Ici.mpr le_rfl) (Set.mem_Ici.mpr htT) htT
  have hET : 0 < Real.exp (b * T) := Real.exp_pos _
  have hEt : 0 < Real.exp (b * t) := Real.exp_pos _
  have hexp : Real.exp (b * T) * (1 + b * (t - T)) ≤ Real.exp (b * t) := by
    have e : Real.exp (b * t) = Real.exp (b * T) * Real.exp (b * (t - T)) := by
      rw [← Real.exp_add]; congr 1; ring
    rw [e]
    exact mul_le_mul_of_nonneg_left (by linarith [Real.add_one_le_exp (b * (t - T))]) hET.le
  have hs : K ≤ ε * (b * (t - T)) := by
    have h1 : K / (ε * b) ≤ t - T := by linarith
    have h2 : 0 < ε * b := mul_pos hε hb
    have h3 := mul_le_mul_of_nonneg_left h1 h2.le
    have h4 : ε * b * (K / (ε * b)) = K := by field_simp
    nlinarith
  by_contra hc
  have hc' : M + ε < N t := not_le.mp hc
  have h5 : ε * Real.exp (b * t) < (N t - M) * Real.exp (b * t) :=
    mul_lt_mul_of_pos_right (by linarith) hEt
  have h6 : ε * (Real.exp (b * T) * (1 + b * (t - T))) ≤ ε * Real.exp (b * t) :=
    mul_le_mul_of_nonneg_left hexp hε.le
  have h7 : (N T - M) * Real.exp (b * T) ≤ K * Real.exp (b * T) :=
    mul_le_mul_of_nonneg_right hKN hET.le
  have h8 : K * Real.exp (b * T) ≤ ε * (b * (t - T)) * Real.exp (b * T) :=
    mul_le_mul_of_nonneg_right hs hET.le
  nlinarith [mul_pos hε hET]

theorem lag_lower {b : ℝ} (hb : 0 < b) {u N : ℝ → ℝ} {T0 : ℝ}
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (u t - N t)) t) {m : ℝ} (hu : ∀ᶠ t in atTop, m ≤ u t)
    {ε : ℝ} (hε : 0 < ε) : ∀ᶠ t in atTop, m - ε ≤ N t := by
  have hN' : ∀ t, T0 < t →
      HasDerivAt (fun s => -N s) (b * ((fun s => -u s) t - (fun s => -N s) t)) t :=
    fun t ht => (hN t ht).neg.congr_deriv (by ring)
  have h := lag_upper hb hN' (M := -m) (hu.mono fun t ht => by simpa using ht) hε
  exact h.mono fun t ht => by
    have ht' : -N t ≤ -m + ε := ht
    linarith

/-- If the input tends to zero, so does the lagged copy. -/
theorem lag_tendsto_zero {b : ℝ} (hb : 0 < b) {u N : ℝ → ℝ} {T0 : ℝ}
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (u t - N t)) t) (hu : Tendsto u atTop (𝓝 0)) :
    Tendsto N atTop (𝓝 0) := by
  rw [Metric.tendsto_atTop] at hu ⊢
  intro ε hε
  obtain ⟨T, hT⟩ := hu (ε / 4) (by positivity)
  have hup : ∀ᶠ t in atTop, u t ≤ ε / 4 := eventually_atTop.mpr ⟨T, fun t ht => by
    have := hT t ht
    rw [Real.dist_eq, sub_zero] at this
    exact (abs_lt.mp this).2.le⟩
  have hlo : ∀ᶠ t in atTop, -(ε / 4) ≤ u t := eventually_atTop.mpr ⟨T, fun t ht => by
    have := hT t ht
    rw [Real.dist_eq, sub_zero] at this
    exact (abs_lt.mp this).1.le⟩
  have h1 := lag_upper hb hN hup (ε := ε / 4) (by positivity)
  have h2 := lag_lower hb hN hlo (ε := ε / 4) (by positivity)
  obtain ⟨T2, hT2⟩ := eventually_atTop.mp (h1.and h2)
  refine ⟨T2, fun t ht => ?_⟩
  obtain ⟨ha, hb'⟩ := hT2 t ht
  rw [Real.dist_eq, sub_zero, abs_lt]
  constructor <;> linarith

/-- A lagged copy that starts below a ceiling of its input stays below it. -/
theorem lag_stays_le {b : ℝ} (hb : 0 < b) {u N : ℝ → ℝ} {T0 t0 M : ℝ} (ht0 : T0 < t0)
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (u t - N t)) t) (hu : ∀ t, t0 ≤ t → u t ≤ M)
    (h0 : N t0 ≤ M) : ∀ t, t0 ≤ t → N t ≤ M := by
  have hg : ∀ t, T0 < t → HasDerivAt (fun s => (N s - M) * Real.exp (b * s))
      (b * Real.exp (b * t) * (u t - M)) t := by
    intro t ht
    have h1 : HasDerivAt (fun s => N s - M) (b * (u t - N t)) t := (hN t ht).sub_const M
    have h2 : HasDerivAt (fun s => Real.exp (b * s)) (Real.exp (b * t) * b) t :=
      (hasDerivAt_const_mul b).exp
    exact (h1.mul h2).congr_deriv (by ring)
  have hmono : AntitoneOn (fun s => (N s - M) * Real.exp (b * s)) (Set.Ici t0) := by
    apply antitoneOn_of_deriv_nonpos (convex_Ici t0)
    · exact fun t ht => (hg t (lt_of_lt_of_le ht0 ht)).continuousAt.continuousWithinAt
    · exact fun t ht =>
        (hg t (lt_of_lt_of_le ht0 (interior_subset ht))).differentiableAt.differentiableWithinAt
    · intro x hx
      rw [interior_Ici] at hx
      rw [(hg x (lt_trans ht0 hx)).deriv]
      have hux : u x - M ≤ 0 := by linarith [hu x (le_of_lt hx)]
      have hpos : 0 ≤ b * Real.exp (b * x) := by positivity
      exact mul_nonpos_of_nonneg_of_nonpos hpos hux
  intro t ht
  have h := hmono (Set.mem_Ici.mpr le_rfl) (Set.mem_Ici.mpr ht) ht
  have hE0 : 0 < Real.exp (b * t0) := Real.exp_pos _
  have hEt : 0 < Real.exp (b * t) := Real.exp_pos _
  have h1 : (N t0 - M) * Real.exp (b * t0) ≤ 0 :=
    mul_nonpos_of_nonpos_of_nonneg (by linarith) hE0.le
  by_contra hc
  have := mul_pos (sub_pos.mpr (not_le.mp hc)) hEt
  linarith

/-- The mirror image. -/
theorem lag_stays_ge {b : ℝ} (hb : 0 < b) {u N : ℝ → ℝ} {T0 t0 m : ℝ} (ht0 : T0 < t0)
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (u t - N t)) t) (hu : ∀ t, t0 ≤ t → m ≤ u t)
    (h0 : m ≤ N t0) : ∀ t, t0 ≤ t → m ≤ N t := by
  have hN' : ∀ t, T0 < t →
      HasDerivAt (fun s => -N s) (b * ((fun s => -u s) t - (fun s => -N s) t)) t :=
    fun t ht => (hN t ht).neg.congr_deriv (by ring)
  have h := lag_stays_le hb ht0 hN' (M := -m) (fun t ht => by
    show -u t ≤ -m
    linarith [hu t ht]) (by show -N t0 ≤ -m; linarith)
  intro t ht
  have ht' : -N t ≤ -m := h t ht
  linarith

/-! ## Solutions, and the box -/

/-- A solution of the chase equations after time `T0`. -/
structure IsSolution (a bI bF β βF κ γ T0 : ℝ) (x z y : ℝ → ℝ) : Prop where
  hx : ∀ t, T0 < t → HasDerivAt x (bI * (Real.tanh (β * (κ * x t - γ * y t)) - x t)) t
  hz : ∀ t, T0 < t → HasDerivAt z (a * (x t - z t)) t
  hy : ∀ t, T0 < t → HasDerivAt y (bF * (Real.tanh (βF * z t) - y t)) t

section Box

variable {a bI bF β βF κ γ T0 : ℝ} {x z y : ℝ → ℝ}

/-- **The mirror image of a solution is a solution.** -/
theorem IsSolution.neg (h : IsSolution a bI bF β βF κ γ T0 x z y) :
    IsSolution a bI bF β βF κ γ T0 (fun t => -x t) (fun t => -z t) (fun t => -y t) where
  hx := fun t ht => by
    refine (h.hx t ht).neg.congr_deriv ?_
    have e : β * (κ * -x t - γ * -y t) = -(β * (κ * x t - γ * y t)) := by ring
    show -(bI * (Real.tanh (β * (κ * x t - γ * y t)) - x t))
      = bI * (Real.tanh (β * (κ * -x t - γ * -y t)) - -x t)
    rw [e, Real.tanh_neg]; ring
  hz := fun t ht => (h.hz t ht).neg.congr_deriv (by ring)
  hy := fun t ht => by
    refine (h.hy t ht).neg.congr_deriv ?_
    have e : βF * -z t = -(βF * z t) := by ring
    show -(bF * (Real.tanh (βF * z t) - y t)) = bF * (Real.tanh (βF * -z t) - -y t)
    rw [e, Real.tanh_neg]; ring

/-- **The box is invariant.** A solution that is in the box `[-1, 1]³` at some time stays in it. -/
theorem box_invariant (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF)
    (h : IsSolution a bI bF β βF κ γ T0 x z y) {t0 : ℝ} (ht0 : T0 < t0)
    (hx0 : |x t0| ≤ 1) (hz0 : |z t0| ≤ 1) (hy0 : |y t0| ≤ 1) :
    ∀ t, t0 ≤ t → |x t| ≤ 1 ∧ |z t| ≤ 1 ∧ |y t| ≤ 1 := by
  have hxu : ∀ t, t0 ≤ t → x t ≤ 1 :=
    lag_stays_le hbI ht0 h.hx (fun t _ => (Real.tanh_lt_one _).le) (abs_le.mp hx0).2
  have hxl : ∀ t, t0 ≤ t → -1 ≤ x t :=
    lag_stays_ge hbI ht0 h.hx (fun t _ => (Real.neg_one_lt_tanh _).le) (abs_le.mp hx0).1
  have hzu : ∀ t, t0 ≤ t → z t ≤ 1 := lag_stays_le ha ht0 h.hz hxu (abs_le.mp hz0).2
  have hzl : ∀ t, t0 ≤ t → -1 ≤ z t := lag_stays_ge ha ht0 h.hz hxl (abs_le.mp hz0).1
  have hyu : ∀ t, t0 ≤ t → y t ≤ 1 :=
    lag_stays_le hbF ht0 h.hy (fun t _ => (Real.tanh_lt_one _).le) (abs_le.mp hy0).2
  have hyl : ∀ t, t0 ≤ t → -1 ≤ y t :=
    lag_stays_ge hbF ht0 h.hy (fun t _ => (Real.neg_one_lt_tanh _).le) (abs_le.mp hy0).1
  intro t ht
  exact ⟨abs_le.mpr ⟨hxl t ht, hxu t ht⟩, abs_le.mpr ⟨hzl t ht, hzu t ht⟩,
    abs_le.mpr ⟨hyl t ht, hyu t ht⟩⟩

/-- **Every solution ends up strictly inside the box**, from any start: there is a `c < 1` with
`|x|, |z|, |y| ≤ c` from some time on. -/
theorem eventually_inside_box (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β) (hβF : 0 < βF)
    (hκ : 0 < κ) (hγ : 0 < γ) (h : IsSolution a bI bF β βF κ γ T0 x z y) :
    ∃ c, c < 1 ∧ ∀ᶠ t in atTop, |x t| ≤ c ∧ |z t| ≤ c ∧ |y t| ≤ c := by
  -- first, crude bounds: |x|, |y| ≤ 2 eventually
  have hx2 := lag_upper hbI h.hx (M := 1)
    (Filter.Eventually.of_forall fun t => (Real.tanh_lt_one _).le) one_pos
  have hx2' := lag_lower hbI h.hx (m := -1)
    (Filter.Eventually.of_forall fun t => (Real.neg_one_lt_tanh _).le) one_pos
  have hy2 := lag_upper hbF h.hy (M := 1)
    (Filter.Eventually.of_forall fun t => (Real.tanh_lt_one _).le) one_pos
  have hy2' := lag_lower hbF h.hy (m := -1)
    (Filter.Eventually.of_forall fun t => (Real.neg_one_lt_tanh _).le) one_pos
  -- so the insiders' input is eventually at most τ = tanh U < 1 in size
  set U : ℝ := β * (2 * κ + 2 * γ) with hU
  set τ : ℝ := Real.tanh U with hτ
  have hτ1 : τ < 1 := Real.tanh_lt_one U
  have hτ0 : 0 ≤ τ := by
    have : (0 : ℝ) ≤ U := by rw [hU]; positivity
    have := tanh_strictMono.monotone this
    rwa [Real.tanh_zero] at this
  have hin_up : ∀ᶠ t in atTop, Real.tanh (β * (κ * x t - γ * y t)) ≤ τ := by
    filter_upwards [hx2, hy2'] with t h1 h2
    apply tanh_strictMono.monotone
    rw [hU]
    have e1 : κ * x t ≤ κ * 2 := mul_le_mul_of_nonneg_left (by linarith) hκ.le
    have e2 : γ * (-2) ≤ γ * y t := mul_le_mul_of_nonneg_left (by linarith) hγ.le
    have e3 : κ * x t - γ * y t ≤ 2 * κ + 2 * γ := by linarith
    exact mul_le_mul_of_nonneg_left e3 hβ.le
  have hin_lo : ∀ᶠ t in atTop, -τ ≤ Real.tanh (β * (κ * x t - γ * y t)) := by
    filter_upwards [hx2', hy2] with t h1 h2
    have hm : Real.tanh (-U) ≤ Real.tanh (β * (κ * x t - γ * y t)) := by
      apply tanh_strictMono.monotone
      rw [hU]
      have e1 : κ * (-2) ≤ κ * x t := mul_le_mul_of_nonneg_left (by linarith) hκ.le
      have e2 : γ * y t ≤ γ * 2 := mul_le_mul_of_nonneg_left (by linarith) hγ.le
      have e3 : -(2 * κ + 2 * γ) ≤ κ * x t - γ * y t := by linarith
      have := mul_le_mul_of_nonneg_left e3 hβ.le
      linarith
    rw [Real.tanh_neg] at hm
    exact hm
  -- insiders
  set c1 : ℝ := (1 + τ) / 2 with hc1
  have hc1lt : c1 < 1 := by rw [hc1]; linarith
  have hc1τ : τ + (1 - τ) / 2 = c1 := by rw [hc1]; ring
  have hxc := lag_upper hbI h.hx hin_up (ε := (1 - τ) / 2) (by linarith)
  have hxc' := lag_lower hbI h.hx hin_lo (ε := (1 - τ) / 2) (by linarith)
  -- the followers' belief
  set c2 : ℝ := (1 + c1) / 2 with hc2
  have hc2lt : c2 < 1 := by rw [hc2]; linarith
  have hc12 : c1 ≤ c2 := by rw [hc2]; linarith
  have hzc := lag_upper ha h.hz (M := c1) (hxc.mono fun t ht => by linarith) (ε := (1 - c1) / 2)
    (by linarith)
  have hzc' := lag_lower ha h.hz (m := -c1) (hxc'.mono fun t ht => by linarith) (ε := (1 - c1) / 2)
    (by linarith)
  -- the followers
  set σ : ℝ := Real.tanh βF with hσ
  have hσ1 : σ < 1 := Real.tanh_lt_one βF
  have hy_up : ∀ᶠ t in atTop, Real.tanh (βF * z t) ≤ σ := hzc.mono fun t ht => by
    apply tanh_strictMono.monotone
    have : z t ≤ 1 := by linarith [hc1lt]
    nlinarith
  have hy_lo : ∀ᶠ t in atTop, -σ ≤ Real.tanh (βF * z t) := hzc'.mono fun t ht => by
    have hm : Real.tanh (-βF) ≤ Real.tanh (βF * z t) := by
      apply tanh_strictMono.monotone
      have : -1 ≤ z t := by linarith [hc1lt]
      nlinarith
    rw [Real.tanh_neg] at hm
    exact hm
  set c3 : ℝ := (1 + σ) / 2 with hc3
  have hc3lt : c3 < 1 := by rw [hc3]; linarith
  have hyc := lag_upper hbF h.hy hy_up (ε := (1 - σ) / 2) (by linarith)
  have hyc' := lag_lower hbF h.hy hy_lo (ε := (1 - σ) / 2) (by linarith)
  refine ⟨max c2 c3, max_lt hc2lt hc3lt, ?_⟩
  filter_upwards [hxc, hxc', hzc, hzc', hyc, hyc'] with t h1 h2 h3 h4 h5 h6
  have m2 : c2 ≤ max c2 c3 := le_max_left _ _
  have m3 : c3 ≤ max c2 c3 := le_max_right _ _
  refine ⟨abs_le.mpr ⟨?_, ?_⟩, abs_le.mpr ⟨?_, ?_⟩, abs_le.mpr ⟨?_, ?_⟩⟩
  · linarith [hc1, hc2, hc12]
  · linarith [hc1, hc2, hc12]
  · linarith [hc1, hc2]
  · linarith [hc1, hc2]
  · linarith [hc3]
  · linarith [hc3]

end Box

/-! ## A solution that stays on the excluded side tends to the resting point -/

/-- A bound on the derivative bounds the change. -/
theorem change_le_of_deriv_le {f f' : ℝ → ℝ} {T0 C : ℝ} (hf : ∀ t, T0 < t → HasDerivAt f (f' t) t)
    (hb : ∀ t, T0 < t → f' t ≤ C) {s t : ℝ} (hs : T0 < s) (hst : s ≤ t) : f t - f s ≤ C * (t - s) := by
  have hg : ∀ u, T0 < u → HasDerivAt (fun u => C * u - f u) (C - f' u) u := fun u hu =>
    (hasDerivAt_const_mul C).fun_sub (hf u hu)
  have hmono : MonotoneOn (fun u => C * u - f u) (Icc s t) := by
    apply monotoneOn_of_deriv_nonneg (convex_Icc s t)
    · exact fun u hu => (hg u (lt_of_lt_of_le hs hu.1)).continuousAt.continuousWithinAt
    · exact fun u hu =>
        (hg u (lt_of_lt_of_le hs (interior_subset hu).1)).differentiableAt.differentiableWithinAt
    · intro u hu
      have hu' := interior_subset hu
      rw [(hg u (lt_of_lt_of_le hs hu'.1)).deriv]
      linarith [hb u (lt_of_lt_of_le hs hu'.1)]
  have h1 : C * s - f s ≤ C * t - f t := hmono (left_mem_Icc.mpr hst) (right_mem_Icc.mpr hst) hst
  linarith

/-- The same in absolute value. -/
theorem abs_change_le {f f' : ℝ → ℝ} {T0 C : ℝ} (hf : ∀ t, T0 < t → HasDerivAt f (f' t) t)
    (hb : ∀ t, T0 < t → |f' t| ≤ C) {s t : ℝ} (hs : T0 < s) (hst : s ≤ t) :
    |f t - f s| ≤ C * (t - s) := by
  have h1 := change_le_of_deriv_le hf (fun u hu => (abs_le.mp (hb u hu)).2) hs hst
  have hf' : ∀ t, T0 < t → HasDerivAt (fun u => -f u) (-f' t) t := fun t ht => (hf t ht).neg
  have h2 : -f t - -f s ≤ C * (t - s) :=
    change_le_of_deriv_le hf' (fun u hu => by linarith [(abs_le.mp (hb u hu)).1]) hs hst
  rw [abs_le]
  constructor <;> linarith

/-- **Barbalat's lemma**, in the form needed: if `f` converges and its derivative `g` changes at a bounded
rate, then `g` tends to zero. -/
theorem barbalat {f g : ℝ → ℝ} {T0 K L : ℝ} (hK : 0 < K) (hf : ∀ t, T0 < t → HasDerivAt f (g t) t)
    (hg : ∀ s t, T0 < s → s ≤ t → |g t - g s| ≤ K * (t - s)) (hlim : Tendsto f atTop (𝓝 L)) :
    Tendsto g atTop (𝓝 0) := by
  rw [Metric.tendsto_atTop] at hlim ⊢
  intro ε hε
  set δ : ℝ := ε / (2 * K) with hδ
  have hδ0 : 0 < δ := by positivity
  have hKδ : K * δ = ε / 2 := by rw [hδ]; field_simp
  obtain ⟨T1, hT1⟩ := hlim (ε * δ / 8) (by positivity)
  refine ⟨max T1 (T0 + 1), fun t ht => ?_⟩
  have htT1 : T1 ≤ t := le_trans (le_max_left _ _) ht
  have htT0 : T0 < t := lt_of_lt_of_le (by linarith) (le_trans (le_max_right T1 (T0 + 1)) ht)
  -- f changes by less than ε δ / 4 between t and t + δ
  have hf1 := hT1 t htT1
  have hf2 := hT1 (t + δ) (by linarith)
  rw [Real.dist_eq] at hf1 hf2
  have hfchange : |f (t + δ) - f t| < ε * δ / 4 := by
    have := abs_sub_lt_iff.mp hf1
    have := abs_sub_lt_iff.mp hf2
    rw [abs_lt]
    constructor <;> linarith
  rw [Real.dist_eq, sub_zero]
  by_contra hc
  have hc' : ε ≤ |g t| := not_lt.mp hc
  -- on [t, t + δ], g stays within ε / 2 of g t
  have hnear : ∀ u, t ≤ u → u ≤ t + δ → |g u - g t| ≤ ε / 2 := fun u hu1 hu2 => by
    have h1 := hg t u htT0 hu1
    have h2 : K * (u - t) ≤ K * δ := mul_le_mul_of_nonneg_left (by linarith) hK.le
    linarith
  rcases le_abs'.mp hc' with hneg | hpos
  · -- g t ≤ -ε: then g ≤ -ε/2 on the interval and f falls by at least ε δ / 2
    have hfneg : ∀ u, T0 < u → HasDerivAt (fun u => -f u) (-g u) u := fun u hu => (hf u hu).neg
    have hbound : ∀ u, t ≤ u → u ≤ t + δ → ε / 2 ≤ -g u := fun u hu1 hu2 => by
      have := (abs_le.mp (hnear u hu1 hu2)).2
      linarith
    have hg2 : ∀ u, T0 < u → HasDerivAt (fun u => -f u - ε / 2 * u) (-g u - ε / 2) u := fun u hu =>
      (hfneg u hu).fun_sub (hasDerivAt_const_mul (ε / 2))
    have hmono : MonotoneOn (fun u => -f u - ε / 2 * u) (Icc t (t + δ)) := by
      apply monotoneOn_of_deriv_nonneg (convex_Icc t (t + δ))
      · exact fun u hu => (hg2 u (lt_of_lt_of_le htT0 hu.1)).continuousAt.continuousWithinAt
      · exact fun u hu =>
          (hg2 u (lt_of_lt_of_le htT0 (interior_subset hu).1)).differentiableAt.differentiableWithinAt
      · intro u hu
        have hu' := interior_subset hu
        rw [(hg2 u (lt_of_lt_of_le htT0 hu'.1)).deriv]
        linarith [hbound u hu'.1 hu'.2]
    have hm : -f t - ε / 2 * t ≤ -f (t + δ) - ε / 2 * (t + δ) :=
      hmono (left_mem_Icc.mpr (by linarith)) (right_mem_Icc.mpr (by linarith)) (by linarith)
    have habs := (abs_lt.mp hfchange).1
    nlinarith
  · have hbound : ∀ u, t ≤ u → u ≤ t + δ → ε / 2 ≤ g u := fun u hu1 hu2 => by
      have := (abs_le.mp (hnear u hu1 hu2)).1
      linarith
    have hg2 : ∀ u, T0 < u → HasDerivAt (fun u => f u - ε / 2 * u) (g u - ε / 2) u := fun u hu =>
      (hf u hu).fun_sub (hasDerivAt_const_mul (ε / 2))
    have hmono : MonotoneOn (fun u => f u - ε / 2 * u) (Icc t (t + δ)) := by
      apply monotoneOn_of_deriv_nonneg (convex_Icc t (t + δ))
      · exact fun u hu => (hg2 u (lt_of_lt_of_le htT0 hu.1)).continuousAt.continuousWithinAt
      · exact fun u hu =>
          (hg2 u (lt_of_lt_of_le htT0 (interior_subset hu).1)).differentiableAt.differentiableWithinAt
      · intro u hu
        have hu' := interior_subset hu
        rw [(hg2 u (lt_of_lt_of_le htT0 hu'.1)).deriv]
        linarith [hbound u hu'.1 hu'.2]
    have hm : f t - ε / 2 * t ≤ f (t + δ) - ε / 2 * (t + δ) :=
      hmono (left_mem_Icc.mpr (by linarith)) (right_mem_Icc.mpr (by linarith)) (by linarith)
    have habs := (abs_lt.mp hfchange).2
    nlinarith

section Trapped

variable {a bI bF β βF κ γ T0 : ℝ} {x z y : ℝ → ℝ}

/-- **The trapped case.** Take a solution in the box. If insiders and the followers' belief are never
strictly on the same side (`x z ≤ 0` at all times), the solution tends to the resting point. -/
theorem trapped_tends_to_rest (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (hβF : 0 < βF)
    (h : IsSolution a bI bF β βF κ γ T0 x z y)
    (hbox : ∀ t, T0 < t → |x t| ≤ 1 ∧ |z t| ≤ 1 ∧ |y t| ≤ 1)
    (htrap : ∀ t, T0 < t → x t * z t ≤ 0) :
    Tendsto x atTop (𝓝 0) ∧ Tendsto z atTop (𝓝 0) ∧ Tendsto y atTop (𝓝 0) := by
  -- (a) z tends to zero: z² e^{2at} does not increase
  set t1 : ℝ := T0 + 1 with ht1
  have ht1T : T0 < t1 := by rw [ht1]; linarith
  have hV : ∀ t, T0 < t → HasDerivAt (fun s => z s * z s * Real.exp (2 * a * s))
      (Real.exp (2 * a * t) * (2 * a * (x t * z t))) t := by
    intro t ht
    have h1 : HasDerivAt (fun s => z s * z s)
        (a * (x t - z t) * z t + z t * (a * (x t - z t))) t := (h.hz t ht).mul (h.hz t ht)
    have h2 : HasDerivAt (fun s => Real.exp (2 * a * s)) (Real.exp (2 * a * t) * (2 * a)) t :=
      (hasDerivAt_const_mul (2 * a)).exp
    exact (h1.mul h2).congr_deriv (by ring)
  have hVmono : AntitoneOn (fun s => z s * z s * Real.exp (2 * a * s)) (Ici t1) := by
    apply antitoneOn_of_deriv_nonpos (convex_Ici t1)
    · exact fun t ht => (hV t (lt_of_lt_of_le ht1T ht)).continuousAt.continuousWithinAt
    · exact fun t ht =>
        (hV t (lt_of_lt_of_le ht1T (interior_subset ht))).differentiableAt.differentiableWithinAt
    · intro t ht
      rw [interior_Ici] at ht
      have htT : T0 < t := lt_trans ht1T ht
      rw [(hV t htT).deriv]
      have : 2 * a * (x t * z t) ≤ 0 := by
        have := htrap t htT
        nlinarith
      exact mul_nonpos_of_nonneg_of_nonpos (Real.exp_pos _).le this
  have hzsq : ∀ t, t1 ≤ t → z t * z t * (1 + 2 * a * (t - t1)) ≤ 1 := by
    intro t ht
    have hle : z t * z t * Real.exp (2 * a * t) ≤ z t1 * z t1 * Real.exp (2 * a * t1) :=
      hVmono (mem_Ici.mpr le_rfl) (mem_Ici.mpr ht) ht
    have hE1 : 0 < Real.exp (2 * a * t1) := Real.exp_pos _
    have hexp : Real.exp (2 * a * t1) * (1 + 2 * a * (t - t1)) ≤ Real.exp (2 * a * t) := by
      have e : Real.exp (2 * a * t) = Real.exp (2 * a * t1) * Real.exp (2 * a * (t - t1)) := by
        rw [← Real.exp_add]; congr 1; ring
      rw [e]
      exact mul_le_mul_of_nonneg_left (by linarith [Real.add_one_le_exp (2 * a * (t - t1))]) hE1.le
    have hz1 : z t1 * z t1 ≤ 1 := by
      have := (hbox t1 ht1T).2.1
      have h' : |z t1| * |z t1| ≤ 1 * 1 := mul_le_mul this this (abs_nonneg _) (by norm_num)
      rw [abs_mul_abs_self] at h'
      linarith
    have hzz : 0 ≤ z t * z t := mul_self_nonneg _
    have h3 : z t * z t * (Real.exp (2 * a * t1) * (1 + 2 * a * (t - t1)))
        ≤ z t * z t * Real.exp (2 * a * t) := mul_le_mul_of_nonneg_left hexp hzz
    have h4 : z t1 * z t1 * Real.exp (2 * a * t1) ≤ 1 * Real.exp (2 * a * t1) :=
      mul_le_mul_of_nonneg_right hz1 hE1.le
    have h5 : z t * z t * (1 + 2 * a * (t - t1)) * Real.exp (2 * a * t1) ≤ 1 * Real.exp (2 * a * t1) := by
      have e : z t * z t * (1 + 2 * a * (t - t1)) * Real.exp (2 * a * t1)
          = z t * z t * (Real.exp (2 * a * t1) * (1 + 2 * a * (t - t1))) := by ring
      rw [e]; linarith
    exact le_of_mul_le_mul_right h5 hE1
  have hz : Tendsto z atTop (𝓝 0) := by
    rw [Metric.tendsto_atTop]
    intro ε hε
    refine ⟨t1 + 1 / (a * ε ^ 2), fun t ht => ?_⟩
    have hpos : 0 < 1 / (a * ε ^ 2) := by positivity
    have ht1' : t1 ≤ t := by linarith
    have hbig : 1 / ε ^ 2 ≤ a * (t - t1) := by
      have h1 : 1 / (a * ε ^ 2) ≤ t - t1 := by linarith
      have h2 := mul_le_mul_of_nonneg_left h1 ha.le
      have e : a * (1 / (a * ε ^ 2)) = 1 / ε ^ 2 := by field_simp
      linarith
    have hsq := hzsq t ht1'
    rw [Real.dist_eq, sub_zero]
    by_contra hc
    have hc' : ε ≤ |z t| := not_lt.mp hc
    have h3 : ε * ε ≤ |z t| * |z t| := mul_le_mul hc' hc' hε.le (abs_nonneg _)
    rw [abs_mul_abs_self] at h3
    have h4 : ε * ε * (1 + 2 * a * (t - t1)) ≤ z t * z t * (1 + 2 * a * (t - t1)) :=
      mul_le_mul_of_nonneg_right h3 (by nlinarith [mul_nonneg ha.le (sub_nonneg.mpr ht1')])
    have h5 : ε ^ 2 * (1 / ε ^ 2) = 1 := by field_simp
    have h6 : ε ^ 2 * (1 / ε ^ 2) ≤ ε ^ 2 * (a * (t - t1)) :=
      mul_le_mul_of_nonneg_left hbig (by positivity)
    nlinarith [sq_nonneg ε, mul_pos hε hε]
  -- (b) y follows tanh(βF z), which tends to zero
  have hinput : Tendsto (fun t => Real.tanh (βF * z t)) atTop (𝓝 0) := by
    rw [Metric.tendsto_atTop] at hz ⊢
    intro ε hε
    obtain ⟨T, hT⟩ := hz (ε / (2 * βF)) (by positivity)
    refine ⟨T, fun t ht => ?_⟩
    have h1 := hT t ht
    rw [Real.dist_eq, sub_zero] at h1 ⊢
    have h2 := abs_tanh_le (βF * z t)
    rw [abs_mul, abs_of_pos hβF] at h2
    have h3 : 2 * (βF * |z t|) < 2 * (βF * (ε / (2 * βF))) := by
      have := mul_lt_mul_of_pos_left h1 hβF
      linarith
    have e : 2 * (βF * (ε / (2 * βF))) = ε := by field_simp
    linarith
  have hy : Tendsto y atTop (𝓝 0) := lag_tendsto_zero hbF h.hy hinput
  -- (c) z converges and its derivative a (x - z) changes at a bounded rate, so the derivative tends to zero
  have hxd : ∀ t, T0 < t → |bI * (Real.tanh (β * (κ * x t - γ * y t)) - x t)| ≤ 2 * bI := fun t ht => by
    rw [abs_mul, abs_of_pos hbI]
    have h1 := (abs_tanh_lt_one (β * (κ * x t - γ * y t))).le
    have h2 := (hbox t ht).1
    have h3 : |Real.tanh (β * (κ * x t - γ * y t)) - x t| ≤ 2 := by
      calc |Real.tanh (β * (κ * x t - γ * y t)) - x t|
          ≤ |Real.tanh (β * (κ * x t - γ * y t))| + |x t| := abs_sub _ _
        _ ≤ 2 := by linarith
    nlinarith
  have hzd : ∀ t, T0 < t → |a * (x t - z t)| ≤ 2 * a := fun t ht => by
    rw [abs_mul, abs_of_pos ha]
    have h3 : |x t - z t| ≤ 2 := by
      calc |x t - z t| ≤ |x t| + |z t| := abs_sub _ _
        _ ≤ 2 := by linarith [(hbox t ht).1, (hbox t ht).2.1]
    nlinarith
  have hglip : ∀ s t, T0 < s → s ≤ t →
      |a * (x t - z t) - a * (x s - z s)| ≤ (a * (2 * bI + 2 * a)) * (t - s) := by
    intro s t hs hst
    have h1 := abs_change_le h.hx hxd hs hst
    have h2 := abs_change_le h.hz hzd hs hst
    have e : a * (x t - z t) - a * (x s - z s) = a * ((x t - x s) - (z t - z s)) := by ring
    rw [e, abs_mul, abs_of_pos ha]
    have h3 : |(x t - x s) - (z t - z s)| ≤ |x t - x s| + |z t - z s| := abs_sub _ _
    have h4 : |(x t - x s) - (z t - z s)| ≤ (2 * bI + 2 * a) * (t - s) := by nlinarith
    have := mul_le_mul_of_nonneg_left h4 ha.le
    linarith
  have hg0 : Tendsto (fun t => a * (x t - z t)) atTop (𝓝 0) :=
    barbalat (by positivity) h.hz hglip hz
  have hx : Tendsto x atTop (𝓝 0) := by
    have h1 : Tendsto (fun t => a * (x t - z t) / a + z t) atTop (𝓝 (0 / a + 0)) :=
      (hg0.div_const a).add hz
    have e : (fun t => a * (x t - z t) / a + z t) = x := by
      funext t; field_simp; ring
    rw [e] at h1
    simpa using h1
  exact ⟨hx, hz, hy⟩

/-! ## What is taken from outside, and what follows from it -/

/-- A cycle: a solution for all times that repeats after a time `P > 0` and is not the resting point. -/
def IsCycle (a bI bF β βF κ γ P : ℝ) (p q r : ℝ → ℝ) : Prop :=
  0 < P ∧ (∀ T0, IsSolution a bI bF β βF κ γ T0 p q r) ∧
    Function.Periodic p P ∧ Function.Periodic q P ∧ Function.Periodic r P ∧
    ¬(p 0 = 0 ∧ q 0 = 0 ∧ r 0 = 0)

/-- The solution `(x, z, y)` approaches a cycle. -/
def ConvergesToCycle (a bI bF β βF κ γ : ℝ) (x z y : ℝ → ℝ) : Prop :=
  ∃ P p q r, IsCycle a bI bF β βF κ γ P p q r ∧
    ∀ ε > 0, ∀ᶠ t in atTop, ∃ s, |x t - p s| < ε ∧ |z t - q s| < ε ∧ |y t - r s| < ε

/-- **The statement taken from outside** (Theorem 1 of Katz, Giordano and Margaliot, applied to the chase
equations, whose conditions are checked above and in `Stability.lean`): a solution in the box that at some
moment has insiders and the followers' belief strictly on the same side approaches a cycle. This is a
definition, not a theorem: nothing in this file proves it. -/
def OutsideTheorem (a bI bF β βF κ γ : ℝ) : Prop :=
  ∀ (T0 : ℝ) (x z y : ℝ → ℝ), IsSolution a bI bF β βF κ γ T0 x z y →
    (∀ t, T0 < t → |x t| ≤ 1 ∧ |z t| ≤ 1 ∧ |y t| ≤ 1) →
    (∃ t, T0 < t ∧ 0 < x t * z t) → ConvergesToCycle a bI bF β βF κ γ x z y

/-- **Theorem 14 (ii), given the outside theorem.** Every solution in the box either tends to the resting
point or approaches a cycle. -/
theorem chase_dichotomy (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (hβF : 0 < βF)
    (hout : OutsideTheorem a bI bF β βF κ γ)
    (h : IsSolution a bI bF β βF κ γ T0 x z y)
    (hbox : ∀ t, T0 < t → |x t| ≤ 1 ∧ |z t| ≤ 1 ∧ |y t| ≤ 1) :
    (Tendsto x atTop (𝓝 0) ∧ Tendsto z atTop (𝓝 0) ∧ Tendsto y atTop (𝓝 0)) ∨
      ConvergesToCycle a bI bF β βF κ γ x z y := by
  by_cases hex : ∃ t, T0 < t ∧ 0 < x t * z t
  · exact Or.inr (hout T0 x z y h hbox hex)
  · refine Or.inl (trapped_tends_to_rest ha hbI hbF hβF h hbox fun t ht => ?_)
    by_contra hc
    exact hex ⟨t, ht, not_le.mp hc⟩

end Trapped

/-! ## Uniqueness: two solutions that agree at one moment agree at all moments -/

/-- `tanh` changes no faster than its argument. -/
theorem tanh_lipschitz (u v : ℝ) : |Real.tanh u - Real.tanh v| ≤ |u - v| := by
  have key : ∀ p q : ℝ, p ≤ q → |Real.tanh q - Real.tanh p| ≤ q - p := by
    intro p q hpq
    have hb : ∀ t, p - 1 < t → |1 - Real.tanh t ^ 2| ≤ 1 := fun t _ => by
      have h1 := one_sub_tanh_sq_pos t
      rw [abs_of_pos h1]
      nlinarith [sq_nonneg (Real.tanh t)]
    have := abs_change_le (T0 := p - 1) (fun t _ => hasDerivAt_tanh t) hb (by linarith) hpq
    linarith
  rcases le_total v u with h | h
  · rw [abs_of_nonneg (sub_nonneg.mpr h)]; exact key v u h
  · rw [abs_sub_comm, abs_sub_comm u v, abs_of_nonneg (sub_nonneg.mpr h)]; exact key u v h

/-- If `|E'| ≤ C E`, `E ≥ 0` and `E` vanishes at one moment, it vanishes at every moment. -/
theorem zero_of_abs_deriv_le {E E' : ℝ → ℝ} {C T0 t0 : ℝ} (hE : ∀ t, T0 < t → HasDerivAt E (E' t) t)
    (hle : ∀ t, T0 < t → |E' t| ≤ C * E t) (hnn : ∀ t, 0 ≤ E t) (ht0 : T0 < t0) (h0 : E t0 = 0) :
    ∀ t, T0 < t → E t = 0 := by
  have hg : ∀ t, T0 < t → HasDerivAt (fun s => E s * Real.exp (-C * s))
      (Real.exp (-C * t) * (E' t - C * E t)) t := by
    intro t ht
    have h2 : HasDerivAt (fun s => Real.exp (-C * s)) (Real.exp (-C * t) * (-C)) t :=
      (hasDerivAt_const_mul (-C)).exp
    exact ((hE t ht).mul h2).congr_deriv (by ring)
  have hk : ∀ t, T0 < t → HasDerivAt (fun s => E s * Real.exp (C * s))
      (Real.exp (C * t) * (E' t + C * E t)) t := by
    intro t ht
    have h2 : HasDerivAt (fun s => Real.exp (C * s)) (Real.exp (C * t) * C) t :=
      (hasDerivAt_const_mul C).exp
    exact ((hE t ht).mul h2).congr_deriv (by ring)
  intro t ht
  rcases le_total t0 t with hle' | hle'
  · -- forward
    have hmono : AntitoneOn (fun s => E s * Real.exp (-C * s)) (Ici t0) := by
      apply antitoneOn_of_deriv_nonpos (convex_Ici t0)
      · exact fun u hu => (hg u (lt_of_lt_of_le ht0 hu)).continuousAt.continuousWithinAt
      · exact fun u hu =>
          (hg u (lt_of_lt_of_le ht0 (interior_subset hu))).differentiableAt.differentiableWithinAt
      · intro u hu
        rw [interior_Ici] at hu
        have huT : T0 < u := lt_trans ht0 hu
        rw [(hg u huT).deriv]
        have := (abs_le.mp (hle u huT)).2
        exact mul_nonpos_of_nonneg_of_nonpos (Real.exp_pos _).le (by linarith)
    have h : E t * Real.exp (-C * t) ≤ E t0 * Real.exp (-C * t0) :=
      hmono (mem_Ici.mpr le_rfl) (mem_Ici.mpr hle') hle'
    rw [h0, zero_mul] at h
    have hpos : 0 < Real.exp (-C * t) := Real.exp_pos _
    have : E t ≤ 0 := by
      by_contra hc
      have := mul_pos (not_le.mp hc) hpos
      linarith
    linarith [hnn t]
  · -- backward
    have hmono : MonotoneOn (fun s => E s * Real.exp (C * s)) (Icc t t0) := by
      apply monotoneOn_of_deriv_nonneg (convex_Icc t t0)
      · exact fun u hu => (hk u (lt_of_lt_of_le ht hu.1)).continuousAt.continuousWithinAt
      · exact fun u hu =>
          (hk u (lt_of_lt_of_le ht (interior_subset hu).1)).differentiableAt.differentiableWithinAt
      · intro u hu
        have huT : T0 < u := lt_of_lt_of_le ht (interior_subset hu).1
        rw [(hk u huT).deriv]
        have := (abs_le.mp (hle u huT)).1
        exact mul_nonneg (Real.exp_pos _).le (by linarith)
    have h : E t * Real.exp (C * t) ≤ E t0 * Real.exp (C * t0) :=
      hmono (left_mem_Icc.mpr hle') (right_mem_Icc.mpr hle') hle'
    rw [h0, zero_mul] at h
    have hpos : 0 < Real.exp (C * t) := Real.exp_pos _
    have : E t ≤ 0 := by
      by_contra hc
      have := mul_pos (not_le.mp hc) hpos
      linarith
    linarith [hnn t]

section Unique

variable {a bI bF β βF κ γ T0 : ℝ} {x₁ z₁ y₁ x₂ z₂ y₂ : ℝ → ℝ}

set_option maxHeartbeats 1000000 in
/-- **Solutions are unique.** Two solutions of the chase equations that agree at one moment agree at every
moment, earlier and later. -/
theorem solution_unique (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β) (hβF : 0 < βF)
    (hκ : 0 < κ) (hγ : 0 < γ)
    (h₁ : IsSolution a bI bF β βF κ γ T0 x₁ z₁ y₁) (h₂ : IsSolution a bI bF β βF κ γ T0 x₂ z₂ y₂)
    {t0 : ℝ} (ht0 : T0 < t0) (hx0 : x₁ t0 = x₂ t0) (hz0 : z₁ t0 = z₂ t0) (hy0 : y₁ t0 = y₂ t0) :
    ∀ t, T0 < t → x₁ t = x₂ t ∧ z₁ t = z₂ t ∧ y₁ t = y₂ t := by
  set C : ℝ := 2 * (bI * β * κ) + bI * β * γ + 2 * bI + 3 * a + bF * βF + 2 * bF with hC
  have hEd : ∀ t, T0 < t → HasDerivAt
      (fun s => (x₁ s - x₂ s) * (x₁ s - x₂ s) + (z₁ s - z₂ s) * (z₁ s - z₂ s)
        + (y₁ s - y₂ s) * (y₁ s - y₂ s))
      (2 * (x₁ t - x₂ t) * (bI * ((Real.tanh (β * (κ * x₁ t - γ * y₁ t))
            - Real.tanh (β * (κ * x₂ t - γ * y₂ t))) - (x₁ t - x₂ t)))
        + 2 * (z₁ t - z₂ t) * (a * ((x₁ t - x₂ t) - (z₁ t - z₂ t)))
        + 2 * (y₁ t - y₂ t) * (bF * ((Real.tanh (βF * z₁ t) - Real.tanh (βF * z₂ t))
            - (y₁ t - y₂ t)))) t := by
    intro t ht
    have dx := (h₁.hx t ht).fun_sub (h₂.hx t ht)
    have dz := (h₁.hz t ht).fun_sub (h₂.hz t ht)
    have dy := (h₁.hy t ht).fun_sub (h₂.hy t ht)
    exact (((dx.mul dx).add (dz.mul dz)).add (dy.mul dy)).congr_deriv (by ring)
  have hbound : ∀ t, T0 < t →
      |2 * (x₁ t - x₂ t) * (bI * ((Real.tanh (β * (κ * x₁ t - γ * y₁ t))
            - Real.tanh (β * (κ * x₂ t - γ * y₂ t))) - (x₁ t - x₂ t)))
        + 2 * (z₁ t - z₂ t) * (a * ((x₁ t - x₂ t) - (z₁ t - z₂ t)))
        + 2 * (y₁ t - y₂ t) * (bF * ((Real.tanh (βF * z₁ t) - Real.tanh (βF * z₂ t))
            - (y₁ t - y₂ t)))|
      ≤ C * ((x₁ t - x₂ t) * (x₁ t - x₂ t) + (z₁ t - z₂ t) * (z₁ t - z₂ t)
        + (y₁ t - y₂ t) * (y₁ t - y₂ t)) := by
    intro t _
    set X := x₁ t - x₂ t
    set Z := z₁ t - z₂ t
    set Y := y₁ t - y₂ t
    set S := Real.tanh (β * (κ * x₁ t - γ * y₁ t)) - Real.tanh (β * (κ * x₂ t - γ * y₂ t))
    set W := Real.tanh (βF * z₁ t) - Real.tanh (βF * z₂ t)
    have hS : |S| ≤ β * (κ * |X| + γ * |Y|) := by
      have h1 := tanh_lipschitz (β * (κ * x₁ t - γ * y₁ t)) (β * (κ * x₂ t - γ * y₂ t))
      have e : β * (κ * x₁ t - γ * y₁ t) - β * (κ * x₂ t - γ * y₂ t) = β * (κ * X - γ * Y) := by ring
      rw [e, abs_mul, abs_of_pos hβ] at h1
      have h2 : |κ * X - γ * Y| ≤ κ * |X| + γ * |Y| := by
        calc |κ * X - γ * Y| ≤ |κ * X| + |γ * Y| := abs_sub _ _
          _ = κ * |X| + γ * |Y| := by rw [abs_mul, abs_mul, abs_of_pos hκ, abs_of_pos hγ]
      exact le_trans h1 (mul_le_mul_of_nonneg_left h2 hβ.le)
    have hW : |W| ≤ βF * |Z| := by
      have h1 := tanh_lipschitz (βF * z₁ t) (βF * z₂ t)
      have e : βF * z₁ t - βF * z₂ t = βF * Z := by ring
      rw [e, abs_mul, abs_of_pos hβF] at h1
      exact h1
    have p1 : |X * S| ≤ |X| * (β * (κ * |X| + γ * |Y|)) := by
      rw [abs_mul]; exact mul_le_mul_of_nonneg_left hS (abs_nonneg _)
    have p2 : |Y * W| ≤ |Y| * (βF * |Z|) := by
      rw [abs_mul]; exact mul_le_mul_of_nonneg_left hW (abs_nonneg _)
    have sx : |X| * |X| = X * X := abs_mul_abs_self X
    have sy : |Y| * |Y| = Y * Y := abs_mul_abs_self Y
    have sz : |Z| * |Z| = Z * Z := abs_mul_abs_self Z
    have q1 : 2 * (|X| * |Y|) ≤ X * X + Y * Y := by
      have h := sq_nonneg (|X| - |Y|)
      have e : (|X| - |Y|) ^ 2 = |X| * |X| - 2 * (|X| * |Y|) + |Y| * |Y| := by ring
      rw [e, sx, sy] at h; linarith
    have q2 : 2 * (|Y| * |Z|) ≤ Y * Y + Z * Z := by
      have h := sq_nonneg (|Y| - |Z|)
      have e : (|Y| - |Z|) ^ 2 = |Y| * |Y| - 2 * (|Y| * |Z|) + |Z| * |Z| := by ring
      rw [e, sy, sz] at h; linarith
    have q3 : 2 * (Z * X) ≤ Z * Z + X * X := by
      have h := sq_nonneg (Z - X)
      have e : (Z - X) ^ 2 = Z * Z - 2 * (Z * X) + X * X := by ring
      rw [e] at h; linarith
    have q3' : -(2 * (Z * X)) ≤ Z * Z + X * X := by
      have h := sq_nonneg (Z + X)
      have e : (Z + X) ^ 2 = Z * Z + 2 * (Z * X) + X * X := by ring
      rw [e] at h; linarith
    have hXX := mul_self_nonneg X
    have hYY := mul_self_nonneg Y
    have hZZ := mul_self_nonneg Z
    -- |2 bI X S| ≤ 2 (bI β κ) X² + (bI β γ)(X² + Y²)
    have r1 : 2 * bI * |X * S| ≤ 2 * (bI * β * κ) * (X * X) + (bI * β * γ) * (X * X + Y * Y) := by
      have e2 : |X| * (β * (κ * |X| + γ * |Y|)) = β * κ * (|X| * |X|) + β * γ * (|X| * |Y|) := by ring
      rw [e2, sx] at p1
      have h3 : 2 * bI * |X * S| ≤ 2 * bI * (β * κ * (X * X) + β * γ * (|X| * |Y|)) :=
        mul_le_mul_of_nonneg_left p1 (by positivity)
      have h4 : (bI * β * γ) * (2 * (|X| * |Y|)) ≤ (bI * β * γ) * (X * X + Y * Y) :=
        mul_le_mul_of_nonneg_left q1 (by positivity)
      have e3 : (bI * β * γ) * (2 * (|X| * |Y|)) = 2 * bI * (β * γ * (|X| * |Y|)) := by ring
      have e4 : 2 * bI * (β * κ * (X * X) + β * γ * (|X| * |Y|))
          = 2 * (bI * β * κ) * (X * X) + 2 * bI * (β * γ * (|X| * |Y|)) := by ring
      linarith
    have r3 : 2 * bF * |Y * W| ≤ (bF * βF) * (Y * Y + Z * Z) := by
      have h3 : 2 * bF * |Y * W| ≤ 2 * bF * (|Y| * (βF * |Z|)) :=
        mul_le_mul_of_nonneg_left p2 (by positivity)
      have h4 : (bF * βF) * (2 * (|Y| * |Z|)) ≤ (bF * βF) * (Y * Y + Z * Z) :=
        mul_le_mul_of_nonneg_left q2 (by positivity)
      have e3 : (bF * βF) * (2 * (|Y| * |Z|)) = 2 * bF * (|Y| * (βF * |Z|)) := by ring
      linarith
    have r2 : a * (2 * (Z * X)) ≤ a * (Z * Z + X * X) := mul_le_mul_of_nonneg_left q3 ha.le
    have r2' : a * (-(2 * (Z * X))) ≤ a * (Z * Z + X * X) := mul_le_mul_of_nonneg_left q3' ha.le
    have hXS1 := le_abs_self (X * S)
    have hXS2 := neg_abs_le (X * S)
    have hYW1 := le_abs_self (Y * W)
    have hYW2 := neg_abs_le (Y * W)
    have m1 : 2 * bI * (X * S) ≤ 2 * bI * |X * S| := mul_le_mul_of_nonneg_left hXS1 (by positivity)
    have m1' : 2 * bI * (-|X * S|) ≤ 2 * bI * (X * S) := mul_le_mul_of_nonneg_left hXS2 (by positivity)
    have m3 : 2 * bF * (Y * W) ≤ 2 * bF * |Y * W| := mul_le_mul_of_nonneg_left hYW1 (by positivity)
    have m3' : 2 * bF * (-|Y * W|) ≤ 2 * bF * (Y * W) := mul_le_mul_of_nonneg_left hYW2 (by positivity)
    have eD : 2 * X * (bI * (S - X)) + 2 * Z * (a * (X - Z)) + 2 * Y * (bF * (W - Y))
        = 2 * bI * (X * S) - 2 * bI * (X * X) + a * (2 * (Z * X)) - 2 * a * (Z * Z)
          + 2 * bF * (Y * W) - 2 * bF * (Y * Y) := by ring
    have eC : C * (X * X + Z * Z + Y * Y)
        = 2 * (bI * β * κ) * (X * X) + (bI * β * γ) * (X * X + Y * Y) + 2 * bI * (X * X)
          + a * (Z * Z + X * X) + 2 * a * (Z * Z) + (bF * βF) * (Y * Y + Z * Z) + 2 * bF * (Y * Y)
          + (2 * (bI * β * κ) * (Z * Z + Y * Y) + (bI * β * γ) * (Z * Z) + 2 * bI * (Z * Z + Y * Y)
            + a * (2 * (X * X) + 3 * (Y * Y)) + (bF * βF) * (X * X) + 2 * bF * (X * X + Z * Z)) := by
      rw [hC]; ring
    have hrest : 0 ≤ 2 * (bI * β * κ) * (Z * Z + Y * Y) + (bI * β * γ) * (Z * Z)
        + 2 * bI * (Z * Z + Y * Y) + a * (2 * (X * X) + 3 * (Y * Y)) + (bF * βF) * (X * X)
        + 2 * bF * (X * X + Z * Z) := by positivity
    have n1 : 0 ≤ bI * (X * X) := mul_nonneg hbI.le hXX
    have n2 : 0 ≤ a * (Z * Z) := mul_nonneg ha.le hZZ
    have n3 : 0 ≤ bF * (Y * Y) := mul_nonneg hbF.le hYY
    have n4 : 0 ≤ a * (X * X) := mul_nonneg ha.le hXX
    rw [eD, eC, abs_le]
    constructor <;> linarith
  have hEnn : ∀ t, 0 ≤ (x₁ t - x₂ t) * (x₁ t - x₂ t) + (z₁ t - z₂ t) * (z₁ t - z₂ t)
      + (y₁ t - y₂ t) * (y₁ t - y₂ t) := fun t => by
    linarith [mul_self_nonneg (x₁ t - x₂ t), mul_self_nonneg (z₁ t - z₂ t),
      mul_self_nonneg (y₁ t - y₂ t)]
  have h00 : (x₁ t0 - x₂ t0) * (x₁ t0 - x₂ t0) + (z₁ t0 - z₂ t0) * (z₁ t0 - z₂ t0)
      + (y₁ t0 - y₂ t0) * (y₁ t0 - y₂ t0) = 0 := by
    rw [hx0, hz0, hy0]; ring
  have hzero := zero_of_abs_deriv_le hEd hbound hEnn ht0 h00
  intro t ht
  have hEt : (x₁ t - x₂ t) * (x₁ t - x₂ t) + (z₁ t - z₂ t) * (z₁ t - z₂ t)
      + (y₁ t - y₂ t) * (y₁ t - y₂ t) = 0 := hzero t ht
  have hxx := mul_self_nonneg (x₁ t - x₂ t)
  have hzz := mul_self_nonneg (z₁ t - z₂ t)
  have hyy := mul_self_nonneg (y₁ t - y₂ t)
  have ex : x₁ t - x₂ t = 0 := mul_self_eq_zero.mp (by linarith)
  have ez : z₁ t - z₂ t = 0 := mul_self_eq_zero.mp (by linarith)
  have ey : y₁ t - y₂ t = 0 := mul_self_eq_zero.mp (by linarith)
  exact ⟨by linarith, by linarith, by linarith⟩

/-- The resting point is a solution. -/
theorem rest_isSolution (a bI bF β βF κ γ T0 : ℝ) :
    IsSolution a bI bF β βF κ γ T0 (fun _ => 0) (fun _ => 0) (fun _ => 0) where
  hx := fun t _ => (hasDerivAt_const t (0 : ℝ)).congr_deriv (by simp)
  hz := fun t _ => (hasDerivAt_const t (0 : ℝ)).congr_deriv (by simp)
  hy := fun t _ => (hasDerivAt_const t (0 : ℝ)).congr_deriv (by simp)

/-- **The resting point is not reached in finite time.** A solution that is at the resting point at one
moment is there at every moment. -/
theorem rest_not_reached (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β) (hβF : 0 < βF)
    (hκ : 0 < κ) (hγ : 0 < γ) (h₁ : IsSolution a bI bF β βF κ γ T0 x₁ z₁ y₁)
    {t0 : ℝ} (ht0 : T0 < t0) (hx0 : x₁ t0 = 0) (hz0 : z₁ t0 = 0) (hy0 : y₁ t0 = 0) :
    ∀ t, T0 < t → x₁ t = 0 ∧ z₁ t = 0 ∧ y₁ t = 0 :=
  solution_unique ha hbI hbF hβ hβF hκ hγ h₁ (rest_isSolution a bI bF β βF κ γ T0) ht0 hx0 hz0 hy0

end Unique

/-! ## The six octants

Split space into eight octants by the signs of `(x, z, y)`. The published theorem starts from the fact that six
of them form a set that solutions never leave; the two left out are `O⁺ = {x ≥ 0, z ≤ 0, y ≥ 0}` and its
mirror image `O⁻`. This section proves that fact for the chase equations: a solution outside `O⁺` never
enters it, and likewise for `O⁻`. -/

theorem tanh_nonpos {u : ℝ} (hu : u ≤ 0) : Real.tanh u ≤ 0 := by
  have := tanh_strictMono.monotone hu
  rwa [Real.tanh_zero] at this

theorem tanh_nonneg {u : ℝ} (hu : 0 ≤ u) : 0 ≤ Real.tanh u := by
  have := tanh_strictMono.monotone hu
  rwa [Real.tanh_zero] at this

/-- A continuous function that is positive at a point is positive on a short interval to its left. -/
theorem pos_on_left_interval {f : ℝ → ℝ} {t0 ts : ℝ} (hf : ContinuousAt f ts) (hpos : 0 < f ts)
    (ht : t0 < ts) : ∃ s, t0 ≤ s ∧ s < ts ∧ ∀ u ∈ Icc s ts, 0 < f u := by
  have hev : ∀ᶠ u in 𝓝 ts, 0 < f u := hf.eventually (lt_mem_nhds hpos)
  obtain ⟨ε, hε, hball⟩ := Metric.eventually_nhds_iff.mp hev
  refine ⟨max t0 (ts - ε / 2), le_max_left _ _, max_lt ht (by linarith), fun u hu => hball ?_⟩
  have h1 : ts - ε / 2 ≤ u := le_trans (le_max_right t0 (ts - ε / 2)) hu.1
  rw [Real.dist_eq, abs_lt]
  constructor <;> linarith [hu.2]

section Octants

variable {a bI bF β βF κ γ T0 : ℝ} {x z y : ℝ → ℝ}

/-- While insiders are not on the negative side, a positive belief stays positive. -/
theorem belief_stays_pos (ha : 0 < a) (h : IsSolution a bI bF β βF κ γ T0 x z y) {s t : ℝ}
    (hs : T0 < s) (hst : s ≤ t) (hz : 0 < z s) (hx : ∀ u, s ≤ u → u < t → 0 ≤ x u) : 0 < z t := by
  have hg : ∀ u, T0 < u → HasDerivAt (fun v => z v * Real.exp (a * v))
      (Real.exp (a * u) * (a * x u)) u := by
    intro u hu
    have h2 : HasDerivAt (fun v => Real.exp (a * v)) (Real.exp (a * u) * a) u :=
      (hasDerivAt_const_mul a).exp
    exact ((h.hz u hu).mul h2).congr_deriv (by ring)
  have hmono : MonotoneOn (fun v => z v * Real.exp (a * v)) (Icc s t) := by
    apply monotoneOn_of_deriv_nonneg (convex_Icc s t)
    · exact fun u hu => (hg u (lt_of_lt_of_le hs hu.1)).continuousAt.continuousWithinAt
    · exact fun u hu =>
        (hg u (lt_of_lt_of_le hs (interior_subset hu).1)).differentiableAt.differentiableWithinAt
    · intro u hu
      rw [interior_Icc] at hu
      rw [(hg u (lt_trans hs hu.1)).deriv]
      exact mul_nonneg (Real.exp_pos _).le (mul_nonneg ha.le (hx u hu.1.le hu.2))
  have hle : z s * Real.exp (a * s) ≤ z t * Real.exp (a * t) :=
    hmono (left_mem_Icc.mpr hst) (right_mem_Icc.mpr hst) hst
  have h1 : 0 < z s * Real.exp (a * s) := mul_pos hz (Real.exp_pos _)
  by_contra hc
  have : z t * Real.exp (a * t) ≤ 0 :=
    mul_nonpos_of_nonpos_of_nonneg (not_lt.mp hc) (Real.exp_pos _).le
  linarith

/-- While the belief is not on the positive side, negative followers stay negative. -/
theorem followers_stay_neg (hbF : 0 < bF) (hβF : 0 < βF) (h : IsSolution a bI bF β βF κ γ T0 x z y)
    {s t : ℝ} (hs : T0 < s) (hst : s ≤ t) (hy : y s < 0) (hz : ∀ u, s ≤ u → u < t → z u ≤ 0) :
    y t < 0 := by
  have hg : ∀ u, T0 < u → HasDerivAt (fun v => y v * Real.exp (bF * v))
      (Real.exp (bF * u) * (bF * Real.tanh (βF * z u))) u := by
    intro u hu
    have h2 : HasDerivAt (fun v => Real.exp (bF * v)) (Real.exp (bF * u) * bF) u :=
      (hasDerivAt_const_mul bF).exp
    exact ((h.hy u hu).mul h2).congr_deriv (by ring)
  have hmono : AntitoneOn (fun v => y v * Real.exp (bF * v)) (Icc s t) := by
    apply antitoneOn_of_deriv_nonpos (convex_Icc s t)
    · exact fun u hu => (hg u (lt_of_lt_of_le hs hu.1)).continuousAt.continuousWithinAt
    · exact fun u hu =>
        (hg u (lt_of_lt_of_le hs (interior_subset hu).1)).differentiableAt.differentiableWithinAt
    · intro u hu
      rw [interior_Icc] at hu
      rw [(hg u (lt_trans hs hu.1)).deriv]
      have h3 : Real.tanh (βF * z u) ≤ 0 :=
        tanh_nonpos (mul_nonpos_of_nonneg_of_nonpos hβF.le (hz u hu.1.le hu.2))
      exact mul_nonpos_of_nonneg_of_nonpos (Real.exp_pos _).le
        (mul_nonpos_of_nonneg_of_nonpos hbF.le h3)
  have hle : y t * Real.exp (bF * t) ≤ y s * Real.exp (bF * s) :=
    hmono (left_mem_Icc.mpr hst) (right_mem_Icc.mpr hst) hst
  have h1 : y s * Real.exp (bF * s) < 0 := mul_neg_of_neg_of_pos hy (Real.exp_pos _)
  by_contra hc
  have : 0 ≤ y t * Real.exp (bF * t) := mul_nonneg (not_lt.mp hc) (Real.exp_pos _).le
  linarith

/-- While followers are not on the negative side, negative insiders stay negative. -/
theorem insiders_stay_neg (hbI : 0 < bI) (hβ : 0 < β) (hκ : 0 < κ) (hγ : 0 < γ)
    (h : IsSolution a bI bF β βF κ γ T0 x z y) {s t : ℝ} (hs : T0 < s) (hst : s ≤ t)
    (hx : x s < 0) (hy : ∀ u, s ≤ u → u < t → 0 ≤ y u) : x t < 0 := by
  have hg : ∀ u, T0 < u → HasDerivAt (fun v => x v * Real.exp (bI * v))
      (Real.exp (bI * u) * (bI * Real.tanh (β * (κ * x u - γ * y u)))) u := by
    intro u hu
    have h2 : HasDerivAt (fun v => Real.exp (bI * v)) (Real.exp (bI * u) * bI) u :=
      (hasDerivAt_const_mul bI).exp
    exact ((h.hx u hu).mul h2).congr_deriv (by ring)
  have key : ∀ u ∈ Icc s t, x u < 0 := by
    by_contra hcon
    obtain ⟨u0, hu0, hxu0⟩ : ∃ u ∈ Icc s t, 0 ≤ x u := by
      by_contra hno
      exact hcon fun u hu => by
        by_contra hc
        exact hno ⟨u, hu, not_lt.mp hc⟩
    have cx : ContinuousOn x (Icc s t) := fun u hu =>
      (h.hx u (lt_of_lt_of_le hs hu.1)).continuousAt.continuousWithinAt
    have hSclosed : IsClosed (Icc s t ∩ x ⁻¹' Ici 0) :=
      cx.preimage_isClosed_of_isClosed isClosed_Icc isClosed_Ici
    have hScompact : IsCompact (Icc s t ∩ x ⁻¹' Ici 0) :=
      isCompact_Icc.of_isClosed_subset hSclosed inter_subset_left
    have hne : (Icc s t ∩ x ⁻¹' Ici 0).Nonempty := ⟨u0, hu0, hxu0⟩
    set τ := sInf (Icc s t ∩ x ⁻¹' Ici 0) with hτ
    have hτS : τ ∈ Icc s t ∩ x ⁻¹' Ici 0 := hScompact.sInf_mem hne
    have hτx : 0 ≤ x τ := hτS.2
    have hτmin : ∀ u ∈ Icc s t ∩ x ⁻¹' Ici 0, τ ≤ u := fun u hu => csInf_le hScompact.bddBelow hu
    have hbefore : ∀ u, s ≤ u → u < τ → x u < 0 := by
      intro u hu1 hu2
      by_contra hc
      have : τ ≤ u := hτmin u ⟨⟨hu1, le_trans hu2.le hτS.1.2⟩, not_lt.mp hc⟩
      linarith
    have hmono : AntitoneOn (fun v => x v * Real.exp (bI * v)) (Icc s τ) := by
      apply antitoneOn_of_deriv_nonpos (convex_Icc s τ)
      · exact fun u hu => (hg u (lt_of_lt_of_le hs hu.1)).continuousAt.continuousWithinAt
      · exact fun u hu =>
          (hg u (lt_of_lt_of_le hs (interior_subset hu).1)).differentiableAt.differentiableWithinAt
      · intro u hu
        rw [interior_Icc] at hu
        rw [(hg u (lt_trans hs hu.1)).deriv]
        have hxu : x u < 0 := hbefore u hu.1.le hu.2
        have hyu : 0 ≤ y u := hy u hu.1.le (lt_of_lt_of_le hu.2 hτS.1.2)
        have harg : β * (κ * x u - γ * y u) ≤ 0 := by
          have h1 : κ * x u ≤ 0 := mul_nonpos_of_nonneg_of_nonpos hκ.le hxu.le
          have h2 : 0 ≤ γ * y u := mul_nonneg hγ.le hyu
          exact mul_nonpos_of_nonneg_of_nonpos hβ.le (by linarith)
        exact mul_nonpos_of_nonneg_of_nonpos (Real.exp_pos _).le
          (mul_nonpos_of_nonneg_of_nonpos hbI.le (tanh_nonpos harg))
    have hle : x τ * Real.exp (bI * τ) ≤ x s * Real.exp (bI * s) :=
      hmono (left_mem_Icc.mpr hτS.1.1) (right_mem_Icc.mpr hτS.1.1) hτS.1.1
    have h1 : x s * Real.exp (bI * s) < 0 := mul_neg_of_neg_of_pos hx (Real.exp_pos _)
    have h2 : 0 ≤ x τ * Real.exp (bI * τ) := mul_nonneg hτx (Real.exp_pos _).le
    linarith
  exact key t (right_mem_Icc.mpr hst)

/-- **A solution outside `O⁺ = {x ≥ 0, z ≤ 0, y ≥ 0}` never enters it.** -/
theorem never_enters_Oplus (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β) (hβF : 0 < βF)
    (hκ : 0 < κ) (hγ : 0 < γ) (h : IsSolution a bI bF β βF κ γ T0 x z y) {t0 : ℝ} (ht0 : T0 < t0)
    (hout : ¬(0 ≤ x t0 ∧ z t0 ≤ 0 ∧ 0 ≤ y t0)) :
    ∀ t, t0 ≤ t → ¬(0 ≤ x t ∧ z t ≤ 0 ∧ 0 ≤ y t) := by
  intro t1 ht1 hin
  have cx : ContinuousOn x (Icc t0 t1) := fun u hu =>
    (h.hx u (lt_of_lt_of_le ht0 hu.1)).continuousAt.continuousWithinAt
  have cz : ContinuousOn z (Icc t0 t1) := fun u hu =>
    (h.hz u (lt_of_lt_of_le ht0 hu.1)).continuousAt.continuousWithinAt
  have cy : ContinuousOn y (Icc t0 t1) := fun u hu =>
    (h.hy u (lt_of_lt_of_le ht0 hu.1)).continuousAt.continuousWithinAt
  -- the first moment in O⁺
  have hSclosed : IsClosed ((Icc t0 t1 ∩ x ⁻¹' Ici 0) ∩
      ((Icc t0 t1 ∩ z ⁻¹' Iic 0) ∩ (Icc t0 t1 ∩ y ⁻¹' Ici 0))) :=
    (cx.preimage_isClosed_of_isClosed isClosed_Icc isClosed_Ici).inter
      ((cz.preimage_isClosed_of_isClosed isClosed_Icc isClosed_Iic).inter
        (cy.preimage_isClosed_of_isClosed isClosed_Icc isClosed_Ici))
  have hScompact : IsCompact ((Icc t0 t1 ∩ x ⁻¹' Ici 0) ∩
      ((Icc t0 t1 ∩ z ⁻¹' Iic 0) ∩ (Icc t0 t1 ∩ y ⁻¹' Ici 0))) :=
    isCompact_Icc.of_isClosed_subset hSclosed fun u hu => hu.1.1
  have ht1S : t1 ∈ (Icc t0 t1 ∩ x ⁻¹' Ici 0) ∩
      ((Icc t0 t1 ∩ z ⁻¹' Iic 0) ∩ (Icc t0 t1 ∩ y ⁻¹' Ici 0)) :=
    ⟨⟨⟨ht1, le_rfl⟩, hin.1⟩, ⟨⟨ht1, le_rfl⟩, hin.2.1⟩, ⟨⟨ht1, le_rfl⟩, hin.2.2⟩⟩
  set ts := sInf ((Icc t0 t1 ∩ x ⁻¹' Ici 0) ∩
      ((Icc t0 t1 ∩ z ⁻¹' Iic 0) ∩ (Icc t0 t1 ∩ y ⁻¹' Ici 0))) with hts
  have htsS := hScompact.sInf_mem ⟨t1, ht1S⟩
  have hmin : ∀ u ∈ (Icc t0 t1 ∩ x ⁻¹' Ici 0) ∩
      ((Icc t0 t1 ∩ z ⁻¹' Iic 0) ∩ (Icc t0 t1 ∩ y ⁻¹' Ici 0)), ts ≤ u := fun u hu =>
    csInf_le hScompact.bddBelow hu
  have hts0 : t0 ≤ ts := htsS.1.1.1
  have hts1 : ts ≤ t1 := htsS.1.1.2
  have hxs : 0 ≤ x ts := htsS.1.2
  have hzs : z ts ≤ 0 := htsS.2.1.2
  have hys : 0 ≤ y ts := htsS.2.2.2
  have hlt : t0 < ts := lt_of_le_of_ne hts0 fun heq => hout (by rw [heq]; exact ⟨hxs, hzs, hys⟩)
  have htsT : T0 < ts := lt_trans ht0 hlt
  have hbefore : ∀ u, t0 ≤ u → u < ts → ¬(0 ≤ x u ∧ z u ≤ 0 ∧ 0 ≤ y u) := by
    intro u hu1 hu2 hc
    have hu3 : u ≤ t1 := by linarith
    have := hmin u ⟨⟨⟨hu1, hu3⟩, hc.1⟩, ⟨⟨hu1, hu3⟩, hc.2.1⟩, ⟨⟨hu1, hu3⟩, hc.2.2⟩⟩
    linarith
  -- the solution is not at the resting point
  have hne : ¬(x ts = 0 ∧ z ts = 0 ∧ y ts = 0) := by
    rintro ⟨e1, e2, e3⟩
    obtain ⟨f1, f2, f3⟩ := rest_not_reached ha hbI hbF hβ hβF hκ hγ h htsT e1 e2 e3 t0 ht0
    exact hout ⟨f1.ge, f2.le, f3.ge⟩
  rcases hxs.lt_or_eq with hxpos | hx0
  · -- insiders strictly positive at that moment
    obtain ⟨s, hs0, hsts, hpos⟩ := pos_on_left_interval (h.hx ts htsT).continuousAt hxpos hlt
    have hsT : T0 < s := lt_of_lt_of_le ht0 hs0
    have hz_le : ∀ u ∈ Icc s ts, z u ≤ 0 := by
      intro u hu
      by_contra hc
      have := belief_stays_pos ha h (lt_of_lt_of_le hsT hu.1) hu.2 (not_le.mp hc)
        fun v hv1 hv2 => (hpos v ⟨le_trans hu.1 hv1, hv2.le⟩).le
      linarith
    have hy_ge : ∀ u ∈ Icc s ts, 0 ≤ y u := by
      intro u hu
      by_contra hc
      have := followers_stay_neg hbF hβF h (lt_of_lt_of_le hsT hu.1) hu.2 (not_le.mp hc)
        fun v hv1 hv2 => hz_le v ⟨le_trans hu.1 hv1, hv2.le⟩
      linarith
    have hsmem : s ∈ Icc s ts := left_mem_Icc.mpr hsts.le
    exact hbefore s hs0 hsts ⟨(hpos s hsmem).le, hz_le s hsmem, hy_ge s hsmem⟩
  · rcases hys.lt_or_eq with hypos | hy0
    · -- insiders at zero, followers strictly positive
      obtain ⟨s, hs0, hsts, hpos⟩ := pos_on_left_interval (h.hy ts htsT).continuousAt hypos hlt
      have hsT : T0 < s := lt_of_lt_of_le ht0 hs0
      have hx_ge : ∀ u ∈ Icc s ts, 0 ≤ x u := by
        intro u hu
        by_contra hc
        have := insiders_stay_neg hbI hβ hκ hγ h (lt_of_lt_of_le hsT hu.1) hu.2 (not_le.mp hc)
          fun v hv1 hv2 => (hpos v ⟨le_trans hu.1 hv1, hv2.le⟩).le
        linarith
      have hz_le : ∀ u ∈ Icc s ts, z u ≤ 0 := by
        intro u hu
        by_contra hc
        have := belief_stays_pos ha h (lt_of_lt_of_le hsT hu.1) hu.2 (not_le.mp hc)
          fun v hv1 hv2 => hx_ge v ⟨le_trans hu.1 hv1, hv2.le⟩
        linarith
      have hsmem : s ∈ Icc s ts := left_mem_Icc.mpr hsts.le
      exact hbefore s hs0 hsts ⟨hx_ge s hsmem, hz_le s hsmem, (hpos s hsmem).le⟩
    · -- insiders and followers at zero, so the belief is strictly negative
      have hzneg : z ts < 0 := by
        rcases hzs.lt_or_eq with h1 | h1
        · exact h1
        · exact absurd ⟨hx0.symm, h1, hy0.symm⟩ hne
      have hcz : ContinuousAt (fun u => -z u) ts := (h.hz ts htsT).continuousAt.neg
      obtain ⟨s, hs0, hsts, hpos⟩ := pos_on_left_interval hcz (by linarith : (0 : ℝ) < -z ts) hlt
      have hsT : T0 < s := lt_of_lt_of_le ht0 hs0
      have hz_le : ∀ u ∈ Icc s ts, z u ≤ 0 := fun u hu => by
        have h' : 0 < -z u := hpos u hu
        linarith
      have hy_ge : ∀ u ∈ Icc s ts, 0 ≤ y u := by
        intro u hu
        by_contra hc
        have := followers_stay_neg hbF hβF h (lt_of_lt_of_le hsT hu.1) hu.2 (not_le.mp hc)
          fun v hv1 hv2 => hz_le v ⟨le_trans hu.1 hv1, hv2.le⟩
        linarith
      have hx_ge : ∀ u ∈ Icc s ts, 0 ≤ x u := by
        intro u hu
        by_contra hc
        have := insiders_stay_neg hbI hβ hκ hγ h (lt_of_lt_of_le hsT hu.1) hu.2 (not_le.mp hc)
          fun v hv1 hv2 => hy_ge v ⟨le_trans hu.1 hv1, hv2.le⟩
        linarith
      have hsmem : s ∈ Icc s ts := left_mem_Icc.mpr hsts.le
      exact hbefore s hs0 hsts ⟨hx_ge s hsmem, hz_le s hsmem, hy_ge s hsmem⟩

/-- The mirror image: a solution outside `O⁻ = {x ≤ 0, z ≥ 0, y ≤ 0}` never enters it. -/
theorem never_enters_Ominus (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β) (hβF : 0 < βF)
    (hκ : 0 < κ) (hγ : 0 < γ) (h : IsSolution a bI bF β βF κ γ T0 x z y) {t0 : ℝ} (ht0 : T0 < t0)
    (hout : ¬(x t0 ≤ 0 ∧ 0 ≤ z t0 ∧ y t0 ≤ 0)) :
    ∀ t, t0 ≤ t → ¬(x t ≤ 0 ∧ 0 ≤ z t ∧ y t ≤ 0) := by
  have hneg := never_enters_Oplus ha hbI hbF hβ hβF hκ hγ h.neg ht0
    (fun hc => hout ⟨by have := hc.1; linarith, by have := hc.2.1; linarith,
      by have := hc.2.2; linarith⟩)
  intro t ht hc
  exact hneg t ht ⟨by show 0 ≤ -x t; linarith [hc.1], by show -z t ≤ 0; linarith [hc.2.1],
    by show 0 ≤ -y t; linarith [hc.2.2]⟩

/-- **The six octants are never left.** A solution that is outside both `O⁺` and `O⁻` at one moment is
outside both at every later moment. -/
theorem six_octants_invariant (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β) (hβF : 0 < βF)
    (hκ : 0 < κ) (hγ : 0 < γ) (h : IsSolution a bI bF β βF κ γ T0 x z y) {t0 : ℝ} (ht0 : T0 < t0)
    (hp : ¬(0 ≤ x t0 ∧ z t0 ≤ 0 ∧ 0 ≤ y t0)) (hm : ¬(x t0 ≤ 0 ∧ 0 ≤ z t0 ∧ y t0 ≤ 0)) :
    ∀ t, t0 ≤ t → ¬(0 ≤ x t ∧ z t ≤ 0 ∧ 0 ≤ y t) ∧ ¬(x t ≤ 0 ∧ 0 ≤ z t ∧ y t ≤ 0) :=
  fun t ht => ⟨never_enters_Oplus ha hbI hbF hβ hβF hκ hγ h ht0 hp t ht,
    never_enters_Ominus ha hbI hbF hβ hβF hκ hγ h ht0 hm t ht⟩

/-! ## The order of moves

Inside the six octants the three quantities change sign in a fixed order: insiders first, then the followers'
belief, then the followers. With all three in venue A, the first to reach the line is the insiders; with
insiders gone and the other two still in A, it is the belief; with only the followers left in A, it is the
followers. The mirror images give the other three steps, and the six steps together are one lap of the
chase. -/

/-- Mirror images of the three lemmas above. -/
theorem belief_stays_neg (ha : 0 < a) (h : IsSolution a bI bF β βF κ γ T0 x z y) {s t : ℝ}
    (hs : T0 < s) (hst : s ≤ t) (hz : z s < 0) (hx : ∀ u, s ≤ u → u < t → x u ≤ 0) : z t < 0 := by
  have h' : 0 < -z t := belief_stays_pos ha h.neg hs hst (by show 0 < -z s; linarith)
    fun u h1 h2 => by show 0 ≤ -x u; linarith [hx u h1 h2]
  linarith

theorem followers_stay_pos (hbF : 0 < bF) (hβF : 0 < βF) (h : IsSolution a bI bF β βF κ γ T0 x z y)
    {s t : ℝ} (hs : T0 < s) (hst : s ≤ t) (hy : 0 < y s) (hz : ∀ u, s ≤ u → u < t → 0 ≤ z u) :
    0 < y t := by
  have h' : -y t < 0 := followers_stay_neg hbF hβF h.neg hs hst (by show -y s < 0; linarith)
    fun u h1 h2 => by show -z u ≤ 0; linarith [hz u h1 h2]
  linarith

theorem insiders_stay_pos (hbI : 0 < bI) (hβ : 0 < β) (hκ : 0 < κ) (hγ : 0 < γ)
    (h : IsSolution a bI bF β βF κ γ T0 x z y) {s t : ℝ} (hs : T0 < s) (hst : s ≤ t)
    (hx : 0 < x s) (hy : ∀ u, s ≤ u → u < t → y u ≤ 0) : 0 < x t := by
  have h' : -x t < 0 := insiders_stay_neg hbI hβ hκ hγ h.neg hs hst (by show -x s < 0; linarith)
    fun u h1 h2 => by show 0 ≤ -y u; linarith [hy u h1 h2]
  linarith

end Octants

/-- Three continuous functions, all positive at `s` and not all positive at `t`: there is a first moment at
which one of them is no longer positive. -/
theorem first_exit {f g k : ℝ → ℝ} {s t : ℝ} (hst : s ≤ t) (cf : ContinuousOn f (Icc s t))
    (cg : ContinuousOn g (Icc s t)) (ck : ContinuousOn k (Icc s t))
    (hs : 0 < f s ∧ 0 < g s ∧ 0 < k s) (ht : ¬(0 < f t ∧ 0 < g t ∧ 0 < k t)) :
    ∃ τ, s < τ ∧ τ ≤ t ∧ (∀ u, s ≤ u → u < τ → 0 < f u ∧ 0 < g u ∧ 0 < k u) ∧
      (f τ ≤ 0 ∨ g τ ≤ 0 ∨ k τ ≤ 0) := by
  have hclosed : IsClosed ((Icc s t ∩ f ⁻¹' Iic 0) ∪
      ((Icc s t ∩ g ⁻¹' Iic 0) ∪ (Icc s t ∩ k ⁻¹' Iic 0))) :=
    (cf.preimage_isClosed_of_isClosed isClosed_Icc isClosed_Iic).union
      ((cg.preimage_isClosed_of_isClosed isClosed_Icc isClosed_Iic).union
        (ck.preimage_isClosed_of_isClosed isClosed_Icc isClosed_Iic))
  have hcompact : IsCompact ((Icc s t ∩ f ⁻¹' Iic 0) ∪
      ((Icc s t ∩ g ⁻¹' Iic 0) ∪ (Icc s t ∩ k ⁻¹' Iic 0))) :=
    isCompact_Icc.of_isClosed_subset hclosed (by rintro u (hu | hu | hu) <;> exact hu.1)
  have hti : t ∈ Icc s t := right_mem_Icc.mpr hst
  have htmem : t ∈ (Icc s t ∩ f ⁻¹' Iic 0) ∪
      ((Icc s t ∩ g ⁻¹' Iic 0) ∪ (Icc s t ∩ k ⁻¹' Iic 0)) := by
    by_contra hno
    apply ht
    refine ⟨?_, ?_, ?_⟩
    · by_contra hc; exact hno (Or.inl ⟨hti, not_lt.mp hc⟩)
    · by_contra hc; exact hno (Or.inr (Or.inl ⟨hti, not_lt.mp hc⟩))
    · by_contra hc; exact hno (Or.inr (Or.inr ⟨hti, not_lt.mp hc⟩))
  set τ := sInf ((Icc s t ∩ f ⁻¹' Iic 0) ∪
      ((Icc s t ∩ g ⁻¹' Iic 0) ∪ (Icc s t ∩ k ⁻¹' Iic 0))) with hτ
  have hτS := hcompact.sInf_mem ⟨t, htmem⟩
  have hmin : ∀ u ∈ (Icc s t ∩ f ⁻¹' Iic 0) ∪
      ((Icc s t ∩ g ⁻¹' Iic 0) ∪ (Icc s t ∩ k ⁻¹' Iic 0)), τ ≤ u := fun u hu =>
    csInf_le hcompact.bddBelow hu
  have hτI : τ ∈ Icc s t := by
    rcases hτS with h | h | h <;> exact h.1
  have hdisj : f τ ≤ 0 ∨ g τ ≤ 0 ∨ k τ ≤ 0 := by
    rcases hτS with h | h | h
    · exact Or.inl h.2
    · exact Or.inr (Or.inl h.2)
    · exact Or.inr (Or.inr h.2)
  have hsτ : s < τ := by
    refine lt_of_le_of_ne hτI.1 fun heq => ?_
    rw [← heq] at hdisj
    rcases hdisj with h | h | h
    · linarith [hs.1]
    · linarith [hs.2.1]
    · linarith [hs.2.2]
  refine ⟨τ, hsτ, hτI.2, fun u hu1 hu2 => ?_, hdisj⟩
  have hui : u ∈ Icc s t := ⟨hu1, le_trans hu2.le hτI.2⟩
  refine ⟨?_, ?_, ?_⟩
  · by_contra hc
    have := hmin u (Or.inl ⟨hui, not_lt.mp hc⟩)
    linarith
  · by_contra hc
    have := hmin u (Or.inr (Or.inl ⟨hui, not_lt.mp hc⟩))
    linarith
  · by_contra hc
    have := hmin u (Or.inr (Or.inr ⟨hui, not_lt.mp hc⟩))
    linarith

/-- A continuous function that is positive just before a moment is not negative at it. -/
theorem nonneg_of_pos_before {f : ℝ → ℝ} {s τ : ℝ} (hc : ContinuousAt f τ) (hs : s < τ)
    (h : ∀ u, s ≤ u → u < τ → 0 < f u) : 0 ≤ f τ := by
  have hlim : Tendsto f (𝓝[<] τ) (𝓝 (f τ)) := hc.tendsto.mono_left nhdsWithin_le_nhds
  have hev : ∀ᶠ u in 𝓝[<] τ, u ∈ Ioo s τ := Ioo_mem_nhdsLT hs
  exact ge_of_tendsto hlim (hev.mono fun u hu => (h u hu.1.le hu.2).le)

section Order

variable {a bI bF β βF κ γ T0 : ℝ} {x z y : ℝ → ℝ}

/-- **Insiders move first.** While insiders, the followers' belief and the followers are all on the positive
side, the first of the three to reach zero is the insiders. -/
theorem insiders_move_first (ha : 0 < a) (hbF : 0 < bF) (hβF : 0 < βF)
    (h : IsSolution a bI bF β βF κ γ T0 x z y) {s t : ℝ} (hs : T0 < s) (hst : s ≤ t)
    (hps : 0 < x s ∧ 0 < z s ∧ 0 < y s) (hpt : ¬(0 < x t ∧ 0 < z t ∧ 0 < y t)) :
    ∃ τ, s < τ ∧ τ ≤ t ∧ x τ = 0 ∧ 0 < z τ ∧ 0 < y τ ∧
      ∀ u, s ≤ u → u < τ → 0 < x u ∧ 0 < z u ∧ 0 < y u := by
  have cx : ContinuousOn x (Icc s t) := fun u hu =>
    (h.hx u (lt_of_lt_of_le hs hu.1)).continuousAt.continuousWithinAt
  have cz : ContinuousOn z (Icc s t) := fun u hu =>
    (h.hz u (lt_of_lt_of_le hs hu.1)).continuousAt.continuousWithinAt
  have cy : ContinuousOn y (Icc s t) := fun u hu =>
    (h.hy u (lt_of_lt_of_le hs hu.1)).continuousAt.continuousWithinAt
  obtain ⟨τ, hsτ, hτt, hbefore, hdisj⟩ := first_exit hst cx cz cy hps hpt
  have hτT : T0 < τ := lt_trans hs hsτ
  have hzτ : 0 < z τ := belief_stays_pos ha h hs hsτ.le hps.2.1
    fun u h1 h2 => (hbefore u h1 h2).1.le
  have hyτ : 0 < y τ := followers_stay_pos hbF hβF h hs hsτ.le hps.2.2
    fun u h1 h2 => (hbefore u h1 h2).2.1.le
  have hxτ0 : 0 ≤ x τ := nonneg_of_pos_before (h.hx τ hτT).continuousAt hsτ
    fun u h1 h2 => (hbefore u h1 h2).1
  have hxτ : x τ = 0 := by
    rcases hdisj with h' | h' | h'
    · exact le_antisymm h' hxτ0
    · linarith
    · linarith
  exact ⟨τ, hsτ, hτt, hxτ, hzτ, hyτ, hbefore⟩

/-- **The belief moves second.** With insiders on the negative side and the belief and the followers still
on the positive side, the first to reach zero is the belief. -/
theorem belief_moves_second (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β) (hβF : 0 < βF) (hκ : 0 < κ)
    (hγ : 0 < γ) (h : IsSolution a bI bF β βF κ γ T0 x z y) {s t : ℝ} (hs : T0 < s) (hst : s ≤ t)
    (hps : x s < 0 ∧ 0 < z s ∧ 0 < y s) (hpt : ¬(x t < 0 ∧ 0 < z t ∧ 0 < y t)) :
    ∃ τ, s < τ ∧ τ ≤ t ∧ z τ = 0 ∧ x τ < 0 ∧ 0 < y τ ∧
      ∀ u, s ≤ u → u < τ → x u < 0 ∧ 0 < z u ∧ 0 < y u := by
  have cx : ContinuousOn (fun u => -x u) (Icc s t) := fun u hu =>
    (h.hx u (lt_of_lt_of_le hs hu.1)).continuousAt.neg.continuousWithinAt
  have cz : ContinuousOn z (Icc s t) := fun u hu =>
    (h.hz u (lt_of_lt_of_le hs hu.1)).continuousAt.continuousWithinAt
  have cy : ContinuousOn y (Icc s t) := fun u hu =>
    (h.hy u (lt_of_lt_of_le hs hu.1)).continuousAt.continuousWithinAt
  obtain ⟨τ, hsτ, hτt, hbefore, hdisj⟩ := first_exit (f := fun u => -x u) hst cx cz cy
    ⟨by show 0 < -x s; linarith [hps.1], hps.2.1, hps.2.2⟩
    (fun hc => hpt ⟨by have h1 : 0 < -x t := hc.1; linarith, hc.2.1, hc.2.2⟩)
  have hτT : T0 < τ := lt_trans hs hsτ
  have hb' : ∀ u, s ≤ u → u < τ → x u < 0 ∧ 0 < z u ∧ 0 < y u := fun u h1 h2 => by
    obtain ⟨e1, e2, e3⟩ := hbefore u h1 h2
    have e1' : 0 < -x u := e1
    exact ⟨by linarith, e2, e3⟩
  have hxτ : x τ < 0 := insiders_stay_neg hbI hβ hκ hγ h hs hsτ.le hps.1
    fun u h1 h2 => (hb' u h1 h2).2.2.le
  have hyτ : 0 < y τ := followers_stay_pos hbF hβF h hs hsτ.le hps.2.2
    fun u h1 h2 => (hb' u h1 h2).2.1.le
  have hzτ0 : 0 ≤ z τ := nonneg_of_pos_before (h.hz τ hτT).continuousAt hsτ
    fun u h1 h2 => (hb' u h1 h2).2.1
  have hzτ : z τ = 0 := by
    rcases hdisj with h' | h' | h'
    · have h'' : -x τ ≤ 0 := h'
      linarith
    · exact le_antisymm h' hzτ0
    · linarith
  exact ⟨τ, hsτ, hτt, hzτ, hxτ, hyτ, hb'⟩

/-- **The followers move last.** With insiders and the belief on the negative side and the followers still
on the positive side, the first to reach zero is the followers. -/
theorem followers_move_last (ha : 0 < a) (hbI : 0 < bI) (hβ : 0 < β) (hκ : 0 < κ) (hγ : 0 < γ)
    (h : IsSolution a bI bF β βF κ γ T0 x z y) {s t : ℝ} (hs : T0 < s) (hst : s ≤ t)
    (hps : x s < 0 ∧ z s < 0 ∧ 0 < y s) (hpt : ¬(x t < 0 ∧ z t < 0 ∧ 0 < y t)) :
    ∃ τ, s < τ ∧ τ ≤ t ∧ y τ = 0 ∧ x τ < 0 ∧ z τ < 0 ∧
      ∀ u, s ≤ u → u < τ → x u < 0 ∧ z u < 0 ∧ 0 < y u := by
  have cx : ContinuousOn (fun u => -x u) (Icc s t) := fun u hu =>
    (h.hx u (lt_of_lt_of_le hs hu.1)).continuousAt.neg.continuousWithinAt
  have cz : ContinuousOn (fun u => -z u) (Icc s t) := fun u hu =>
    (h.hz u (lt_of_lt_of_le hs hu.1)).continuousAt.neg.continuousWithinAt
  have cy : ContinuousOn y (Icc s t) := fun u hu =>
    (h.hy u (lt_of_lt_of_le hs hu.1)).continuousAt.continuousWithinAt
  obtain ⟨τ, hsτ, hτt, hbefore, hdisj⟩ := first_exit (f := fun u => -x u) (g := fun u => -z u)
    hst cx cz cy
    ⟨by show 0 < -x s; linarith [hps.1], by show 0 < -z s; linarith [hps.2.1], hps.2.2⟩
    (fun hc => hpt ⟨by have h1 : 0 < -x t := hc.1; linarith,
      by have h1 : 0 < -z t := hc.2.1; linarith, hc.2.2⟩)
  have hτT : T0 < τ := lt_trans hs hsτ
  have hb' : ∀ u, s ≤ u → u < τ → x u < 0 ∧ z u < 0 ∧ 0 < y u := fun u h1 h2 => by
    obtain ⟨e1, e2, e3⟩ := hbefore u h1 h2
    have e1' : 0 < -x u := e1
    have e2' : 0 < -z u := e2
    exact ⟨by linarith, by linarith, e3⟩
  have hxτ : x τ < 0 := insiders_stay_neg hbI hβ hκ hγ h hs hsτ.le hps.1
    fun u h1 h2 => (hb' u h1 h2).2.2.le
  have hzτ : z τ < 0 := belief_stays_neg ha h hs hsτ.le hps.2.1
    fun u h1 h2 => (hb' u h1 h2).1.le
  have hyτ0 : 0 ≤ y τ := nonneg_of_pos_before (h.hy τ hτT).continuousAt hsτ
    fun u h1 h2 => (hb' u h1 h2).2.2
  have hyτ : y τ = 0 := by
    rcases hdisj with h' | h' | h'
    · have h'' : -x τ ≤ 0 := h'
      linarith
    · have h'' : -z τ ≤ 0 := h'
      linarith
    · exact le_antisymm h' hyτ0
  exact ⟨τ, hsτ, hτt, hyτ, hxτ, hzτ, hb'⟩

/-- The mirror image of `insiders_move_first`: with all three on the negative side, insiders reach zero first. -/
theorem insiders_move_first_mirror (ha : 0 < a) (hbF : 0 < bF) (hβF : 0 < βF)
    (h : IsSolution a bI bF β βF κ γ T0 x z y) {s t : ℝ} (hs : T0 < s) (hst : s ≤ t)
    (hps : x s < 0 ∧ z s < 0 ∧ y s < 0) (hpt : ¬(x t < 0 ∧ z t < 0 ∧ y t < 0)) :
    ∃ τ, s < τ ∧ τ ≤ t ∧ x τ = 0 ∧ z τ < 0 ∧ y τ < 0 ∧
      ∀ u, s ≤ u → u < τ → x u < 0 ∧ z u < 0 ∧ y u < 0 := by
  obtain ⟨τ, h1, h2, h3, h4, h5, h6⟩ := insiders_move_first ha hbF hβF h.neg hs hst
    ⟨by show 0 < -x s; linarith [hps.1], by show 0 < -z s; linarith [hps.2.1],
      by show 0 < -y s; linarith [hps.2.2]⟩
    (fun hc => hpt ⟨by have e : 0 < -x t := hc.1; linarith, by have e : 0 < -z t := hc.2.1; linarith,
      by have e : 0 < -y t := hc.2.2; linarith⟩)
  have h3' : -x τ = 0 := h3
  have h4' : 0 < -z τ := h4
  have h5' : 0 < -y τ := h5
  refine ⟨τ, h1, h2, by linarith, by linarith, by linarith, fun u hu1 hu2 => ?_⟩
  obtain ⟨e1, e2, e3⟩ := h6 u hu1 hu2
  have e1' : 0 < -x u := e1
  have e2' : 0 < -z u := e2
  have e3' : 0 < -y u := e3
  exact ⟨by linarith, by linarith, by linarith⟩

/-- The mirror image of `belief_moves_second`. -/
theorem belief_moves_second_mirror (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β) (hβF : 0 < βF)
    (hκ : 0 < κ) (hγ : 0 < γ) (h : IsSolution a bI bF β βF κ γ T0 x z y) {s t : ℝ} (hs : T0 < s)
    (hst : s ≤ t) (hps : 0 < x s ∧ z s < 0 ∧ y s < 0) (hpt : ¬(0 < x t ∧ z t < 0 ∧ y t < 0)) :
    ∃ τ, s < τ ∧ τ ≤ t ∧ z τ = 0 ∧ 0 < x τ ∧ y τ < 0 ∧
      ∀ u, s ≤ u → u < τ → 0 < x u ∧ z u < 0 ∧ y u < 0 := by
  obtain ⟨τ, h1, h2, h3, h4, h5, h6⟩ := belief_moves_second hbI hbF hβ hβF hκ hγ h.neg hs hst
    ⟨by show -x s < 0; linarith [hps.1], by show 0 < -z s; linarith [hps.2.1],
      by show 0 < -y s; linarith [hps.2.2]⟩
    (fun hc => hpt ⟨by have e : -x t < 0 := hc.1; linarith, by have e : 0 < -z t := hc.2.1; linarith,
      by have e : 0 < -y t := hc.2.2; linarith⟩)
  have h3' : -z τ = 0 := h3
  have h4' : -x τ < 0 := h4
  have h5' : 0 < -y τ := h5
  refine ⟨τ, h1, h2, by linarith, by linarith, by linarith, fun u hu1 hu2 => ?_⟩
  obtain ⟨e1, e2, e3⟩ := h6 u hu1 hu2
  have e1' : -x u < 0 := e1
  have e2' : 0 < -z u := e2
  have e3' : 0 < -y u := e3
  exact ⟨by linarith, by linarith, by linarith⟩

/-- The mirror image of `followers_move_last`. -/
theorem followers_move_last_mirror (ha : 0 < a) (hbI : 0 < bI) (hβ : 0 < β) (hκ : 0 < κ) (hγ : 0 < γ)
    (h : IsSolution a bI bF β βF κ γ T0 x z y) {s t : ℝ} (hs : T0 < s) (hst : s ≤ t)
    (hps : 0 < x s ∧ 0 < z s ∧ y s < 0) (hpt : ¬(0 < x t ∧ 0 < z t ∧ y t < 0)) :
    ∃ τ, s < τ ∧ τ ≤ t ∧ y τ = 0 ∧ 0 < x τ ∧ 0 < z τ ∧
      ∀ u, s ≤ u → u < τ → 0 < x u ∧ 0 < z u ∧ y u < 0 := by
  obtain ⟨τ, h1, h2, h3, h4, h5, h6⟩ := followers_move_last ha hbI hβ hκ hγ h.neg hs hst
    ⟨by show -x s < 0; linarith [hps.1], by show -z s < 0; linarith [hps.2.1],
      by show 0 < -y s; linarith [hps.2.2]⟩
    (fun hc => hpt ⟨by have e : -x t < 0 := hc.1; linarith, by have e : -z t < 0 := hc.2.1; linarith,
      by have e : 0 < -y t := hc.2.2; linarith⟩)
  have h3' : -y τ = 0 := h3
  have h4' : -x τ < 0 := h4
  have h5' : -z τ < 0 := h5
  refine ⟨τ, h1, h2, by linarith, by linarith, by linarith, fun u hu1 hu2 => ?_⟩
  obtain ⟨e1, e2, e3⟩ := h6 u hu1 hu2
  have e1' : -x u < 0 := e1
  have e2' : -z u < 0 := e2
  have e3' : 0 < -y u := e3
  exact ⟨by linarith, by linarith, by linarith⟩

end Order

end Crowding.Conditions
