/-
Crowding Out the Good: solutions exist for all time.

Every theorem in the other files that starts "take any solution" is about something that exists:

- `global_solution`: if the right-hand side of x' = v(x) is Lipschitz, there is a solution through every point,
  defined for all real times. Mathlib has the local theorem (Picard-Lindelöf); here the local solutions, which
  for a Lipschitz right-hand side all last at least 1/(K+1), are joined end to end.
- `chase_solution_exists`, `headcount_solution_exists`, `direct_solution_exists`, `two_stage_solution_exists`:
  the chase equations, the headcount equations and the two other versions of the headcount model used for the
  gain rule have a solution for all time from every start, for all values of the parameters.
- `delay_solution_exists`: so does the equation with delayed reputation (Proposition 5), from every continuous
  history, by the method of steps.

Checked with Lean 4.36.0 and Mathlib v4.36.0:   lake build Existence
-/
import Mathlib.Analysis.ODE.PicardLindelof
import Mathlib.Analysis.ODE.ExistUnique
import Mathlib.Analysis.Calculus.Deriv.Shift
import Mathlib.Analysis.Calculus.Deriv.Prod
import Mathlib.Analysis.SpecialFunctions.Trigonometric.DerivHyp
import Mathlib.MeasureTheory.Integral.IntervalIntegral.FundThmCalculus
import Mathlib.MeasureTheory.Integral.DominatedConvergence
import Mathlib.Analysis.SpecialFunctions.ExpDeriv
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Ring
import Mathlib.Tactic.FinCases
import ChaseConditions

open Set Metric Filter Topology
open scoped NNReal

namespace Crowding.Existence

section General

variable {E : Type*} [NormedAddCommGroup E] [NormedSpace ℝ E]

/-- The length of time for which the local theorem gives a solution, the same from every start. -/
noncomputable def step (K : ℝ≥0) : ℝ := 1 / ((K : ℝ) + 1)

theorem step_pos (K : ℝ≥0) : 0 < step K := by unfold step; positivity

/-- A solution through `x` at time `s`, on the window of radius `step K` around `s`. -/
theorem local_solution [CompleteSpace E] {v : E → E} {K : ℝ≥0} (hv : LipschitzWith K v) (x : E) (s : ℝ) :
    ∃ γ : ℝ → E, γ s = x ∧ ∀ t ∈ Ioo (s - step K) (s + step K), HasDerivAt γ (v (γ t)) t := by
  have hε0 : 0 < step K := step_pos K
  have h0 : (0 : ℝ) ∈ Icc (-step K) (step K) := ⟨by linarith, hε0.le⟩
  have hPL : IsPicardLindelof (fun _ : ℝ => v) (tmin := -step K) (tmax := step K) ⟨0, h0⟩ x
      (‖v x‖₊ + 1) 0 ((1 + K) * (‖v x‖₊ + 1)) K := by
    refine ⟨fun t _ => hv.lipschitzOnWith, fun y _ => continuousOn_const, ?_, ?_⟩
    · intro t _ y hy
      have h1 : ‖v y - v x‖ ≤ K * ‖y - x‖ := by
        simpa [dist_eq_norm] using hv.dist_le_mul y x
      have h2 : ‖y - x‖ ≤ ‖v x‖ + 1 := by
        have := mem_closedBall.mp hy
        rw [dist_eq_norm] at this
        simpa using this
      have h3 : ‖v y‖ ≤ ‖v x‖ + ‖v y - v x‖ := by
        calc ‖v y‖ = ‖v x + (v y - v x)‖ := by congr 1; abel
          _ ≤ _ := norm_add_le _ _
      have hK : (0 : ℝ) ≤ K := K.coe_nonneg
      have h4 := mul_le_mul_of_nonneg_left h2 hK
      push_cast
      nlinarith [norm_nonneg (v x), norm_nonneg (y - x)]
    · push_cast
      simp only [sub_zero, zero_sub, neg_neg, max_self]
      unfold step
      have hK : (0 : ℝ) ≤ K := K.coe_nonneg
      have : (1 + (K : ℝ)) * (‖v x‖ + 1) * (1 / ((K : ℝ) + 1)) = ‖v x‖ + 1 := by field_simp; ring
      linarith
  obtain ⟨γ, hγ0, hγ⟩ := hPL.exists_eq_forall_mem_Icc_hasDerivWithinAt₀
  refine ⟨fun t => γ (t - s), by simpa using hγ0, fun t ht => ?_⟩
  have ht' : t - s ∈ Ioo (-step K) (step K) := ⟨by linarith [ht.1], by linarith [ht.2]⟩
  have h := (hγ (t - s) (Ioo_subset_Icc_self ht')).hasDerivAt (Icc_mem_nhds ht'.1 ht'.2)
  exact HasDerivAt.comp_sub_const t s h

/-- Two solutions on an interval that agree at one moment agree throughout. -/
theorem eqOn_of_solutions {v : E → E} {K : ℝ≥0} (hv : LipschitzWith K v) {f g : ℝ → E} {a b t₀ : ℝ}
    (ht : t₀ ∈ Ioo a b) (hf : ∀ t ∈ Ioo a b, HasDerivAt f (v (f t)) t)
    (hg : ∀ t ∈ Ioo a b, HasDerivAt g (v (g t)) t) (h : f t₀ = g t₀) : EqOn f g (Ioo a b) :=
  ODE_solution_unique_of_mem_Ioo (v := fun _ => v) (s := fun _ => univ)
    (fun _ _ => hv.lipschitzOnWith) ht (fun t ht => ⟨hf t ht, trivial⟩)
    (fun t ht => ⟨hg t ht, trivial⟩) h

/-- A solution on `(-T, T)` can be continued to `(-T - ε/2, T + ε/2)`, with `ε = step K`. -/
theorem extend_solution [CompleteSpace E] {v : E → E} {K : ℝ≥0} (hv : LipschitzWith K v) {x : E} {T : ℝ}
    (hT : step K ≤ T)
    (h : ∃ γ : ℝ → E, γ 0 = x ∧ ∀ t ∈ Ioo (-T) T, HasDerivAt γ (v (γ t)) t) :
    ∃ γ : ℝ → E, γ 0 = x ∧
      ∀ t ∈ Ioo (-(T + step K / 2)) (T + step K / 2), HasDerivAt γ (v (γ t)) t := by
  obtain ⟨γ, hγ0, hγ⟩ := h
  have hε := step_pos K
  set ε := step K with hεdef
  set tR : ℝ := T - ε / 2 with htR
  set tL : ℝ := -(T - ε / 2) with htL
  obtain ⟨gR, hgR0, hgR⟩ := local_solution hv (γ tR) tR
  obtain ⟨gL, hgL0, hgL⟩ := local_solution hv (γ tL) tL
  have agreeR : EqOn γ gR (Ioo (tR - ε / 2) T) :=
    eqOn_of_solutions hv (t₀ := tR) ⟨by linarith, by linarith⟩
      (fun t ht => hγ t ⟨by linarith [ht.1], ht.2⟩)
      (fun t ht => hgR t ⟨by linarith [ht.1], by linarith [ht.2]⟩) hgR0.symm
  have agreeL : EqOn γ gL (Ioo (-T) (tL + ε / 2)) :=
    eqOn_of_solutions hv (t₀ := tL) ⟨by linarith, by linarith⟩
      (fun t ht => hγ t ⟨ht.1, by linarith [ht.2]⟩)
      (fun t ht => hgL t ⟨by linarith [ht.1], by linarith [ht.2]⟩) hgL0.symm
  set G : ℝ → E := fun t => if t ≤ tL then gL t else if t < tR then γ t else gR t with hG
  refine ⟨G, ?_, fun t ht => ?_⟩
  · have h1 : ¬ ((0 : ℝ) ≤ tL) := by rw [htL]; intro h; linarith
    have h2 : (0 : ℝ) < tR := by rw [htR]; linarith
    simp only [hG, h1, h2, ite_false, ite_true]
    exact hγ0
  · rcases le_or_gt t tL with h1 | h1
    · -- near t the glued curve is gL
      have hmem : Ioo (-(T + ε / 2)) (tL + ε / 2) ∈ 𝓝 t := Ioo_mem_nhds ht.1 (by linarith)
      have heq : G =ᶠ[𝓝 t] gL := by
        refine Filter.eventuallyEq_of_mem hmem (fun s hs => ?_)
        by_cases h2 : s ≤ tL
        · simp only [hG, h2, ite_true]
        · have h3 : s < tR := by linarith [hs.2]
          simp only [hG, h2, h3, ite_false, ite_true]
          exact agreeL ⟨by linarith [not_le.mp h2], hs.2⟩
      have hd := hgL t ⟨by linarith [ht.1], by linarith⟩
      have hval : G t = gL t := by
        simp only [hG, h1, ite_true]
      rw [hval]
      exact hd.congr_of_eventuallyEq heq
    · rcases lt_or_ge t tR with h2 | h2
      · have hmem : Ioo tL tR ∈ 𝓝 t := Ioo_mem_nhds h1 h2
        have heq : G =ᶠ[𝓝 t] γ := by
          refine Filter.eventuallyEq_of_mem hmem (fun s hs => ?_)
          have h3 : ¬ (s ≤ tL) := not_le.mpr hs.1
          simp only [hG, h3, hs.2, ite_false, ite_true]
        have hd := hγ t ⟨by linarith, by linarith⟩
        have hval : G t = γ t := by
          simp only [hG, not_le.mpr h1, h2, ite_false, ite_true]
        rw [hval]
        exact hd.congr_of_eventuallyEq heq
      · have hmem : Ioo (tR - ε / 2) (T + ε / 2) ∈ 𝓝 t := Ioo_mem_nhds (by linarith) ht.2
        have heq : G =ᶠ[𝓝 t] gR := by
          refine Filter.eventuallyEq_of_mem hmem (fun s hs => ?_)
          have h3 : ¬ (s ≤ tL) := by
            intro h; linarith [hs.1]
          by_cases h4 : s < tR
          · simp only [hG, h3, h4, ite_false, ite_true]
            exact agreeR ⟨hs.1, by linarith⟩
          · simp only [hG, h3, h4, ite_false]
        have hd := hgR t ⟨by linarith, by linarith [ht.2]⟩
        have hval : G t = gR t := by
          simp only [hG, not_le.mpr h1, not_lt.mpr h2, ite_false]
        rw [hval]
        exact hd.congr_of_eventuallyEq heq

/-- A solution exists on every bounded window around time zero. -/
theorem solution_on_window [CompleteSpace E] {v : E → E} {K : ℝ≥0} (hv : LipschitzWith K v) (x : E) (n : ℕ) :
    ∃ γ : ℝ → E, γ 0 = x ∧
      ∀ t ∈ Ioo (-(step K + n * (step K / 2))) (step K + n * (step K / 2)),
        HasDerivAt γ (v (γ t)) t := by
  induction n with
  | zero =>
    obtain ⟨γ, h0, h⟩ := local_solution hv x 0
    exact ⟨γ, h0, fun t ht => h t ⟨by simpa using ht.1, by simpa using ht.2⟩⟩
  | succ n ih =>
    have hε := step_pos K
    have hT : step K ≤ step K + n * (step K / 2) := by
      have : (0 : ℝ) ≤ n * (step K / 2) := by positivity
      linarith
    obtain ⟨γ, h0, h⟩ := extend_solution hv hT ih
    refine ⟨γ, h0, fun t ht => h t ⟨?_, ?_⟩⟩
    · have := ht.1; push_cast at this; linarith
    · have := ht.2; push_cast at this; linarith

/-- **Solutions exist for all time.** If the right-hand side `v` is Lipschitz, then through every point there
is a solution of `γ' = v (γ)` defined for all real times. -/
theorem global_solution [CompleteSpace E] {v : E → E} {K : ℝ≥0} (hv : LipschitzWith K v) (x : E) :
    ∃ γ : ℝ → E, γ 0 = x ∧ ∀ t, HasDerivAt γ (v (γ t)) t := by
  have hε := step_pos K
  -- a solution on (-(n+1), n+1) for every n
  have hwin : ∀ n : ℕ, ∃ γ : ℝ → E, γ 0 = x ∧
      ∀ t ∈ Ioo (-((n : ℝ) + 1)) ((n : ℝ) + 1), HasDerivAt γ (v (γ t)) t := by
    intro n
    obtain ⟨k, hk⟩ := exists_nat_ge (((n : ℝ) + 1) / (step K / 2))
    obtain ⟨γ, h0, h⟩ := solution_on_window hv x k
    have hk' : (n : ℝ) + 1 ≤ k * (step K / 2) := by
      rwa [div_le_iff₀ (by positivity)] at hk
    exact ⟨γ, h0, fun t ht => h t ⟨by linarith [ht.1], by linarith [ht.2]⟩⟩
  choose f hf0 hf using hwin
  have agree : ∀ n m : ℕ, n ≤ m → EqOn (f n) (f m) (Ioo (-((n : ℝ) + 1)) ((n : ℝ) + 1)) := by
    intro n m hnm
    have hnm' : (n : ℝ) ≤ m := Nat.cast_le.mpr hnm
    have hn0 : (0 : ℝ) ≤ n := Nat.cast_nonneg n
    exact eqOn_of_solutions hv (t₀ := 0) ⟨by linarith, by linarith⟩ (hf n)
      (fun t ht => hf m t ⟨by linarith [ht.1], by linarith [ht.2]⟩) ((hf0 n).trans (hf0 m).symm)
  refine ⟨fun t => f ⌈|t|⌉₊ t, ?_, fun t => ?_⟩
  · simp [hf0]
  · set N : ℕ := ⌈|t|⌉₊ + 1 with hN
    have hceil : |t| ≤ (⌈|t|⌉₊ : ℝ) := Nat.le_ceil _
    have hmem : Ioo (t - 1) (t + 1) ∈ 𝓝 t := Ioo_mem_nhds (by linarith) (by linarith)
    have heq : (fun s => f ⌈|s|⌉₊ s) =ᶠ[𝓝 t] f N := by
      refine Filter.eventuallyEq_of_mem hmem (fun s hs => ?_)
      have hs1 : |s| < |t| + 1 := by
        have h1 : |s - t| < 1 := abs_lt.mpr ⟨by linarith [hs.1], by linarith [hs.2]⟩
        have h2 : |s| ≤ |s - t| + |t| := by
          have := abs_add_le (s - t) t
          simpa using this
        linarith
      have hle : ⌈|s|⌉₊ ≤ N := by
        rw [hN]
        have h3 : |s| ≤ ((⌈|t|⌉₊ + 1 : ℕ) : ℝ) := by push_cast; linarith
        exact Nat.ceil_le.mpr h3
      have hsin : s ∈ Ioo (-((⌈|s|⌉₊ : ℝ) + 1)) ((⌈|s|⌉₊ : ℝ) + 1) := by
        have h4 : |s| ≤ (⌈|s|⌉₊ : ℝ) := Nat.le_ceil _
        have := abs_le.mp h4
        exact ⟨by linarith [this.1], by linarith [this.2]⟩
      exact agree _ _ hle hsin
    have htN : t ∈ Ioo (-((N : ℝ) + 1)) ((N : ℝ) + 1) := by
      have h5 : (N : ℝ) = (⌈|t|⌉₊ : ℝ) + 1 := by rw [hN]; push_cast; ring
      have := abs_le.mp hceil
      exact ⟨by linarith [this.1], by linarith [this.2]⟩
    have hval : f ⌈|t|⌉₊ t = f N t :=
      agree _ _ (by rw [hN]; exact Nat.le_succ _)
        (by
          have := abs_le.mp hceil
          exact ⟨by linarith [this.1], by linarith [this.2]⟩)
    show HasDerivAt (fun s => f ⌈|s|⌉₊ s) (v (f ⌈|t|⌉₊ t)) t
    rw [hval]
    exact (hf N t htN).congr_of_eventuallyEq heq

end General

/-! ## The models of the paper -/

theorem abs_lin {k1 k2 u w D1 D2 : ℝ} (hu : |u| ≤ D1) (hw : |w| ≤ D2) :
    |k1 * u - k2 * w| ≤ |k1| * D1 + |k2| * D2 := by
  have h1 : |k1 * u - k2 * w| ≤ |k1 * u| + |k2 * w| := by
    have := abs_add_le (k1 * u) (-(k2 * w))
    rwa [abs_neg, ← sub_eq_add_neg] at this
  rw [abs_mul, abs_mul] at h1
  have h2 := mul_le_mul_of_nonneg_left hu (abs_nonneg k1)
  have h3 := mul_le_mul_of_nonneg_left hw (abs_nonneg k2)
  linarith

/-- The right-hand side of the chase equations, on triples `(x, z, y)`. -/
noncomputable def chaseField (a bI bF β βF κ γ : ℝ) (p : Fin 3 → ℝ) : Fin 3 → ℝ :=
  ![bI * (Real.tanh (β * (κ * p 0 - γ * p 2)) - p 0), a * (p 0 - p 1),
    bF * (Real.tanh (βF * p 1) - p 2)]

theorem chaseField_lipschitz (a bI bF β βF κ γ : ℝ) :
    ∃ K : ℝ≥0, LipschitzWith K (chaseField a bI bF β βF κ γ) := by
  have hC : 0 ≤ |bI| * (|β| * (|κ| + |γ|) + 1) + |a| * 2 + |bF| * (|βF| + 1) := by positivity
  refine ⟨Real.toNNReal (|bI| * (|β| * (|κ| + |γ|) + 1) + |a| * 2 + |bF| * (|βF| + 1)),
    LipschitzWith.of_dist_le_mul fun p q => ?_⟩
  rw [Real.coe_toNNReal _ hC]
  have hD : 0 ≤ dist p q := dist_nonneg
  have hd : ∀ i, |p i - q i| ≤ dist p q := fun i => by
    rw [← Real.dist_eq]; exact dist_le_pi_dist p q i
  have t1 : 0 ≤ |bI| * (|β| * (|κ| + |γ|) + 1) * dist p q := by positivity
  have t2 : 0 ≤ |a| * 2 * dist p q := by positivity
  have t3 : 0 ≤ |bF| * (|βF| + 1) * dist p q := by positivity
  rw [dist_pi_le_iff (mul_nonneg hC hD)]
  intro i
  rw [Real.dist_eq]
  fin_cases i
  · show |bI * (Real.tanh (β * (κ * p 0 - γ * p 2)) - p 0)
        - bI * (Real.tanh (β * (κ * q 0 - γ * q 2)) - q 0)| ≤ _
    have h1 := Conditions.tanh_lipschitz (β * (κ * p 0 - γ * p 2)) (β * (κ * q 0 - γ * q 2))
    have e1 : β * (κ * p 0 - γ * p 2) - β * (κ * q 0 - γ * q 2)
        = β * (κ * (p 0 - q 0) - γ * (p 2 - q 2)) := by ring
    rw [e1, abs_mul] at h1
    have h2 := abs_lin (k1 := κ) (k2 := γ) (hd 0) (hd 2)
    have h3 : |Real.tanh (β * (κ * p 0 - γ * p 2)) - Real.tanh (β * (κ * q 0 - γ * q 2))|
        ≤ |β| * (|κ| * dist p q + |γ| * dist p q) :=
      le_trans h1 (mul_le_mul_of_nonneg_left h2 (abs_nonneg β))
    have h4 := abs_lin (k1 := bI) (k2 := bI) h3 (hd 0)
    have e2 : bI * (Real.tanh (β * (κ * p 0 - γ * p 2)) - p 0)
        - bI * (Real.tanh (β * (κ * q 0 - γ * q 2)) - q 0)
        = bI * (Real.tanh (β * (κ * p 0 - γ * p 2)) - Real.tanh (β * (κ * q 0 - γ * q 2)))
          - bI * (p 0 - q 0) := by ring
    rw [e2]
    nlinarith
  · show |a * (p 0 - p 1) - a * (q 0 - q 1)| ≤ _
    have h4 := abs_lin (k1 := a) (k2 := a) (hd 0) (hd 1)
    have e2 : a * (p 0 - p 1) - a * (q 0 - q 1) = a * (p 0 - q 0) - a * (p 1 - q 1) := by ring
    rw [e2]
    nlinarith
  · show |bF * (Real.tanh (βF * p 1) - p 2) - bF * (Real.tanh (βF * q 1) - q 2)| ≤ _
    have h1 := Conditions.tanh_lipschitz (βF * p 1) (βF * q 1)
    have e1 : βF * p 1 - βF * q 1 = βF * (p 1 - q 1) := by ring
    rw [e1, abs_mul] at h1
    have h3 : |Real.tanh (βF * p 1) - Real.tanh (βF * q 1)| ≤ |βF| * dist p q :=
      le_trans h1 (mul_le_mul_of_nonneg_left (hd 1) (abs_nonneg βF))
    have h4 := abs_lin (k1 := bF) (k2 := bF) h3 (hd 2)
    have e2 : bF * (Real.tanh (βF * p 1) - p 2) - bF * (Real.tanh (βF * q 1) - q 2)
        = bF * (Real.tanh (βF * p 1) - Real.tanh (βF * q 1)) - bF * (p 2 - q 2) := by ring
    rw [e2]
    nlinarith

/-- **The chase equations have a solution for all time from every start**, for all values of the parameters. -/
theorem chase_solution_exists (a bI bF β βF κ γ x0 z0 y0 : ℝ) :
    ∃ x z y : ℝ → ℝ, x 0 = x0 ∧ z 0 = z0 ∧ y 0 = y0 ∧
      (∀ t, HasDerivAt x (bI * (Real.tanh (β * (κ * x t - γ * y t)) - x t)) t) ∧
      (∀ t, HasDerivAt z (a * (x t - z t)) t) ∧
      (∀ t, HasDerivAt y (bF * (Real.tanh (βF * z t) - y t)) t) := by
  obtain ⟨K, hK⟩ := chaseField_lipschitz a bI bF β βF κ γ
  obtain ⟨g, hg0, hg⟩ := global_solution hK ![x0, z0, y0]
  refine ⟨fun t => g t 0, fun t => g t 1, fun t => g t 2, by simp [hg0], by simp [hg0],
    by simp [hg0], fun t => ?_, fun t => ?_, fun t => ?_⟩
  · exact (hasDerivAt_pi.mp (hg t)) 0
  · exact (hasDerivAt_pi.mp (hg t)) 1
  · exact (hasDerivAt_pi.mp (hg t)) 2

/-- The same as a solution in the sense of `ChaseConditions.lean`, from any starting time. -/
theorem chase_isSolution_exists (a bI bF β βF κ γ x0 z0 y0 T0 : ℝ) :
    ∃ x z y : ℝ → ℝ, x 0 = x0 ∧ z 0 = z0 ∧ y 0 = y0 ∧
      Conditions.IsSolution a bI bF β βF κ γ T0 x z y := by
  obtain ⟨x, z, y, hx0, hz0, hy0, hx, hz, hy⟩ := chase_solution_exists a bI bF β βF κ γ x0 z0 y0
  exact ⟨x, z, y, hx0, hz0, hy0, ⟨fun t _ => hx t, fun t _ => hz t, fun t _ => hy t⟩⟩

/-- The right-hand side of the headcount equations, on pairs `(R, N)`. -/
noncomputable def headcountField (a b c d q0 u0 : ℝ) (p : Fin 2 → ℝ) : Fin 2 → ℝ :=
  ![a * (q0 - c * p 1 - p 0), b * (d * max (p 0 - u0) 0 - p 1)]

theorem headcountField_lipschitz (a b c d q0 u0 : ℝ) :
    ∃ K : ℝ≥0, LipschitzWith K (headcountField a b c d q0 u0) := by
  have hC : 0 ≤ |a| * (|c| + 1) + |b| * (|d| + 1) := by positivity
  refine ⟨Real.toNNReal (|a| * (|c| + 1) + |b| * (|d| + 1)),
    LipschitzWith.of_dist_le_mul fun p q => ?_⟩
  rw [Real.coe_toNNReal _ hC]
  have hD : 0 ≤ dist p q := dist_nonneg
  have hd : ∀ i, |p i - q i| ≤ dist p q := fun i => by
    rw [← Real.dist_eq]; exact dist_le_pi_dist p q i
  have t1 : 0 ≤ |a| * (|c| + 1) * dist p q := by positivity
  have t2 : 0 ≤ |b| * (|d| + 1) * dist p q := by positivity
  rw [dist_pi_le_iff (mul_nonneg hC hD)]
  intro i
  rw [Real.dist_eq]
  fin_cases i
  · show |a * (q0 - c * p 1 - p 0) - a * (q0 - c * q 1 - q 0)| ≤ _
    have h2 := abs_lin (k1 := c) (k2 := -1) (hd 1) (hd 0)
    rw [abs_neg, abs_one] at h2
    have h4 := abs_lin (k1 := -a) (k2 := 0) (w := 0) (D2 := 0) h2 (by simp)
    have e2 : a * (q0 - c * p 1 - p 0) - a * (q0 - c * q 1 - q 0)
        = -a * (c * (p 1 - q 1) - -1 * (p 0 - q 0)) - 0 * 0 := by ring
    rw [e2]
    rw [abs_neg] at h4
    nlinarith
  · show |b * (d * max (p 0 - u0) 0 - p 1) - b * (d * max (q 0 - u0) 0 - q 1)| ≤ _
    have h1 := abs_max_sub_max_le_abs (p 0 - u0) (q 0 - u0) 0
    have e1 : p 0 - u0 - (q 0 - u0) = p 0 - q 0 := by ring
    rw [e1] at h1
    have h2 := abs_lin (k1 := d) (k2 := 1) (le_trans h1 (hd 0)) (hd 1)
    rw [abs_one] at h2
    have h4 := abs_lin (k1 := b) (k2 := 0) (w := 0) (D2 := 0) h2 (by simp)
    have e2 : b * (d * max (p 0 - u0) 0 - p 1) - b * (d * max (q 0 - u0) 0 - q 1)
        = b * (d * (max (p 0 - u0) 0 - max (q 0 - u0) 0) - 1 * (p 1 - q 1)) - 0 * 0 := by ring
    rw [e2]
    nlinarith

/-- **The headcount equations have a solution for all time from every start**, for all values of the
parameters. -/
theorem headcount_solution_exists (a b c d q0 u0 R0 N0 : ℝ) :
    ∃ R N : ℝ → ℝ, R 0 = R0 ∧ N 0 = N0 ∧
      (∀ t, HasDerivAt R (a * (q0 - c * N t - R t)) t) ∧
      (∀ t, HasDerivAt N (b * (d * max (R t - u0) 0 - N t)) t) := by
  obtain ⟨K, hK⟩ := headcountField_lipschitz a b c d q0 u0
  obtain ⟨g, hg0, hg⟩ := global_solution hK ![R0, N0]
  refine ⟨fun t => g t 0, fun t => g t 1, by simp [hg0], by simp [hg0], fun t => ?_, fun t => ?_⟩
  · exact (hasDerivAt_pi.mp (hg t)) 0
  · exact (hasDerivAt_pi.mp (hg t)) 1

/-- **The equation with no lag in reputation has a solution for all time from every start** (the first case of
the gain rule). -/
theorem direct_solution_exists (b c d q0 u0 N0 : ℝ) :
    ∃ N : ℝ → ℝ, N 0 = N0 ∧
      ∀ t, HasDerivAt N (b * (d * max ((q0 - c * N t) - u0) 0 - N t)) t := by
  have hC : 0 ≤ |b| * (|d| * |c| + 1) := by positivity
  have hK : LipschitzWith (Real.toNNReal (|b| * (|d| * |c| + 1)))
      (fun N : ℝ => b * (d * max ((q0 - c * N) - u0) 0 - N)) := by
    refine LipschitzWith.of_dist_le_mul fun p q => ?_
    rw [Real.coe_toNNReal _ hC, Real.dist_eq, Real.dist_eq]
    have h1 := abs_max_sub_max_le_abs ((q0 - c * p) - u0) ((q0 - c * q) - u0) 0
    have e1 : q0 - c * p - u0 - (q0 - c * q - u0) = -c * (p - q) := by ring
    rw [e1, abs_mul, abs_neg] at h1
    have h2 := abs_lin (k1 := d) (k2 := 1) h1 (le_refl |p - q|)
    rw [abs_one] at h2
    have h4 := abs_lin (k1 := b) (k2 := 0) (w := 0) (D2 := 0) h2 (by simp)
    have e2 : b * (d * max (q0 - c * p - u0) 0 - p) - b * (d * max (q0 - c * q - u0) 0 - q)
        = b * (d * (max (q0 - c * p - u0) 0 - max (q0 - c * q - u0) 0) - 1 * (p - q)) - 0 * 0 := by
      ring
    rw [e2]
    nlinarith
  obtain ⟨g, hg0, hg⟩ := global_solution hK N0
  exact ⟨g, hg0, hg⟩

/-- The right-hand side of the equations with two stages of reputation, on triples `(R₁, R₂, N)`. -/
noncomputable def twoStageField (a1 a2 b c d q0 u0 : ℝ) (p : Fin 3 → ℝ) : Fin 3 → ℝ :=
  ![a1 * ((q0 - c * p 2) - p 0), a2 * (p 0 - p 1), b * (d * max (p 1 - u0) 0 - p 2)]

theorem twoStageField_lipschitz (a1 a2 b c d q0 u0 : ℝ) :
    ∃ K : ℝ≥0, LipschitzWith K (twoStageField a1 a2 b c d q0 u0) := by
  have hC : 0 ≤ |a1| * (|c| + 1) + |a2| * 2 + |b| * (|d| + 1) := by positivity
  refine ⟨Real.toNNReal (|a1| * (|c| + 1) + |a2| * 2 + |b| * (|d| + 1)),
    LipschitzWith.of_dist_le_mul fun p q => ?_⟩
  rw [Real.coe_toNNReal _ hC]
  have hD : 0 ≤ dist p q := dist_nonneg
  have hd : ∀ i, |p i - q i| ≤ dist p q := fun i => by
    rw [← Real.dist_eq]; exact dist_le_pi_dist p q i
  have t1 : 0 ≤ |a1| * (|c| + 1) * dist p q := by positivity
  have t2 : 0 ≤ |a2| * 2 * dist p q := by positivity
  have t3 : 0 ≤ |b| * (|d| + 1) * dist p q := by positivity
  rw [dist_pi_le_iff (mul_nonneg hC hD)]
  intro i
  rw [Real.dist_eq]
  fin_cases i
  · show |a1 * ((q0 - c * p 2) - p 0) - a1 * ((q0 - c * q 2) - q 0)| ≤ _
    have h2 := abs_lin (k1 := c) (k2 := -1) (hd 2) (hd 0)
    rw [abs_neg, abs_one] at h2
    have h4 := abs_lin (k1 := -a1) (k2 := 0) (w := 0) (D2 := 0) h2 (by simp)
    have e2 : a1 * ((q0 - c * p 2) - p 0) - a1 * ((q0 - c * q 2) - q 0)
        = -a1 * (c * (p 2 - q 2) - -1 * (p 0 - q 0)) - 0 * 0 := by ring
    rw [e2]
    rw [abs_neg] at h4
    nlinarith
  · show |a2 * (p 0 - p 1) - a2 * (q 0 - q 1)| ≤ _
    have h4 := abs_lin (k1 := a2) (k2 := a2) (hd 0) (hd 1)
    have e2 : a2 * (p 0 - p 1) - a2 * (q 0 - q 1) = a2 * (p 0 - q 0) - a2 * (p 1 - q 1) := by ring
    rw [e2]
    nlinarith
  · show |b * (d * max (p 1 - u0) 0 - p 2) - b * (d * max (q 1 - u0) 0 - q 2)| ≤ _
    have h1 := abs_max_sub_max_le_abs (p 1 - u0) (q 1 - u0) 0
    have e1 : p 1 - u0 - (q 1 - u0) = p 1 - q 1 := by ring
    rw [e1] at h1
    have h2 := abs_lin (k1 := d) (k2 := 1) (le_trans h1 (hd 1)) (hd 2)
    rw [abs_one] at h2
    have h4 := abs_lin (k1 := b) (k2 := 0) (w := 0) (D2 := 0) h2 (by simp)
    have e2 : b * (d * max (p 1 - u0) 0 - p 2) - b * (d * max (q 1 - u0) 0 - q 2)
        = b * (d * (max (p 1 - u0) 0 - max (q 1 - u0) 0) - 1 * (p 2 - q 2)) - 0 * 0 := by ring
    rw [e2]
    nlinarith

/-- **The equations with two stages of reputation have a solution for all time from every start.** -/
theorem two_stage_solution_exists (a1 a2 b c d q0 u0 r1 r2 N0 : ℝ) :
    ∃ R1 R2 N : ℝ → ℝ, R1 0 = r1 ∧ R2 0 = r2 ∧ N 0 = N0 ∧
      (∀ t, HasDerivAt R1 (a1 * ((q0 - c * N t) - R1 t)) t) ∧
      (∀ t, HasDerivAt R2 (a2 * (R1 t - R2 t)) t) ∧
      (∀ t, HasDerivAt N (b * (d * max (R2 t - u0) 0 - N t)) t) := by
  obtain ⟨K, hK⟩ := twoStageField_lipschitz a1 a2 b c d q0 u0
  obtain ⟨g, hg0, hg⟩ := global_solution hK ![r1, r2, N0]
  refine ⟨fun t => g t 0, fun t => g t 1, fun t => g t 2, by simp [hg0], by simp [hg0],
    by simp [hg0], fun t => ?_, fun t => ?_, fun t => ?_⟩
  · exact (hasDerivAt_pi.mp (hg t)) 0
  · exact (hasDerivAt_pi.mp (hg t)) 1
  · exact (hasDerivAt_pi.mp (hg t)) 2

/-! ## News that arrives late: the delay equation -/

section Delay

open intervalIntegral

/-- The method of steps. Start from the given history, held constant after time zero. At each step solve
`x' = b (G (previous step at t - τ) - x)` after time zero by the explicit formula. -/
noncomputable def delaySeq (b τ : ℝ) (G h : ℝ → ℝ) : ℕ → ℝ → ℝ
  | 0 => fun t => h (min t 0)
  | n + 1 => fun t => if t ≤ 0 then h t else
      Real.exp (-(b * t)) * (h 0 + ∫ s in (0 : ℝ)..t, b * Real.exp (b * s) * G (delaySeq b τ G h n (s - τ)))

variable {b τ : ℝ} {G h : ℝ → ℝ}

theorem delaySeq_continuous (hG : Continuous G) (hh : Continuous h) :
    ∀ n, Continuous (delaySeq b τ G h n) := by
  intro n
  induction n with
  | zero => exact hh.comp (continuous_id.min continuous_const)
  | succ n ih =>
    have hg : Continuous (fun s : ℝ => b * Real.exp (b * s) * G (delaySeq b τ G h n (s - τ))) :=
      (continuous_const.mul (Real.continuous_exp.comp (continuous_const.mul continuous_id))).mul
        (hG.comp (ih.comp (continuous_id.sub continuous_const)))
    have hprim : Continuous (fun t : ℝ =>
        ∫ s in (0 : ℝ)..t, b * Real.exp (b * s) * G (delaySeq b τ G h n (s - τ))) :=
      continuous_primitive (fun a b => hg.intervalIntegrable a b) 0
    have hform : Continuous (fun t : ℝ => Real.exp (-(b * t)) *
        (h 0 + ∫ s in (0 : ℝ)..t, b * Real.exp (b * s) * G (delaySeq b τ G h n (s - τ)))) :=
      (Real.continuous_exp.comp (continuous_const.mul continuous_id).neg).mul
        (continuous_const.add hprim)
    show Continuous (fun t : ℝ => if t ≤ 0 then h t else
      Real.exp (-(b * t)) * (h 0 + ∫ s in (0 : ℝ)..t, b * Real.exp (b * s) * G (delaySeq b τ G h n (s - τ))))
    apply Continuous.if_le hh hform continuous_id continuous_const
    intro t ht
    have ht' : t = 0 := ht
    rw [ht']
    simp

/-- Each step agrees with the one before up to time `n τ`. -/
theorem delaySeq_succ_eq : ∀ n : ℕ, ∀ t, t ≤ n * τ →
    delaySeq b τ G h (n + 1) t = delaySeq b τ G h n t := by
  intro n
  induction n with
  | zero =>
    intro t ht
    have ht' : t ≤ 0 := by simpa using ht
    show (if t ≤ 0 then h t else _) = h (min t 0)
    simp only [ht', ↓reduceIte, min_eq_left ht']
  | succ n ih =>
    intro t ht
    show (if t ≤ 0 then h t else _) = (if t ≤ 0 then h t else _)
    by_cases h0 : t ≤ 0
    · simp only [h0, ↓reduceIte]
    · simp only [h0, ↓reduceIte]
      have ht0 : 0 ≤ t := (not_le.mp h0).le
      congr 2
      apply integral_congr
      intro s hs
      rw [uIcc_of_le ht0] at hs
      have hs' : s - τ ≤ n * τ := by
        have : (↑(n + 1) : ℝ) * τ = n * τ + τ := by push_cast; ring
        linarith [hs.2]
      show b * Real.exp (b * s) * G (delaySeq b τ G h (n + 1) (s - τ))
        = b * Real.exp (b * s) * G (delaySeq b τ G h n (s - τ))
      rw [ih (s - τ) hs']

theorem delaySeq_eq_of_le (hτ : 0 < τ) {n m : ℕ} (hnm : n ≤ m) {t : ℝ} (ht : t ≤ n * τ) :
    delaySeq b τ G h m t = delaySeq b τ G h n t := by
  induction m, hnm using Nat.le_induction with
  | base => rfl
  | succ m hm ih =>
    have hm' : (n : ℝ) ≤ m := Nat.cast_le.mpr hm
    rw [delaySeq_succ_eq m t (le_trans ht (mul_le_mul_of_nonneg_right hm' hτ.le)), ih]

/-- **The delay equation has a solution for all time, from every continuous history.** For any speed `b`, any
delay `τ > 0`, any continuous response `G` and any continuous history `h` on `t ≤ 0`, there is a continuous `x`
that equals `h` up to time zero and obeys `x'(t) = b (G (x (t - τ)) - x t)` after it. -/
theorem delay_solution_exists_general (hτ : 0 < τ) (hG : Continuous G) (hh : Continuous h) :
    ∃ x : ℝ → ℝ, Continuous x ∧ (∀ t, t ≤ 0 → x t = h t) ∧
      ∀ t, 0 < t → HasDerivAt x (b * (G (x (t - τ)) - x t)) t := by
  set x : ℝ → ℝ := fun t => delaySeq b τ G h (⌈t / τ⌉₊ + 1) t with hx
  -- any later step gives the same value
  have key : ∀ t : ℝ, ∀ m : ℕ, ⌈t / τ⌉₊ + 1 ≤ m → delaySeq b τ G h m t = x t := by
    intro t m hm
    refine delaySeq_eq_of_le hτ hm ?_
    have h1 : t / τ ≤ (⌈t / τ⌉₊ : ℝ) := Nat.le_ceil _
    have h2 : t ≤ (⌈t / τ⌉₊ : ℝ) * τ := by rwa [div_le_iff₀ hτ] at h1
    push_cast
    nlinarith
  -- near every time, x is one fixed step
  have near : ∀ t : ℝ, ∀ s, s < t + τ → x s = delaySeq b τ G h (⌈t / τ⌉₊ + 3) s := by
    intro t s hs
    refine (key s _ ?_).symm
    have h1 : s / τ ≤ ((⌈t / τ⌉₊ + 1 : ℕ) : ℝ) := by
      have h2 : s / τ < t / τ + 1 := by
        rw [div_lt_iff₀ hτ]
        have : (t / τ + 1) * τ = t + τ := by field_simp
        linarith
      have h3 : t / τ ≤ (⌈t / τ⌉₊ : ℝ) := Nat.le_ceil _
      push_cast
      linarith
    have := Nat.ceil_le.mpr h1
    omega
  have hcont : Continuous x := by
    rw [continuous_iff_continuousAt]
    intro t
    have heq : x =ᶠ[𝓝 t] delaySeq b τ G h (⌈t / τ⌉₊ + 3) :=
      Filter.eventuallyEq_of_mem (Iio_mem_nhds (lt_add_of_pos_right t hτ)) (fun s hs => near t s hs)
    exact ((delaySeq_continuous hG hh _).continuousAt).congr heq.symm
  refine ⟨x, hcont, fun t ht => ?_, fun t ht => ?_⟩
  · have h1 : ⌈t / τ⌉₊ = 0 := Nat.ceil_eq_zero.mpr (div_nonpos_of_nonpos_of_nonneg ht hτ.le)
    show delaySeq b τ G h (⌈t / τ⌉₊ + 1) t = h t
    rw [h1]
    show (if t ≤ 0 then h t else _) = h t
    simp only [ht, ↓reduceIte]
  · set K : ℕ := ⌈t / τ⌉₊ + 2 with hK
    set g : ℝ → ℝ := fun s => b * Real.exp (b * s) * G (delaySeq b τ G h K (s - τ)) with hg
    have hgc : Continuous g :=
      (continuous_const.mul (Real.continuous_exp.comp (continuous_const.mul continuous_id))).mul
        (hG.comp ((delaySeq_continuous hG hh K).comp (continuous_id.sub continuous_const)))
    have heq : x =ᶠ[𝓝 t] fun s => Real.exp (-(b * s)) * (h 0 + ∫ u in (0 : ℝ)..s, g u) := by
      refine Filter.eventuallyEq_of_mem (Ioo_mem_nhds ht (lt_add_of_pos_right t hτ)) (fun s hs => ?_)
      rw [near t s hs.2]
      have hs0 : ¬ (s ≤ 0) := not_le.mpr hs.1
      show (if s ≤ 0 then h s else _) = _
      simp only [hs0, ↓reduceIte]
      rfl
    have hI : HasDerivAt (fun s => ∫ u in (0 : ℝ)..s, g u) (g t) t :=
      (hgc.integral_hasStrictDerivAt 0 t).hasDerivAt
    have hE : HasDerivAt (fun s : ℝ => Real.exp (-(b * s))) (Real.exp (-(b * t)) * (-(b * 1))) t :=
      (((hasDerivAt_id t).const_mul b).neg).exp
    have hform := hE.mul (hI.const_add (h 0))
    have hxt : x t = Real.exp (-(b * t)) * (h 0 + ∫ u in (0 : ℝ)..t, g u) := heq.eq_of_nhds
    have hxd : x (t - τ) = delaySeq b τ G h K (t - τ) := by
      refine (key (t - τ) K ?_).symm
      have h1 : (t - τ) / τ ≤ (⌈t / τ⌉₊ : ℝ) := by
        have h3 : t / τ ≤ (⌈t / τ⌉₊ : ℝ) := Nat.le_ceil _
        have h4 : (t - τ) / τ = t / τ - 1 := by field_simp
        linarith
      have := Nat.ceil_le.mpr h1
      omega
    refine (hform.congr_of_eventuallyEq heq).congr_deriv ?_
    rw [hxt, hxd]
    have e : Real.exp (-(b * t)) * Real.exp (b * t) = 1 := by
      rw [← Real.exp_add]; simp
    show Real.exp (-(b * t)) * (-(b * 1)) * (h 0 + ∫ u in (0 : ℝ)..t, g u)
        + Real.exp (-(b * t)) * (b * Real.exp (b * t) * G (delaySeq b τ G h K (t - τ)))
      = b * (G (delaySeq b τ G h K (t - τ)) - Real.exp (-(b * t)) * (h 0 + ∫ u in (0 : ℝ)..t, g u))
    linear_combination (b * G (delaySeq b τ G h K (t - τ))) * e

/-- **Old news (Proposition 5): the equation with delayed reputation has a solution for all time**, from every
continuous history of the crowd up to time zero. -/
theorem delay_solution_exists {b c d q0 u0 τ : ℝ} (hτ : 0 < τ) {h : ℝ → ℝ} (hh : Continuous h) :
    ∃ N : ℝ → ℝ, Continuous N ∧ (∀ t, t ≤ 0 → N t = h t) ∧
      ∀ t, 0 < t → HasDerivAt N (b * (d * max ((q0 - c * N (t - τ)) - u0) 0 - N t)) t :=
  delay_solution_exists_general (G := fun u => d * max ((q0 - c * u) - u0) 0) hτ
    (continuous_const.mul (((continuous_const.sub (continuous_const.mul continuous_id)).sub
      continuous_const).max continuous_const)) hh

end Delay

end Crowding.Existence
