/-
Crowding Out the Good: hands as well as age (Proposition 7) for any number of lags, for the equations
themselves.

With k + 2 equal first-order lags in the loop (k + 1 stages of reputation and the crowd), and y the deviations
from the plateau,
    y₀' = b (-c y_{k+1} - y₀),    y_{j+1}' = b (y_j - y_{j+1}),    y_{k+1}' = b (d (y_k + ρ)⁺ - d ρ - y_{k+1}).
Write the gain as G = c d = g^{k+2}.

- `stages_stable`: if g cos(π / (k + 2)) < 1, every solution that starts near the plateau tends to it at an
  exponential rate.
- `stages_unstable`: if g cos(π / (k + 2)) > 1, there are solutions that start arbitrarily near the plateau and
  get at least ρ away from it.

How: for each root ω of ω^{k+2} = -G the combination ∑ ω^j y_j (the last coordinate divided by d) obeys the
scalar equation η' = b (ω - 1) η while the equations are linear (`mode_hasDerivAt`), so its size is exactly
e^{b (Re ω - 1) t} times its starting size (`mode_norm`). One root with Re ω > 1 gives instability. For
stability every root has Re ω ≤ g cos(π / (k + 2)) (from `Stages.lean`), the coordinates are recovered from the
k + 2 modes by a finite Fourier inversion (`fourier_inv`), and `trap` shows that a solution that starts small
enough stays where the equations are linear.

Checked with Lean 4.36.0 and Mathlib v4.36.0:   lake build StagesN
-/
import Mathlib.Analysis.Complex.RealDeriv
import Mathlib.Analysis.SpecialFunctions.ExpDeriv
import Mathlib.Analysis.Calculus.MeanValue
import Mathlib.RingTheory.RootsOfUnity.Complex
import Mathlib.Algebra.Ring.GeomSum
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Ring
import Stages

open Set Filter Topology Finset

namespace Crowding.StagesN

/-- A mode of the loop with `k + 2` lags: the combination `∑_{j ≤ k} ω^j y_j + (ω^{k+1} / d) y_{k+1}`. -/
noncomputable def mode (k : ℕ) (d : ℝ) (ω : ℂ) (y : ℕ → ℝ) : ℂ :=
  ∑ j ∈ range (k + 1), ω ^ j * (y j : ℂ) + ω ^ (k + 1) / (d : ℂ) * (y (k + 1) : ℂ)

/-- **A mode obeys a scalar equation.** If `ω^{k+2} = -c d`, then along the linear equations
`y₀' = b (-c y_{k+1} - y₀)`, `y_{j+1}' = b (y_j - y_{j+1})`, `y_{k+1}' = b (d y_k - y_{k+1})`
the mode has derivative `b (ω - 1)` times itself. -/
theorem mode_hasDerivAt {k : ℕ} {b c d t : ℝ} {ω : ℂ} {y : ℕ → ℝ → ℝ} (hd : d ≠ 0)
    (hω : ω ^ (k + 2) = -((c * d : ℝ) : ℂ))
    (h0 : HasDerivAt (y 0) (b * (-c * y (k + 1) t - y 0 t)) t)
    (hmid : ∀ j, j < k → HasDerivAt (y (j + 1)) (b * (y j t - y (j + 1) t)) t)
    (hlast : HasDerivAt (y (k + 1)) (b * (d * y k t - y (k + 1) t)) t) :
    HasDerivAt (fun s => mode k d ω (fun j => y j s))
      ((b : ℂ) * (ω - 1) * mode k d ω (fun j => y j t)) t := by
  have hdC : (d : ℂ) ≠ 0 := Complex.ofReal_ne_zero.mpr hd
  have hfun : (fun s => mode k d ω (fun j => y j s))
      = fun s => (∑ j ∈ range k, ω ^ (j + 1) * (y (j + 1) s : ℂ)) + ω ^ 0 * (y 0 s : ℂ)
        + ω ^ (k + 1) / (d : ℂ) * (y (k + 1) s : ℂ) := by
    funext s
    unfold mode
    rw [Finset.sum_range_succ']
  rw [hfun]
  have hs : HasDerivAt (fun s => ∑ j ∈ range k, ω ^ (j + 1) * (y (j + 1) s : ℂ))
      (∑ j ∈ range k, ω ^ (j + 1) * ((b * (y j t - y (j + 1) t) : ℝ) : ℂ)) t :=
    HasDerivAt.fun_sum (fun j hj => ((hmid j (mem_range.mp hj)).ofReal_comp).const_mul _)
  have hall := (hs.add (h0.ofReal_comp.const_mul (ω ^ 0))).add
    (hlast.ofReal_comp.const_mul (ω ^ (k + 1) / (d : ℂ)))
  refine hall.congr_deriv ?_
  unfold mode
  -- two ways of writing the sum
  have e1 : ∑ j ∈ range (k + 1), ω ^ j * (y j t : ℂ)
      = ∑ j ∈ range k, ω ^ (j + 1) * (y (j + 1) t : ℂ) + (y 0 t : ℂ) := by
    rw [Finset.sum_range_succ']; simp
  have e2 : ω * ∑ j ∈ range (k + 1), ω ^ j * (y j t : ℂ)
      = ∑ j ∈ range k, ω ^ (j + 1) * (y j t : ℂ) + ω ^ (k + 1) * (y k t : ℂ) := by
    rw [Finset.sum_range_succ, mul_add, Finset.mul_sum]
    congr 1
    · exact Finset.sum_congr rfl (fun j _ => by ring)
    · ring
  have e3 : ∑ j ∈ range k, ω ^ (j + 1) * ((b * (y j t - y (j + 1) t) : ℝ) : ℂ)
      = (b : ℂ) * (∑ j ∈ range k, ω ^ (j + 1) * (y j t : ℂ)
          - ∑ j ∈ range k, ω ^ (j + 1) * (y (j + 1) t : ℂ)) := by
    rw [← Finset.sum_sub_distrib, Finset.mul_sum]
    exact Finset.sum_congr rfl (fun j _ => by push_cast; ring)
  have e4 : ω * (ω ^ (k + 1) / (d : ℂ)) = -(c : ℂ) := by
    have : ω * ω ^ (k + 1) = -((c : ℂ) * (d : ℂ)) := by
      rw [← pow_succ', hω]; push_cast; ring
    field_simp
    linear_combination this
  rw [e3, e1]
  have e2' := e2
  rw [e1] at e2'
  have e5 : ω ^ (k + 1) / (d : ℂ) * (d : ℂ) = ω ^ (k + 1) := div_mul_cancel₀ _ hdC
  push_cast
  linear_combination (-(b : ℂ)) * e2' - (b : ℂ) * (y (k + 1) t : ℂ) * e4
    + (b : ℂ) * (y k t : ℂ) * e5

/-- So a mode grows or decays at exactly the rate `b (Re ω - 1)`, as long as the equations are linear. -/
theorem mode_norm {k : ℕ} {b c d T : ℝ} {ω : ℂ} {y : ℕ → ℝ → ℝ} (hd : d ≠ 0)
    (hω : ω ^ (k + 2) = -((c * d : ℝ) : ℂ))
    (h0 : ∀ t, 0 ≤ t → t ≤ T → HasDerivAt (y 0) (b * (-c * y (k + 1) t - y 0 t)) t)
    (hmid : ∀ j, j < k → ∀ t, 0 ≤ t → t ≤ T → HasDerivAt (y (j + 1)) (b * (y j t - y (j + 1) t)) t)
    (hlast : ∀ t, 0 ≤ t → t ≤ T → HasDerivAt (y (k + 1)) (b * (d * y k t - y (k + 1) t)) t) :
    ∀ t, 0 ≤ t → t ≤ T → ‖mode k d ω (fun j => y j t)‖
      = Real.exp (b * (ω.re - 1) * t) * ‖mode k d ω (fun j => y j 0)‖ := by
  set κ : ℂ := (b : ℂ) * (ω - 1) with hκ
  have hη : ∀ t, 0 ≤ t → t ≤ T → HasDerivAt (fun s => mode k d ω (fun j => y j s))
      (κ * mode k d ω (fun j => y j t)) t := fun t ht htT =>
    mode_hasDerivAt hd hω (h0 t ht htT) (fun j hj => hmid j hj t ht htT) (hlast t ht htT)
  have hE : ∀ t : ℝ, HasDerivAt (fun s : ℝ => Complex.exp (-κ * (s : ℂ)))
      (Complex.exp (-κ * (t : ℂ)) * (-κ * 1)) t := by
    intro t
    have h1 : HasDerivAt (fun s : ℝ => (s : ℂ)) 1 t := by
      simpa using (hasDerivAt_id t).ofReal_comp
    exact (h1.const_mul (-κ)).cexp
  have hφ : ∀ t, 0 ≤ t → t ≤ T → HasDerivAt
      (fun s : ℝ => Complex.exp (-κ * (s : ℂ)) * mode k d ω (fun j => y j s)) 0 t := by
    intro t ht htT
    exact ((hE t).mul (hη t ht htT)).congr_deriv (by ring)
  intro t ht htT
  have hconst := constant_of_has_deriv_right_zero
    (f := fun s : ℝ => Complex.exp (-κ * (s : ℂ)) * mode k d ω (fun j => y j s)) (a := 0) (b := t)
    (fun s hs => (hφ s hs.1 (le_trans hs.2 htT)).continuousAt.continuousWithinAt)
    (fun s hs => (hφ s hs.1 (le_trans hs.2.le htT)).hasDerivWithinAt) t ⟨ht, le_rfl⟩
  simp only [Complex.ofReal_zero, mul_zero, Complex.exp_zero, one_mul] at hconst
  have h2 : mode k d ω (fun j => y j t)
      = Complex.exp (κ * (t : ℂ)) * mode k d ω (fun j => y j 0) := by
    rw [← hconst, ← mul_assoc, ← Complex.exp_add]
    simp
  rw [h2, norm_mul, Complex.norm_exp]
  congr 2
  rw [hκ]
  simp [Complex.mul_re]

/-- The equations with `k + 2` equal lags, in deviations from the plateau, from time zero on: `y₀, …, y_k`
are the stages of reputation and `y_{k+1}` is the crowd. -/
def IsStageSolution (k : ℕ) (b c d ρ : ℝ) (y : ℕ → ℝ → ℝ) : Prop :=
  (∀ t, 0 ≤ t → HasDerivAt (y 0) (b * (-c * y (k + 1) t - y 0 t)) t) ∧
  (∀ j, j < k → ∀ t, 0 ≤ t → HasDerivAt (y (j + 1)) (b * (y j t - y (j + 1) t)) t) ∧
  (∀ t, 0 ≤ t → HasDerivAt (y (k + 1)) (b * (d * max (y k t + ρ) 0 - d * ρ - y (k + 1) t)) t)

/-- While the last stage of reputation is above the alternative, the equations are linear. -/
theorem linear_last {k : ℕ} {b c d ρ T : ℝ} {y : ℕ → ℝ → ℝ} (hs : IsStageSolution k b c d ρ y)
    (hreg : ∀ t, 0 ≤ t → t ≤ T → -ρ ≤ y k t) :
    ∀ t, 0 ≤ t → t ≤ T → HasDerivAt (y (k + 1)) (b * (d * y k t - y (k + 1) t)) t := by
  intro t ht htT
  refine (hs.2.2 t ht).congr_deriv ?_
  rw [max_eq_left (by linarith [hreg t ht htT])]; ring

/-- The root nearest the right half-plane, `g e^{iπ/n}`. -/
noncomputable def root0 (n : ℕ) (g : ℝ) : ℂ := (g : ℂ) * Complex.exp (((Real.pi / n : ℝ) : ℂ) * Complex.I)

theorem root0_pow {n : ℕ} (hn : 0 < n) (g : ℝ) : root0 n g ^ n = -((g ^ n : ℝ) : ℂ) := by
  have hnC : (n : ℂ) ≠ 0 := Nat.cast_ne_zero.mpr hn.ne'
  have hexp : Complex.exp (((Real.pi / n : ℝ) : ℂ) * Complex.I) ^ n = -1 := by
    rw [← Complex.exp_nat_mul]
    have e : (n : ℂ) * (((Real.pi / n : ℝ) : ℂ) * Complex.I) = (Real.pi : ℂ) * Complex.I := by
      push_cast
      field_simp
    rw [e, Complex.exp_pi_mul_I]
  unfold root0
  rw [mul_pow, hexp]
  push_cast
  ring

theorem root0_re (n : ℕ) (g : ℝ) : (root0 n g).re = g * Real.cos (Real.pi / n) := by
  unfold root0
  rw [Complex.re_ofReal_mul, Complex.exp_ofReal_mul_I_re]

theorem root0_norm (n : ℕ) {g : ℝ} (hg : 0 ≤ g) : ‖root0 n g‖ = g := by
  unfold root0
  rw [norm_mul, Complex.norm_exp_ofReal_mul_I, mul_one, Complex.norm_real, Real.norm_of_nonneg hg]

/-- A mode is at most a constant times the size of the state. -/
theorem mode_le {k : ℕ} {d g : ℝ} (hd : 0 < d) (hg : 0 ≤ g) {ω : ℂ} (hω : ‖ω‖ = g) (y : ℕ → ℝ) :
    ‖mode k d ω y‖ ≤ (1 + g) ^ (k + 1) * (1 + 1 / d) * ∑ j ∈ range (k + 2), |y j| := by
  have hpow : ∀ j, j ≤ k + 1 → g ^ j ≤ (1 + g) ^ (k + 1) := by
    intro j hj
    calc g ^ j ≤ (1 + g) ^ j := pow_le_pow_left₀ hg (by linarith) j
      _ ≤ (1 + g) ^ (k + 1) := pow_le_pow_right₀ (by linarith) hj
  have hP : 0 ≤ (1 + g) ^ (k + 1) := by positivity
  have hd1 : (0 : ℝ) ≤ 1 / d := by positivity
  unfold mode
  have h1 : ‖∑ j ∈ range (k + 1), ω ^ j * (y j : ℂ)‖ ≤ ∑ j ∈ range (k + 1), (1 + g) ^ (k + 1) * |y j| := by
    refine le_trans (norm_sum_le _ _) (Finset.sum_le_sum (fun j hj => ?_))
    rw [norm_mul, norm_pow, hω, Complex.norm_real, Real.norm_eq_abs]
    exact mul_le_mul_of_nonneg_right (hpow j (by have := mem_range.mp hj; omega)) (abs_nonneg _)
  have h2 : ‖ω ^ (k + 1) / (d : ℂ) * (y (k + 1) : ℂ)‖ ≤ (1 + g) ^ (k + 1) * (1 / d) * |y (k + 1)| := by
    rw [norm_mul, norm_div, norm_pow, hω, Complex.norm_real, Complex.norm_real, Real.norm_eq_abs,
      Real.norm_eq_abs, abs_of_pos hd]
    have := hpow (k + 1) le_rfl
    have e : g ^ (k + 1) / d = g ^ (k + 1) * (1 / d) := by ring
    rw [e]
    exact mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_right this hd1) (abs_nonneg _)
  have h3 : ∑ j ∈ range (k + 2), |y j| = ∑ j ∈ range (k + 1), |y j| + |y (k + 1)| :=
    Finset.sum_range_succ _ _
  rw [h3, ← Finset.mul_sum] at *
  have hS : 0 ≤ ∑ j ∈ range (k + 1), |y j| := Finset.sum_nonneg (fun j _ => abs_nonneg _)
  have h4 := norm_add_le (∑ j ∈ range (k + 1), ω ^ j * (y j : ℂ)) (ω ^ (k + 1) / (d : ℂ) * (y (k + 1) : ℂ))
  have t1 : 0 ≤ (1 + g) ^ (k + 1) * (1 / d) * ∑ j ∈ range (k + 1), |y j| := by positivity
  have t2 : 0 ≤ (1 + g) ^ (k + 1) * |y (k + 1)| := by positivity
  nlinarith

/-- **Proposition 7 for any number of lags, unstable side, for the equations themselves.** With `k + 2`
equal lags and gain `G = c d = g^{k+2}`, if `g cos(π / (k + 2)) > 1` then arbitrarily close to the plateau
there are starting points from which every solution gets at least `ρ` away in some coordinate. -/
theorem stages_unstable {k : ℕ} {b c d ρ g : ℝ} (hb : 0 < b) (hd : 0 < d) (hρ : 0 < ρ) (hg : 0 < g)
    (hG : c * d = g ^ (k + 2)) (hcos : 1 < g * Real.cos (Real.pi / ((k + 2 : ℕ) : ℝ))) :
    ∀ δ : ℝ, 0 < δ → ∃ y0 : ℕ → ℝ, (∀ j, |y0 j| < δ) ∧
      ∀ y : ℕ → ℝ → ℝ, IsStageSolution k b c d ρ y → (∀ j, j ≤ k + 1 → y j 0 = y0 j) →
        ∃ t, 0 ≤ t ∧ ∃ j, j ≤ k + 1 ∧ ρ ≤ |y j t| := by
  intro δ hδ
  refine ⟨fun j => if j = 0 then δ / 2 else 0, fun j => ?_, fun y hs hinit => ?_⟩
  · by_cases h : j = 0
    · simp only [h, ↓reduceIte]; rw [abs_of_pos (by positivity)]; linarith
    · simp only [h, ↓reduceIte, abs_zero]; exact hδ
  by_contra hcon
  have hbd : ∀ t, 0 ≤ t → ∀ j, j ≤ k + 1 → |y j t| < ρ := by
    intro t ht j hj
    by_contra h
    exact hcon ⟨t, ht, j, hj, not_lt.mp h⟩
  set ω : ℂ := root0 (k + 2) g with hωdef
  have hω : ω ^ (k + 2) = -((c * d : ℝ) : ℂ) := by rw [hωdef, root0_pow (by omega), hG]
  have hωn : ‖ω‖ = g := root0_norm _ hg.le
  have hre : 1 < ω.re := by rw [hωdef, root0_re]; exact hcos
  have hnorm : ∀ t, 0 ≤ t → ‖mode k d ω (fun j => y j t)‖
      = Real.exp (b * (ω.re - 1) * t) * ‖mode k d ω (fun j => y j 0)‖ := by
    intro t ht
    have hreg : ∀ s, 0 ≤ s → s ≤ t → -ρ ≤ y k s := fun s hs0 _ => by
      have := (abs_lt.mp (hbd s hs0 k (by omega))).1
      linarith
    exact mode_norm hd.ne' hω (fun s hs0 _ => hs.1 s hs0) (fun j hj s hs0 _ => hs.2.1 j hj s hs0)
      (linear_last hs hreg) t ht le_rfl
  have h0 : ‖mode k d ω (fun j => y j 0)‖ = δ / 2 := by
    unfold mode
    rw [Finset.sum_range_succ']
    beta_reduce
    rw [hinit 0 (by omega), hinit (k + 1) le_rfl]
    have hz : ∑ j ∈ range k, ω ^ (j + 1) * (y (j + 1) 0 : ℂ) = 0 := by
      apply Finset.sum_eq_zero
      intro j hj
      rw [hinit (j + 1) (by have := mem_range.mp hj; omega)]
      simp
    rw [hz]
    simp [abs_of_pos hδ]
  have hup : ∀ t, 0 ≤ t → ‖mode k d ω (fun j => y j t)‖
      ≤ (1 + g) ^ (k + 1) * (1 + 1 / d) * ((k + 2 : ℕ) * ρ) := by
    intro t ht
    refine le_trans (mode_le hd hg.le hωn _) (mul_le_mul_of_nonneg_left ?_ (by positivity))
    calc ∑ j ∈ range (k + 2), |y j t| ≤ ∑ _j ∈ range (k + 2), ρ :=
          Finset.sum_le_sum (fun j hj => (hbd t ht j (by have := mem_range.mp hj; omega)).le)
      _ = (k + 2 : ℕ) * ρ := by rw [Finset.sum_const, card_range, nsmul_eq_mul]
  set Mb : ℝ := (1 + g) ^ (k + 1) * (1 + 1 / d) * ((k + 2 : ℕ) * ρ) with hMb
  have hMb0 : 0 ≤ Mb := by rw [hMb]; positivity
  set α : ℝ := b * (ω.re - 1) with hα
  have hαpos : 0 < α := mul_pos hb (by linarith)
  set T : ℝ := 2 * Mb / (α * δ) with hT
  have hT0 : 0 ≤ T := by rw [hT]; positivity
  have h1 := hnorm T hT0
  have h2 := hup T hT0
  rw [h1, h0] at h2
  have h3 : 1 + α * T ≤ Real.exp (α * T) := by linarith [Real.add_one_le_exp (α * T)]
  have h4 : α * T * (δ / 2) = Mb := by rw [hT]; field_simp
  have h5 : (1 + α * T) * (δ / 2) ≤ Real.exp (α * T) * (δ / 2) :=
    mul_le_mul_of_nonneg_right h3 (by positivity)
  nlinarith

/-- Recovering one coordinate from the modes: with `ζ` a primitive `n`-th root of unity and roots
`ω_i = ω₀ ζ^i`, `∑_i ω_i^{n-l} ∑_j ω_i^j a_j = n ω₀^n a_l`. -/
theorem fourier_inv {n : ℕ} (ω0 ζ : ℂ) (hζ : IsPrimitiveRoot ζ n) (a : ℕ → ℂ) {l : ℕ}
    (hl : l < n) :
    ∑ i ∈ range n, (ω0 * ζ ^ i) ^ (n - l) * ∑ j ∈ range n, (ω0 * ζ ^ i) ^ j * a j
      = (n : ℂ) * ω0 ^ n * a l := by
  have h1 : ∀ i ∈ range n, (ω0 * ζ ^ i) ^ (n - l) * ∑ j ∈ range n, (ω0 * ζ ^ i) ^ j * a j
      = ∑ j ∈ range n, a j * ω0 ^ (n - l + j) * (ζ ^ (n - l + j)) ^ i := by
    intro i _
    rw [Finset.mul_sum]
    refine Finset.sum_congr rfl (fun j _ => ?_)
    rw [mul_pow, mul_pow, ← pow_mul, ← pow_mul, ← pow_mul]
    ring
  rw [Finset.sum_congr rfl h1, Finset.sum_comm]
  have h2 : ∀ j ∈ range n, ∑ i ∈ range n, a j * ω0 ^ (n - l + j) * (ζ ^ (n - l + j)) ^ i
      = if j = l then (n : ℂ) * ω0 ^ n * a l else 0 := by
    intro j hj
    have hjn := mem_range.mp hj
    rw [← Finset.mul_sum]
    by_cases h : j = l
    · simp only [h, ↓reduceIte]
      have e : n - l + l = n := by omega
      rw [e, hζ.pow_eq_one]
      simp
      ring
    · simp only [h, ↓reduceIte]
      have hne : ζ ^ (n - l + j) ≠ 1 := by
        intro h1'
        have hdvd := (hζ.pow_eq_one_iff_dvd _).mp h1'
        have h3 : n - l + j = n := Nat.eq_of_dvd_of_lt_two_mul (by omega) hdvd (by omega)
        omega
      have hgeo := geom_sum_mul (ζ ^ (n - l + j)) n
      rw [← pow_mul, mul_comm (n - l + j) n, pow_mul, hζ.pow_eq_one, one_pow, sub_self] at hgeo
      have hz : ∑ i ∈ range n, (ζ ^ (n - l + j)) ^ i = 0 := by
        rcases mul_eq_zero.mp hgeo with h4 | h4
        · exact h4
        · exact absurd (sub_eq_zero.mp h4) hne
      rw [hz, mul_zero]
  rw [Finset.sum_congr rfl h2, Finset.sum_ite_eq' (range n) l]
  simp [mem_range.mpr hl]

/-- A continuous quantity that is at most `ρ'` for as long as it has stayed at most `ρ > ρ'`, and starts at
most `ρ'`, is at most `ρ'` for ever. -/
theorem trap {u : ℝ → ℝ} {ρ ρ' : ℝ} (hρ : ρ' < ρ) (hc : ∀ t, 0 ≤ t → ContinuousAt u t) (h0 : u 0 ≤ ρ')
    (hstep : ∀ T, 0 ≤ T → (∀ t, 0 ≤ t → t ≤ T → u t ≤ ρ) → ∀ t, 0 ≤ t → t ≤ T → u t ≤ ρ') :
    ∀ t, 0 ≤ t → u t ≤ ρ' := by
  have hall : ∀ t, 0 ≤ t → u t ≤ ρ := by
    by_contra hcon
    have hex : ∃ t1, 0 ≤ t1 ∧ ρ < u t1 := by
      by_contra hno
      apply hcon
      intro t ht
      by_contra hlt
      exact hno ⟨t, ht, not_le.mp hlt⟩
    obtain ⟨t1, ht1, hbig⟩ := hex
    have hVc : ContinuousOn u (Icc 0 t1) := fun t ht => (hc t ht.1).continuousWithinAt
    have hclosed : IsClosed (Icc 0 t1 ∩ u ⁻¹' Ici ρ) :=
      hVc.preimage_isClosed_of_isClosed isClosed_Icc isClosed_Ici
    have hcompact : IsCompact (Icc 0 t1 ∩ u ⁻¹' Ici ρ) :=
      isCompact_Icc.of_isClosed_subset hclosed inter_subset_left
    have hne : (Icc 0 t1 ∩ u ⁻¹' Ici ρ).Nonempty := ⟨t1, ⟨ht1, le_rfl⟩, hbig.le⟩
    have hmem := hcompact.sInf_mem hne
    set ts : ℝ := sInf (Icc 0 t1 ∩ u ⁻¹' Ici ρ) with hts
    have hts0 : 0 ≤ ts := hmem.1.1
    have huts : ρ ≤ u ts := hmem.2
    have hbelow : ∀ t, 0 ≤ t → t < ts → u t < ρ := by
      intro t ht htl
      by_contra hge
      have hin : t ∈ Icc 0 t1 ∩ u ⁻¹' Ici ρ := ⟨⟨ht, le_trans htl.le hmem.1.2⟩, not_lt.mp hge⟩
      have := csInf_le hcompact.bddBelow hin
      linarith
    have htspos : 0 < ts := by
      rcases hts0.lt_or_eq with h | h
      · exact h
      · rw [← h] at huts; linarith
    have hle : ∀ t, 0 ≤ t → t < ts → u t ≤ ρ' := fun t ht htl =>
      hstep t ht (fun s hs hst => (hbelow s hs (lt_of_le_of_lt hst htl)).le) t ht le_rfl
    obtain ⟨δ, hδ, hcontδ⟩ := Metric.continuousAt_iff.mp (hc ts hts0) (ρ - ρ') (by linarith)
    have hs0 : 0 ≤ max (ts - δ / 2) 0 := le_max_right _ _
    have hslt : max (ts - δ / 2) 0 < ts := max_lt (by linarith) htspos
    have hdist : dist (max (ts - δ / 2) 0) ts < δ := by
      rw [Real.dist_eq, abs_lt]
      constructor
      · have := le_max_left (ts - δ / 2) 0
        linarith
      · linarith
    have h1 := hcontδ hdist
    rw [Real.dist_eq, abs_lt] at h1
    have h2 := hle _ hs0 hslt
    linarith [h1.1]
  exact fun t ht => hstep t ht (fun s hs _ => hall s hs) t ht le_rfl

/-- The mode written with the last coordinate rescaled. -/
theorem mode_eq_sum (k : ℕ) (d : ℝ) (ω : ℂ) (y : ℕ → ℝ) :
    mode k d ω y = ∑ j ∈ range (k + 2),
      ω ^ j * (if j = k + 1 then (y (k + 1) : ℂ) / (d : ℂ) else (y j : ℂ)) := by
  unfold mode
  rw [Finset.sum_range_succ (n := k + 1)]
  congr 1
  · refine Finset.sum_congr rfl (fun j hj => ?_)
    have : j ≠ k + 1 := by have := mem_range.mp hj; omega
    simp only [this, ↓reduceIte]
  · simp only [↓reduceIte]
    ring

set_option maxHeartbeats 1600000 in
/-- The bound that holds for as long as the equations are linear. -/
theorem stages_bound_on {k : ℕ} {b c d ρ g T : ℝ} (hb : 0 < b) (hd : 0 < d) (hg : 0 < g)
    (hG : c * d = g ^ (k + 2))
    {y : ℕ → ℝ → ℝ} (hs : IsStageSolution k b c d ρ y) (hreg : ∀ t, 0 ≤ t → t ≤ T → -ρ ≤ y k t) :
    ∀ t, 0 ≤ t → t ≤ T → ∀ l, l ≤ k + 1 → |y l t|
      ≤ (1 + d) * (1 + 1 / g) ^ (k + 1) * ((1 + g) ^ (k + 1) * (1 + 1 / d))
        * (∑ j ∈ range (k + 2), |y j 0|)
        * Real.exp (-(b * (1 - g * Real.cos (Real.pi / ((k + 2 : ℕ) : ℝ))) * t)) := by
  intro t ht htT l hl
  set n : ℕ := k + 2 with hn
  have hn0 : 0 < n := by omega
  set μ : ℝ := b * (1 - g * Real.cos (Real.pi / (n : ℝ))) with hμ
  set ζ : ℂ := Complex.exp (2 * Real.pi * Complex.I / n) with hζdef
  have hζ : IsPrimitiveRoot ζ n := Complex.isPrimitiveRoot_exp n hn0.ne'
  have hζnorm : ∀ i : ℕ, ‖ζ ^ i‖ = 1 := by
    intro i
    have h1 : ‖ζ‖ ^ n = 1 := by rw [← norm_pow, hζ.pow_eq_one, norm_one]
    have h2 : ‖ζ‖ = 1 := (pow_eq_one_iff_of_nonneg (norm_nonneg ζ) hn0.ne').mp h1
    rw [norm_pow, h2, one_pow]
  set ω : ℕ → ℂ := fun i => root0 n g * ζ ^ i with hωdef
  have hωpow : ∀ i, ω i ^ n = -((c * d : ℝ) : ℂ) := by
    intro i
    show (root0 n g * ζ ^ i) ^ n = _
    rw [mul_pow, root0_pow hn0, ← pow_mul, mul_comm i n, pow_mul, hζ.pow_eq_one, one_pow, mul_one, hG]
  have hωnorm : ∀ i, ‖ω i‖ = g := by
    intro i
    show ‖root0 n g * ζ ^ i‖ = g
    rw [norm_mul, root0_norm _ hg.le, hζnorm, mul_one]
  have hωre : ∀ i, (ω i).re ≤ g * Real.cos (Real.pi / (n : ℝ)) := by
    intro i
    have h := Crowding.re_le_of_pow_eq (n := n) hn0 (b := 1) (g := g) one_pos hg (w := ω i) (by
      rw [hωpow i, hG]; push_cast; ring)
    simpa using h
  set Cg : ℝ := (1 + g) ^ (k + 1) * (1 + 1 / d) with hCg
  set s0 : ℝ := ∑ j ∈ range (k + 2), |y j 0| with hs0
  have hs00 : 0 ≤ s0 := Finset.sum_nonneg (fun j _ => abs_nonneg _)
  -- each mode has decayed
  have hmode : ∀ i, ‖mode k d (ω i) (fun j => y j t)‖ ≤ Cg * s0 * Real.exp (-(μ * t)) := by
    intro i
    have h1 := mode_norm hd.ne' (hωpow i) (fun s hs0' _ => hs.1 s hs0')
      (fun j hj s hs0' _ => hs.2.1 j hj s hs0') (linear_last hs hreg) t ht htT
    have h2 := mode_le (k := k) hd hg.le (hωnorm i) (fun j => y j 0)
    have h3 : Real.exp (b * ((ω i).re - 1) * t) ≤ Real.exp (-(μ * t)) := by
      apply Real.exp_le_exp.mpr
      have := hωre i
      rw [hμ]
      nlinarith [mul_nonneg hb.le ht]
    rw [h1]
    calc Real.exp (b * ((ω i).re - 1) * t) * ‖mode k d (ω i) (fun j => y j 0)‖
        ≤ Real.exp (-(μ * t)) * (Cg * s0) :=
          mul_le_mul h3 h2 (norm_nonneg _) (Real.exp_pos _).le
      _ = Cg * s0 * Real.exp (-(μ * t)) := by ring
  -- recover the coordinate
  set a : ℕ → ℂ := fun j => if j = k + 1 then (y (k + 1) t : ℂ) / (d : ℂ) else (y j t : ℂ) with ha
  have hinv := fourier_inv (root0 n g) ζ hζ a (l := l) (by omega)
  have hsum : ∀ i ∈ range n, ∑ j ∈ range n, (root0 n g * ζ ^ i) ^ j * a j
      = mode k d (ω i) (fun j => y j t) := by
    intro i _
    rw [mode_eq_sum]
  have hE0 : 0 ≤ Cg * s0 * Real.exp (-(μ * t)) := by rw [hCg]; positivity
  have hnormle : ‖(n : ℂ) * root0 n g ^ n * a l‖ ≤ n * (g ^ (n - l) * (Cg * s0 * Real.exp (-(μ * t)))) := by
    rw [← hinv]
    refine le_trans (norm_sum_le _ _) ?_
    calc ∑ i ∈ range n, ‖(root0 n g * ζ ^ i) ^ (n - l) * ∑ j ∈ range n, (root0 n g * ζ ^ i) ^ j * a j‖
        ≤ ∑ _i ∈ range n, g ^ (n - l) * (Cg * s0 * Real.exp (-(μ * t))) := by
          refine Finset.sum_le_sum (fun i hi => ?_)
          rw [norm_mul, norm_pow, hsum i hi]
          have : ‖root0 n g * ζ ^ i‖ = g := hωnorm i
          rw [this]
          exact mul_le_mul_of_nonneg_left (hmode i) (by positivity)
      _ = n * (g ^ (n - l) * (Cg * s0 * Real.exp (-(μ * t)))) := by
          rw [Finset.sum_const, card_range, nsmul_eq_mul]
  have hlhs : ‖(n : ℂ) * root0 n g ^ n * a l‖ = n * g ^ n * ‖a l‖ := by
    rw [norm_mul, norm_mul, norm_pow, root0_norm _ hg.le, Complex.norm_natCast]
  rw [hlhs] at hnormle
  have hgl : g ^ n = g ^ (n - l) * g ^ l := by rw [← pow_add]; congr 1; omega
  have hnpos : (0 : ℝ) < n := Nat.cast_pos.mpr hn0
  have hal : g ^ l * ‖a l‖ ≤ Cg * s0 * Real.exp (-(μ * t)) := by
    have h1 : (n : ℝ) * g ^ (n - l) * (g ^ l * ‖a l‖)
        ≤ (n : ℝ) * g ^ (n - l) * (Cg * s0 * Real.exp (-(μ * t))) := by
      rw [hgl] at hnormle
      nlinarith
    exact le_of_mul_le_mul_left h1 (by positivity)
  have hglinv : 1 ≤ g ^ l * (1 + 1 / g) ^ (k + 1) := by
    have hg1 : 0 < 1 / g := by positivity
    have h1 : (1 : ℝ) ≤ (1 + 1 / g) := by linarith
    have h2 : (1 + 1 / g) ^ l ≤ (1 + 1 / g) ^ (k + 1) := pow_le_pow_right₀ h1 hl
    have h3 : 1 ≤ g ^ l * (1 + 1 / g) ^ l := by
      rw [← mul_pow]
      have : g * (1 + 1 / g) = g + 1 := by field_simp
      rw [this]
      exact one_le_pow₀ (by linarith)
    calc (1 : ℝ) ≤ g ^ l * (1 + 1 / g) ^ l := h3
      _ ≤ g ^ l * (1 + 1 / g) ^ (k + 1) := mul_le_mul_of_nonneg_left h2 (by positivity)
  have hal2 : ‖a l‖ ≤ (1 + 1 / g) ^ (k + 1) * (Cg * s0 * Real.exp (-(μ * t))) := by
    have h1 : ‖a l‖ ≤ g ^ l * (1 + 1 / g) ^ (k + 1) * ‖a l‖ := le_mul_of_one_le_left (norm_nonneg _) hglinv
    have h2 : g ^ l * (1 + 1 / g) ^ (k + 1) * ‖a l‖ = (1 + 1 / g) ^ (k + 1) * (g ^ l * ‖a l‖) := by ring
    rw [h2] at h1
    exact le_trans h1 (mul_le_mul_of_nonneg_left hal (by positivity))
  have hy : |y l t| ≤ (1 + d) * ‖a l‖ := by
    by_cases h : l = k + 1
    · have e : a l = (y (k + 1) t : ℂ) / (d : ℂ) := by simp only [ha, h, ↓reduceIte]
      rw [e, norm_div, Complex.norm_real, Complex.norm_real, Real.norm_eq_abs, Real.norm_eq_abs,
        abs_of_pos hd, h]
      have h1 : |y (k + 1) t| = d * (|y (k + 1) t| / d) := by field_simp
      have h2 : 0 ≤ |y (k + 1) t| / d := by positivity
      nlinarith
    · have e : a l = (y l t : ℂ) := by simp only [ha, h, ↓reduceIte]
      rw [e, Complex.norm_real, Real.norm_eq_abs]
      nlinarith [abs_nonneg (y l t)]
  calc |y l t| ≤ (1 + d) * ‖a l‖ := hy
    _ ≤ (1 + d) * ((1 + 1 / g) ^ (k + 1) * (Cg * s0 * Real.exp (-(μ * t)))) :=
      mul_le_mul_of_nonneg_left hal2 (by positivity)
    _ = (1 + d) * (1 + 1 / g) ^ (k + 1) * Cg * s0 * Real.exp (-(μ * t)) := by ring

/-- **Proposition 7 for any number of lags, stable side, for the equations themselves.** With `k + 2` equal
lags and gain `G = c d = g^{k+2}`, if `g cos(π / (k + 2)) < 1` there are `δ₀ > 0`, `A` and `μ > 0` such that
every solution that starts within `δ₀` of the plateau in each coordinate satisfies
`|y_l(t)| ≤ A (∑_j |y_j(0)|) e^{-μ t}` for every coordinate and all `t ≥ 0`. -/
theorem stages_stable {k : ℕ} {b c d ρ g : ℝ} (hb : 0 < b) (hd : 0 < d) (hρ : 0 < ρ) (hg : 0 < g)
    (hG : c * d = g ^ (k + 2)) (hcos : g * Real.cos (Real.pi / ((k + 2 : ℕ) : ℝ)) < 1) :
    ∃ δ0 A μ : ℝ, 0 < δ0 ∧ 0 ≤ A ∧ 0 < μ ∧
      ∀ y : ℕ → ℝ → ℝ, IsStageSolution k b c d ρ y → (∀ j, j ≤ k + 1 → |y j 0| < δ0) →
        ∀ t, 0 ≤ t → ∀ l, l ≤ k + 1 → |y l t| ≤ A * (∑ j ∈ range (k + 2), |y j 0|) * Real.exp (-(μ * t)) := by
  set A : ℝ := (1 + d) * (1 + 1 / g) ^ (k + 1) * ((1 + g) ^ (k + 1) * (1 + 1 / d)) with hA
  have hA0 : 0 < A := by rw [hA]; positivity
  set μ : ℝ := b * (1 - g * Real.cos (Real.pi / ((k + 2 : ℕ) : ℝ))) with hμ
  have hμ0 : 0 < μ := mul_pos hb (by linarith)
  set δ0 : ℝ := ρ / (2 * A * (k + 2 : ℕ)) with hδ0
  have hδ0pos : 0 < δ0 := by rw [hδ0]; positivity
  refine ⟨δ0, A, μ, hδ0pos, hA0.le, hμ0, fun y hs hinit => ?_⟩
  set s0 : ℝ := ∑ j ∈ range (k + 2), |y j 0| with hs0
  have hs0le : A * s0 ≤ ρ / 2 := by
    have h1 : s0 ≤ ∑ _j ∈ range (k + 2), δ0 :=
      Finset.sum_le_sum (fun j hj => (hinit j (by have := mem_range.mp hj; omega)).le)
    rw [Finset.sum_const, card_range, nsmul_eq_mul] at h1
    have h2 : A * ((k + 2 : ℕ) * δ0) = ρ / 2 := by rw [hδ0]; field_simp
    have h3 := mul_le_mul_of_nonneg_left h1 hA0.le
    linarith
  have hs00 : 0 ≤ s0 := Finset.sum_nonneg (fun j _ => abs_nonneg _)
  have hyk0 : |y k 0| ≤ ρ / 2 := by
    have h1 : |y k 0| < δ0 := hinit k (by omega)
    have h2 : δ0 ≤ ρ / 2 := by
      rw [hδ0, div_le_div_iff₀ (by positivity) (by positivity)]
      have h3 : (1 : ℝ) ≤ A := by
        rw [hA]
        have a1 : (1 : ℝ) ≤ 1 + d := by linarith
        have hg1 : 0 < 1 / g := by positivity
        have a2 : (1 : ℝ) ≤ (1 + 1 / g) ^ (k + 1) := one_le_pow₀ (by linarith)
        have a3 : (1 : ℝ) ≤ (1 + g) ^ (k + 1) := one_le_pow₀ (by linarith)
        have hd1 : 0 < 1 / d := by positivity
        have a4 : (1 : ℝ) ≤ 1 + 1 / d := by linarith
        exact one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le a1 a2)
          (one_le_mul_of_one_le_of_one_le a3 a4)
      have h4 : (2 : ℝ) ≤ ((k + 2 : ℕ) : ℝ) := by push_cast; linarith [Nat.cast_nonneg (α := ℝ) k]
      have h5 : (1 : ℝ) * 2 ≤ A * ((k + 2 : ℕ) : ℝ) := mul_le_mul h3 h4 (by norm_num) (by linarith)
      have h6 := mul_le_mul_of_nonneg_left h5 hρ.le
      nlinarith
    linarith
  have hcont : ∀ t, 0 ≤ t → ContinuousAt (fun t => -y k t) t := by
    intro t ht
    rcases Nat.eq_zero_or_pos k with h | h
    · subst h; exact (hs.1 t ht).continuousAt.neg
    · obtain ⟨j, rfl⟩ : ∃ j, k = j + 1 := ⟨k - 1, by omega⟩
      exact (hs.2.1 j (by omega) t ht).continuousAt.neg
  have htrap := trap (u := fun t => -y k t) (ρ := ρ) (ρ' := ρ / 2) (by linarith) hcont
    (by have := (abs_le.mp hyk0).1; show -y k 0 ≤ ρ / 2; linarith)
    (fun T hT hreg t ht htT => by
      have hreg' : ∀ s, 0 ≤ s → s ≤ T → -ρ ≤ y k s := fun s hs0' hsT => by
        have := hreg s hs0' hsT
        show -ρ ≤ y k s
        linarith
      have hb' := stages_bound_on hb hd hg hG hs hreg' t ht htT k (by omega)
      have he : Real.exp (-(μ * t)) ≤ 1 := by
        rw [← Real.exp_zero]; exact Real.exp_le_exp.mpr (by nlinarith [mul_nonneg hμ0.le ht])
      have h1 : A * s0 * Real.exp (-(μ * t)) ≤ A * s0 := by
        have : 0 ≤ A * s0 := by positivity
        nlinarith
      have := (abs_le.mp (le_trans hb' h1)).1
      show -y k t ≤ ρ / 2
      linarith)
  intro t ht l hl
  have hreg : ∀ s, 0 ≤ s → s ≤ t → -ρ ≤ y k s := fun s hs0' _ => by
    have := htrap s hs0'
    have h2 : -y k s ≤ ρ / 2 := this
    linarith
  exact stages_bound_on hb hd hg hG hs hreg t ht le_rfl l hl

end Crowding.StagesN
