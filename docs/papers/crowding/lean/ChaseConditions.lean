/-
Crowding Out the Good: a beginning on the outside theorems behind the chase (Theorem 14 (i), (ii), (iv)).

Parts (ii) and (iv) of Theorem 14 rest on two published theorems about three-dimensional systems (Katz,
Giordano and Margaliot 2024; Zhu and Smith 1994). Those theorems are not formalized here. What this file does:

  1. proves, for the chase equations, the conditions those theorems ask for that can be stated without them:
     the sign pattern of the Jacobian, the resting points, the invariant box, and the sign of the determinant
     at the resting point;
  2. proves the paper's own step in part (ii): a solution that never has insiders and the followers' belief
     strictly on the same side tends to the resting point;
  3. states exactly what is taken from the outside theorem (`OutsideTheorem`) and proves that part (ii)
     follows from that statement (`chase_dichotomy`).

The chase equations are
    x' = bI (tanh (β (κ x - γ y)) - x),     z' = a (x - z),     y' = bF (tanh (βF z) - y).
A solution is a triple of functions satisfying them at every time after some starting time T0.

Checked with Lean 4.36.0 and Mathlib v4.36.0:   lake env lean ChaseConditions.lean
-/
import Mathlib.Analysis.Calculus.Deriv.MeanValue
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

end Crowding.Conditions
