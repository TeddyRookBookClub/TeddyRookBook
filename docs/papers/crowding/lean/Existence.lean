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

/-! ## Any number of stages of reputation -/

section Stages

/-- The right-hand side with `n + 1` stages of reputation, on pairs `(R, N)`: the first stage follows true
quality `q0 - c N`, each later stage follows the one before, and the crowd follows the last stage. -/
noncomputable def stagesField (n : ℕ) (a : Fin (n + 1) → ℝ) (b c d q0 u0 : ℝ)
    (p : (Fin (n + 1) → ℝ) × ℝ) : (Fin (n + 1) → ℝ) × ℝ :=
  (fun i => a i * ((if h : i.val = 0 then q0 - c * p.2 else p.1 ⟨i.val - 1, by omega⟩) - p.1 i),
    b * (d * max (p.1 (Fin.last n) - u0) 0 - p.2))

theorem stagesField_lipschitz (n : ℕ) (a : Fin (n + 1) → ℝ) (b c d q0 u0 : ℝ) :
    ∃ K : ℝ≥0, LipschitzWith K (stagesField n a b c d q0 u0) := by
  have hA : ∀ i, |a i| ≤ ∑ j, |a j| := fun i =>
    Finset.single_le_sum (f := fun j => |a j|) (fun j _ => abs_nonneg _) (Finset.mem_univ i)
  have hA0 : 0 ≤ ∑ j, |a j| := Finset.sum_nonneg (fun j _ => abs_nonneg _)
  have hC : 0 ≤ (∑ j, |a j|) * (|c| + 2) + |b| * (|d| + 1) := by positivity
  refine ⟨Real.toNNReal ((∑ j, |a j|) * (|c| + 2) + |b| * (|d| + 1)),
    LipschitzWith.of_dist_le_mul fun p q => ?_⟩
  rw [Real.coe_toNNReal _ hC]
  have hD : 0 ≤ dist p q := dist_nonneg
  have h1 : dist p.1 q.1 ≤ dist p q := by rw [Prod.dist_eq]; exact le_max_left _ _
  have h2 : |p.2 - q.2| ≤ dist p q := by rw [Prod.dist_eq, ← Real.dist_eq]; exact le_max_right _ _
  have hd : ∀ i, |p.1 i - q.1 i| ≤ dist p q := fun i => by
    rw [← Real.dist_eq]; exact le_trans (dist_le_pi_dist p.1 q.1 i) h1
  have t1 : 0 ≤ (∑ j, |a j|) * (|c| + 2) * dist p q := by positivity
  have t2 : 0 ≤ |b| * (|d| + 1) * dist p q := by positivity
  rw [Prod.dist_eq]
  apply max_le
  · rw [dist_pi_le_iff (mul_nonneg hC hD)]
    intro i
    rw [Real.dist_eq]
    show |a i * ((if h : i.val = 0 then q0 - c * p.2 else p.1 ⟨i.val - 1, by omega⟩) - p.1 i)
        - a i * ((if h : i.val = 0 then q0 - c * q.2 else q.1 ⟨i.val - 1, by omega⟩) - q.1 i)| ≤ _
    have hprev : |(if h : i.val = 0 then q0 - c * p.2 else p.1 ⟨i.val - 1, by omega⟩)
        - (if h : i.val = 0 then q0 - c * q.2 else q.1 ⟨i.val - 1, by omega⟩)|
        ≤ (|c| + 1) * dist p q := by
      by_cases h : i.val = 0
      · simp only [h, ↓reduceDIte]
        have e : q0 - c * p.2 - (q0 - c * q.2) = -c * (p.2 - q.2) := by ring
        rw [e, abs_mul, abs_neg]
        nlinarith [mul_le_mul_of_nonneg_left h2 (abs_nonneg c)]
      · simp only [h, ↓reduceDIte]
        nlinarith [hd ⟨i.val - 1, by omega⟩, abs_nonneg c]
    have h4 := abs_lin (k1 := a i) (k2 := a i) hprev (hd i)
    have e2 : a i * ((if h : i.val = 0 then q0 - c * p.2 else p.1 ⟨i.val - 1, by omega⟩) - p.1 i)
        - a i * ((if h : i.val = 0 then q0 - c * q.2 else q.1 ⟨i.val - 1, by omega⟩) - q.1 i)
        = a i * ((if h : i.val = 0 then q0 - c * p.2 else p.1 ⟨i.val - 1, by omega⟩)
            - (if h : i.val = 0 then q0 - c * q.2 else q.1 ⟨i.val - 1, by omega⟩))
          - a i * (p.1 i - q.1 i) := by ring
    rw [e2]
    have h5 : |a i| * ((|c| + 1) * dist p q) + |a i| * dist p q
        ≤ (∑ j, |a j|) * ((|c| + 1) * dist p q) + (∑ j, |a j|) * dist p q :=
      add_le_add (mul_le_mul_of_nonneg_right (hA i) (by positivity))
        (mul_le_mul_of_nonneg_right (hA i) hD)
    nlinarith
  · rw [Real.dist_eq]
    show |b * (d * max (p.1 (Fin.last n) - u0) 0 - p.2) - b * (d * max (q.1 (Fin.last n) - u0) 0 - q.2)|
      ≤ _
    have h3 := abs_max_sub_max_le_abs (p.1 (Fin.last n) - u0) (q.1 (Fin.last n) - u0) 0
    have e1 : p.1 (Fin.last n) - u0 - (q.1 (Fin.last n) - u0) = p.1 (Fin.last n) - q.1 (Fin.last n) := by
      ring
    rw [e1] at h3
    have h4 := abs_lin (k1 := d) (k2 := 1) (le_trans h3 (hd (Fin.last n))) h2
    rw [abs_one] at h4
    have h5 := abs_lin (k1 := b) (k2 := 0) (w := 0) (D2 := 0) h4 (by simp)
    have e2 : b * (d * max (p.1 (Fin.last n) - u0) 0 - p.2) - b * (d * max (q.1 (Fin.last n) - u0) 0 - q.2)
        = b * (d * (max (p.1 (Fin.last n) - u0) 0 - max (q.1 (Fin.last n) - u0) 0) - 1 * (p.2 - q.2))
          - 0 * 0 := by ring
    rw [e2]
    nlinarith

/-- **With any number of stages of reputation the equations have a solution for all time from every start.**
Stage `0` follows true quality `q0 - c N`, stage `i + 1` follows stage `i`, and the crowd follows the last
stage. -/
theorem stages_solution_exists (n : ℕ) (a : Fin (n + 1) → ℝ) (b c d q0 u0 : ℝ)
    (R0 : Fin (n + 1) → ℝ) (N0 : ℝ) :
    ∃ (R : ℝ → Fin (n + 1) → ℝ) (N : ℝ → ℝ), R 0 = R0 ∧ N 0 = N0 ∧
      (∀ t i, HasDerivAt (fun s => R s i)
        (a i * ((if h : i.val = 0 then q0 - c * N t else R t ⟨i.val - 1, by omega⟩) - R t i)) t) ∧
      (∀ t, HasDerivAt N (b * (d * max (R t (Fin.last n) - u0) 0 - N t)) t) := by
  obtain ⟨K, hK⟩ := stagesField_lipschitz n a b c d q0 u0
  obtain ⟨g, hg0, hg⟩ := global_solution hK (R0, N0)
  refine ⟨fun t => (g t).1, fun t => (g t).2, by simp [hg0], by simp [hg0], fun t i => ?_, fun t => ?_⟩
  · have h1 := (ContinuousLinearMap.fst ℝ (Fin (n + 1) → ℝ) ℝ).hasFDerivAt.comp_hasDerivAt t (hg t)
    have h2 : HasDerivAt (fun s => (g s).1) (stagesField n a b c d q0 u0 (g t)).1 t := h1
    exact (hasDerivAt_pi.mp h2) i
  · have h1 := (ContinuousLinearMap.snd ℝ (Fin (n + 1) → ℝ) ℝ).hasFDerivAt.comp_hasDerivAt t (hg t)
    exact h1

end Stages

/-! ## The composition model -/

section Composition

/-- The quotient `H / (H + L)`, made safe: `H` is kept in `[0, B]`, `L` is kept nonnegative, and the
denominator is kept at least `σ`. Where `0 ≤ H ≤ B`, `L ≥ 0` and `H ≥ σ` it is the quotient itself. -/
noncomputable def Qm (σ B H L : ℝ) : ℝ :=
  min (max H 0) B / max (min (max H 0) B + max L 0) σ

theorem Qm_eq {σ B H L : ℝ} (hσ : 0 < σ) (hH0 : 0 ≤ H) (hHB : H ≤ B) (hL : 0 ≤ L) (hHσ : σ ≤ H) :
    Qm σ B H L = H / (H + L) := by
  unfold Qm
  rw [max_eq_left hH0, min_eq_left hHB, max_eq_left hL, max_eq_left (by linarith)]

theorem Qm_mem {σ B H L : ℝ} (hσ : 0 < σ) (hB : 0 ≤ B) : 0 ≤ Qm σ B H L ∧ Qm σ B H L ≤ 1 := by
  unfold Qm
  have h0 : 0 ≤ min (max H 0) B := le_min (le_max_right _ _) hB
  have hM : 0 < max (min (max H 0) B + max L 0) σ := lt_of_lt_of_le hσ (le_max_right _ _)
  refine ⟨div_nonneg h0 hM.le, ?_⟩
  rw [div_le_one hM]
  have : min (max H 0) B ≤ min (max H 0) B + max L 0 := by linarith [le_max_right L 0]
  exact le_trans this (le_max_left _ _)

theorem Qm_lipschitz {σ B H L H' L' D : ℝ} (hσ : 0 < σ) (hB : 0 ≤ B) (hH : |H - H'| ≤ D)
    (hL : |L - L'| ≤ D) : |Qm σ B H L - Qm σ B H' L'| ≤ (1 / σ + 2 * B / σ ^ 2) * D := by
  unfold Qm
  set h := min (max H 0) B with hh
  set h' := min (max H' 0) B with hh'
  set M := max (h + max L 0) σ with hM
  set M' := max (h' + max L' 0) σ with hM'
  have hD : 0 ≤ D := le_trans (abs_nonneg _) hH
  have hhh : |h - h'| ≤ D := by
    have h1 := abs_min_sub_min_le_max (max H 0) B (max H' 0) B
    rw [sub_self, abs_zero] at h1
    have h2 := abs_max_sub_max_le_abs H H' 0
    have h3 : max |max H 0 - max H' 0| 0 ≤ D := max_le (le_trans h2 hH) hD
    exact le_trans h1 h3
  have hll : |max L 0 - max L' 0| ≤ D := le_trans (abs_max_sub_max_le_abs L L' 0) hL
  have hMM : |M - M'| ≤ 2 * D := by
    have h1 := abs_max_sub_max_le_abs (h + max L 0) (h' + max L' 0) σ
    have h2 : |h + max L 0 - (h' + max L' 0)| ≤ |h - h'| + |max L 0 - max L' 0| := by
      have := abs_add_le (h - h') (max L 0 - max L' 0)
      have e : h - h' + (max L 0 - max L' 0) = h + max L 0 - (h' + max L' 0) := by ring
      rwa [e] at this
    linarith
  have hMσ : σ ≤ M := le_max_right _ _
  have hM'σ : σ ≤ M' := le_max_right _ _
  have hMpos : 0 < M := lt_of_lt_of_le hσ hMσ
  have hM'pos : 0 < M' := lt_of_lt_of_le hσ hM'σ
  have hh'0 : 0 ≤ h' := le_min (le_max_right _ _) hB
  have hh'B : h' ≤ B := min_le_right _ _
  have e : h / M - h' / M' = (h - h') / M + h' * (M' - M) / (M * M') := by
    field_simp; ring
  rw [e]
  have b1 : |(h - h') / M| ≤ D / σ := by
    rw [abs_div, abs_of_pos hMpos]
    exact div_le_div₀ hD hhh hσ hMσ
  have b2 : |h' * (M' - M) / (M * M')| ≤ B * (2 * D) / (σ * σ) := by
    rw [abs_div, abs_mul, abs_of_nonneg hh'0, abs_of_pos (mul_pos hMpos hM'pos), abs_sub_comm]
    exact div_le_div₀ (by positivity) (mul_le_mul hh'B hMM (abs_nonneg _) hB) (by positivity)
      (mul_le_mul hMσ hM'σ hσ.le hMpos.le)
  have e2 : (1 / σ + 2 * B / σ ^ 2) * D = D / σ + B * (2 * D) / (σ * σ) := by field_simp
  rw [e2]
  exact le_trans (abs_add_le _ _) (add_le_add b1 b2)

/-- The right-hand side of the composition equations with the safe quotient, on triples `(R, H, L)`. -/
noncomputable def compField (a bH bL m σ B : ℝ) (F : ℝ → ℝ) (p : Fin 3 → ℝ) : Fin 3 → ℝ :=
  ![a * (Qm σ B (p 1) (p 2) - p 0), bH * (F (p 0) - p 1), bL * (m * p 0 - p 2)]

theorem compField_lipschitz (a bH bL m : ℝ) {σ B KF : ℝ} (hσ : 0 < σ) (hB : 0 ≤ B) (hKF : 0 ≤ KF)
    {F : ℝ → ℝ} (hF : ∀ x y, |F x - F y| ≤ KF * |x - y|) :
    ∃ K : ℝ≥0, LipschitzWith K (compField a bH bL m σ B F) := by
  have hq : 0 ≤ 1 / σ + 2 * B / σ ^ 2 := by positivity
  have hC : 0 ≤ |a| * (1 / σ + 2 * B / σ ^ 2 + 1) + |bH| * (KF + 1) + |bL| * (|m| + 1) := by positivity
  refine ⟨Real.toNNReal (|a| * (1 / σ + 2 * B / σ ^ 2 + 1) + |bH| * (KF + 1) + |bL| * (|m| + 1)),
    LipschitzWith.of_dist_le_mul fun p q => ?_⟩
  rw [Real.coe_toNNReal _ hC]
  have hD : 0 ≤ dist p q := dist_nonneg
  have hd : ∀ i, |p i - q i| ≤ dist p q := fun i => by
    rw [← Real.dist_eq]; exact dist_le_pi_dist p q i
  have t1 : 0 ≤ |a| * (1 / σ + 2 * B / σ ^ 2 + 1) * dist p q := by positivity
  have t2 : 0 ≤ |bH| * (KF + 1) * dist p q := by positivity
  have t3 : 0 ≤ |bL| * (|m| + 1) * dist p q := by positivity
  have e3 : (|a| * (1 / σ + 2 * B / σ ^ 2 + 1) + |bH| * (KF + 1) + |bL| * (|m| + 1)) * dist p q
      = |a| * (1 / σ + 2 * B / σ ^ 2 + 1) * dist p q + |bH| * (KF + 1) * dist p q
        + |bL| * (|m| + 1) * dist p q := by ring
  have z0 : |(0 : ℝ)| * 0 = 0 := by simp
  rw [dist_pi_le_iff (mul_nonneg hC hD)]
  intro i
  rw [Real.dist_eq, e3]
  fin_cases i
  · show |a * (Qm σ B (p 1) (p 2) - p 0) - a * (Qm σ B (q 1) (q 2) - q 0)| ≤ _
    have h1 := Qm_lipschitz hσ hB (hd 1) (hd 2)
    have h4 := abs_lin (k1 := a) (k2 := a) h1 (hd 0)
    have e2 : a * (Qm σ B (p 1) (p 2) - p 0) - a * (Qm σ B (q 1) (q 2) - q 0)
        = a * (Qm σ B (p 1) (p 2) - Qm σ B (q 1) (q 2)) - a * (p 0 - q 0) := by ring
    rw [e2]
    linarith
  · show |bH * (F (p 0) - p 1) - bH * (F (q 0) - q 1)| ≤ _
    have h1 : |F (p 0) - F (q 0)| ≤ KF * dist p q :=
      le_trans (hF _ _) (mul_le_mul_of_nonneg_left (hd 0) hKF)
    have h4 := abs_lin (k1 := bH) (k2 := bH) h1 (hd 1)
    have e2 : bH * (F (p 0) - p 1) - bH * (F (q 0) - q 1)
        = bH * (F (p 0) - F (q 0)) - bH * (p 1 - q 1) := by ring
    rw [e2]
    linarith
  · show |bL * (m * p 0 - p 2) - bL * (m * q 0 - q 2)| ≤ _
    have h2 := abs_lin (k1 := m) (k2 := 1) (hd 0) (hd 2)
    rw [abs_one] at h2
    have e2 : bL * (m * p 0 - p 2) - bL * (m * q 0 - q 2)
        = bL * (m * (p 0 - q 0) - 1 * (p 2 - q 2)) := by ring
    rw [e2, abs_mul]
    have h4 := mul_le_mul_of_nonneg_left h2 (abs_nonneg bL)
    have e4 : |bL| * (|m| * dist p q + 1 * dist p q) = |bL| * (|m| + 1) * dist p q := by ring
    linarith

/-- Where a solution with the safe quotient lives, from a start with `0 ≤ R ≤ 1`, `0 < H ≤ B` and `L ≥ 0`. -/
theorem comp_region {a bH bL m σ B : ℝ} {F : ℝ → ℝ} (ha : 0 < a) (hbH : 0 < bH) (hbL : 0 < bL)
    (hm : 0 ≤ m) (hσ : 0 < σ) (hB1 : 1 ≤ B) (hF01 : ∀ x, 0 ≤ F x ∧ F x ≤ 1) {g : ℝ → Fin 3 → ℝ}
    (hg : ∀ t, HasDerivAt g (compField a bH bL m σ B F (g t)) t)
    (hR0 : 0 ≤ g 0 0) (hR1 : g 0 0 ≤ 1) (hHB : g 0 1 ≤ B) (hL0 : 0 ≤ g 0 2) :
    ∀ t, 0 ≤ t → 0 ≤ g t 0 ∧ g t 0 ≤ 1 ∧ g 0 1 * Real.exp (-(bH * t)) ≤ g t 1 ∧ g t 1 ≤ B ∧
      0 ≤ g t 2 := by
  have hB : 0 ≤ B := by linarith
  have dR : ∀ t, (-1 : ℝ) < t → HasDerivAt (fun s => g s 0)
      (a * ((fun s => Qm σ B (g s 1) (g s 2)) t - (fun s => g s 0) t)) t :=
    fun t _ => (hasDerivAt_pi.mp (hg t)) 0
  have dH : ∀ t, (-1 : ℝ) < t → HasDerivAt (fun s => g s 1)
      (bH * ((fun s => F (g s 0)) t - (fun s => g s 1) t)) t :=
    fun t _ => (hasDerivAt_pi.mp (hg t)) 1
  have dL : ∀ t, (-1 : ℝ) < t → HasDerivAt (fun s => g s 2)
      (bL * ((fun s => m * g s 0) t - (fun s => g s 2) t)) t :=
    fun t _ => (hasDerivAt_pi.mp (hg t)) 2
  have R0 : ∀ t, 0 ≤ t → 0 ≤ g t 0 :=
    Conditions.lag_stays_ge ha (by norm_num : (-1 : ℝ) < 0) dR (fun t _ => (Qm_mem hσ hB).1) hR0
  have R1 : ∀ t, 0 ≤ t → g t 0 ≤ 1 :=
    Conditions.lag_stays_le ha (by norm_num : (-1 : ℝ) < 0) dR (fun t _ => (Qm_mem hσ hB).2) hR1
  have HB : ∀ t, 0 ≤ t → g t 1 ≤ B :=
    Conditions.lag_stays_le hbH (by norm_num : (-1 : ℝ) < 0) dH
      (fun t _ => le_trans (hF01 _).2 hB1) hHB
  have L0 : ∀ t, 0 ≤ t → 0 ≤ g t 2 :=
    Conditions.lag_stays_ge hbL (by norm_num : (-1 : ℝ) < 0) dL
      (fun t ht => mul_nonneg hm (R0 t ht)) hL0
  intro t ht
  refine ⟨R0 t ht, R1 t ht, ?_, HB t ht, L0 t ht⟩
  -- H e^{bH t} does not decrease
  have hW : ∀ s : ℝ, HasDerivAt (fun u => g u 1 * Real.exp (bH * u))
      (bH * F (g s 0) * Real.exp (bH * s)) s := by
    intro s
    have hE : HasDerivAt (fun u : ℝ => Real.exp (bH * u)) (Real.exp (bH * s) * (bH * 1)) s :=
      ((hasDerivAt_id s).const_mul bH).exp
    exact (((hasDerivAt_pi.mp (hg s)) 1).mul hE).congr_deriv (by
      show bH * (F (g s 0) - g s 1) * Real.exp (bH * s) + g s 1 * (Real.exp (bH * s) * (bH * 1)) = _
      ring)
  have hmono : MonotoneOn (fun u => g u 1 * Real.exp (bH * u)) (Icc 0 t) := by
    apply monotoneOn_of_deriv_nonneg (convex_Icc 0 t)
    · exact fun s _ => (hW s).continuousAt.continuousWithinAt
    · exact fun s _ => (hW s).differentiableAt.differentiableWithinAt
    · intro s _
      rw [(hW s).deriv]
      have := (hF01 (g s 0)).1
      positivity
  have h1 := hmono (left_mem_Icc.mpr ht) (right_mem_Icc.mpr ht) ht
  simp only [mul_zero, Real.exp_zero, mul_one] at h1
  have h2 : Real.exp (bH * t) * Real.exp (-(bH * t)) = 1 := by rw [← Real.exp_add]; simp
  calc g 0 1 * Real.exp (-(bH * t)) ≤ g t 1 * Real.exp (bH * t) * Real.exp (-(bH * t)) :=
        mul_le_mul_of_nonneg_right h1 (Real.exp_pos _).le
    _ = g t 1 := by rw [mul_assoc, h2, mul_one]

set_option maxHeartbeats 1600000 in
/-- **The composition equations have a solution for all later time**, from every start with `0 ≤ R ≤ 1`,
`H > 0` and `L ≥ 0`, for any `F` with values in `[0, 1]` that is Lipschitz, any pressure `m ≥ 0` and all
positive speeds. Along it `H + L` stays positive, so the quotient `H / (H + L)` makes sense. -/
theorem composition_solution_exists {a bH bL m KF : ℝ} {F : ℝ → ℝ} (ha : 0 < a) (hbH : 0 < bH)
    (hbL : 0 < bL) (hm : 0 ≤ m) (hKF : 0 ≤ KF) (hF : ∀ x y, |F x - F y| ≤ KF * |x - y|)
    (hF01 : ∀ x, 0 ≤ F x ∧ F x ≤ 1) {R0 H0 L0 : ℝ} (hR0 : 0 ≤ R0) (hR1 : R0 ≤ 1) (hH0 : 0 < H0)
    (hL0 : 0 ≤ L0) :
    ∃ R H L : ℝ → ℝ, R 0 = R0 ∧ H 0 = H0 ∧ L 0 = L0 ∧ ∀ t, 0 ≤ t →
      0 < H t + L t ∧ HasDerivAt R (a * (H t / (H t + L t) - R t)) t ∧
      HasDerivAt H (bH * (F (R t) - H t)) t ∧ HasDerivAt L (bL * (m * R t - L t)) t := by
  set B : ℝ := max H0 1 with hB
  have hB1 : 1 ≤ B := le_max_right _ _
  have hHB : H0 ≤ B := le_max_left _ _
  set σ : ℕ → ℝ := fun n => H0 * Real.exp (-(bH * ((n : ℝ) + 1))) with hσ
  have hσpos : ∀ n, 0 < σ n := fun n => mul_pos hH0 (Real.exp_pos _)
  have hσanti : ∀ n k : ℕ, n ≤ k → σ k ≤ σ n := by
    intro n k hnk
    have h1 : (n : ℝ) ≤ k := Nat.cast_le.mpr hnk
    apply mul_le_mul_of_nonneg_left _ hH0.le
    apply Real.exp_le_exp.mpr
    nlinarith
  have hex : ∀ n : ℕ, ∃ g : ℝ → Fin 3 → ℝ, g 0 = ![R0, H0, L0] ∧
      ∀ t, HasDerivAt g (compField a bH bL m (σ n) B F (g t)) t := by
    intro n
    obtain ⟨K, hK⟩ := compField_lipschitz a bH bL m (hσpos n) (by linarith) hKF hF
    exact global_solution hK _
  choose f hf0 hf using hex
  have reg : ∀ n t, 0 ≤ t → 0 ≤ f n t 0 ∧ f n t 0 ≤ 1 ∧ H0 * Real.exp (-(bH * t)) ≤ f n t 1 ∧
      f n t 1 ≤ B ∧ 0 ≤ f n t 2 := by
    intro n t ht
    have h := comp_region ha hbH hbL hm (hσpos n) hB1 hF01 (hf n) (by simp [hf0]; exact hR0)
      (by simp [hf0]; exact hR1) (by simp [hf0]; exact hHB) (by simp [hf0]; exact hL0) t ht
    simpa [hf0] using h
  -- on [0, n + 1] the safe quotient of any later level is the quotient itself
  have Qval : ∀ n k : ℕ, n ≤ k → ∀ t, 0 ≤ t → t ≤ (n : ℝ) + 1 →
      Qm (σ k) B (f n t 1) (f n t 2) = f n t 1 / (f n t 1 + f n t 2) := by
    intro n k hnk t ht htn
    obtain ⟨-, -, hlow, hup, hl⟩ := reg n t ht
    have h1 : σ n ≤ f n t 1 := by
      refine le_trans ?_ hlow
      apply mul_le_mul_of_nonneg_left _ hH0.le
      apply Real.exp_le_exp.mpr
      nlinarith
    have h2 : σ k ≤ f n t 1 := le_trans (hσanti n k hnk) h1
    exact Qm_eq (hσpos k) (le_trans (hσpos k).le h2) hup hl h2
  have fieldeq : ∀ n k : ℕ, n ≤ k → ∀ t, 0 ≤ t → t ≤ (n : ℝ) + 1 →
      compField a bH bL m (σ n) B F (f n t) = compField a bH bL m (σ k) B F (f n t) := by
    intro n k hnk t ht htn
    unfold compField
    rw [Qval n k hnk t ht htn, Qval n n le_rfl t ht htn]
  have agree : ∀ n k : ℕ, n ≤ k → EqOn (f n) (f k) (Icc 0 ((n : ℝ) + 1)) := by
    intro n k hnk
    obtain ⟨K, hK⟩ := compField_lipschitz a bH bL m (hσpos k) (by linarith) hKF hF
    have hk1 : (n : ℝ) ≤ k := Nat.cast_le.mpr hnk
    refine ODE_solution_unique (v := fun _ => compField a bH bL m (σ k) B F) (K := K) (fun _ => hK)
      (fun t _ => (hf n t).continuousAt.continuousWithinAt) (fun t ht => ?_)
      (fun t _ => (hf k t).continuousAt.continuousWithinAt)
      (fun t _ => (hf k t).hasDerivWithinAt) ((hf0 n).trans (hf0 k).symm)
    rw [← fieldeq n k hnk t ht.1 ht.2.le]
    exact (hf n t).hasDerivWithinAt
  set Γ : ℝ → Fin 3 → ℝ := fun t => f ⌈t⌉₊ t with hΓ
  have key : ∀ t0 : ℝ, 0 ≤ t0 → ∃ M : ℕ, t0 ≤ (M : ℝ) + 1 ∧ Γ =ᶠ[𝓝 t0] f M := by
    intro t0 ht0
    rcases ht0.lt_or_eq with hpos | hzero
    · refine ⟨⌈t0⌉₊ + 1, ?_, ?_⟩
      · have := Nat.le_ceil t0
        push_cast; linarith
      · refine Filter.eventuallyEq_of_mem (Ioo_mem_nhds hpos (lt_add_one t0)) (fun s hs => ?_)
        have h1 : s ≤ ((⌈t0⌉₊ + 1 : ℕ) : ℝ) := by
          have := Nat.le_ceil t0
          push_cast; linarith [hs.2]
        have hle : ⌈s⌉₊ ≤ ⌈t0⌉₊ + 1 := Nat.ceil_le.mpr h1
        have h2 : s ≤ (⌈s⌉₊ : ℝ) + 1 := by linarith [Nat.le_ceil s]
        exact agree _ _ hle ⟨hs.1.le, h2⟩
    · refine ⟨0, by rw [← hzero]; norm_num, ?_⟩
      rw [← hzero]
      refine Filter.eventuallyEq_of_mem (Iio_mem_nhds (by norm_num : (0 : ℝ) < 1)) (fun s hs => ?_)
      rcases le_or_gt s 0 with h | h
      · have : ⌈s⌉₊ = 0 := Nat.ceil_eq_zero.mpr h
        show f ⌈s⌉₊ s = f 0 s
        rw [this]
      · have h1 : ⌈s⌉₊ = 1 := by
          apply le_antisymm
          · exact Nat.ceil_le.mpr (by norm_num; exact (mem_Iio.mp hs).le)
          · exact Nat.one_le_iff_ne_zero.mpr (fun h0 => by
              have := Nat.ceil_eq_zero.mp h0; linarith)
        show f ⌈s⌉₊ s = f 0 s
        rw [h1]
        exact (agree 0 1 (by norm_num) ⟨h.le, by norm_num; exact (mem_Iio.mp hs).le⟩).symm
  refine ⟨fun t => Γ t 0, fun t => Γ t 1, fun t => Γ t 2, ?_, ?_, ?_, fun t ht => ?_⟩
  · show f ⌈(0 : ℝ)⌉₊ 0 0 = R0
    simp [hf0]
  · show f ⌈(0 : ℝ)⌉₊ 0 1 = H0
    simp [hf0]
  · show f ⌈(0 : ℝ)⌉₊ 0 2 = L0
    simp [hf0]
  · obtain ⟨M, htM, heq⟩ := key t ht
    have hval : Γ t = f M t := heq.eq_of_nhds
    obtain ⟨-, -, hlow, -, hl⟩ := reg M t ht
    have hHpos : 0 < f M t 1 := lt_of_lt_of_le (mul_pos hH0 (Real.exp_pos _)) hlow
    have hd : HasDerivAt Γ (compField a bH bL m (σ M) B F (f M t)) t :=
      (hf M t).congr_of_eventuallyEq heq
    have hq := Qval M M le_rfl t ht htM
    have d0 := (hasDerivAt_pi.mp hd) 0
    have d1 := (hasDerivAt_pi.mp hd) 1
    have d2 := (hasDerivAt_pi.mp hd) 2
    show 0 < Γ t 1 + Γ t 2 ∧ HasDerivAt (fun s => Γ s 0) (a * (Γ t 1 / (Γ t 1 + Γ t 2) - Γ t 0)) t ∧
      HasDerivAt (fun s => Γ s 1) (bH * (F (Γ t 0) - Γ t 1)) t ∧
      HasDerivAt (fun s => Γ s 2) (bL * (m * Γ t 0 - Γ t 2)) t
    rw [hval]
    refine ⟨by linarith, ?_, d1, d2⟩
    rw [← hq]
    exact d0

end Composition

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
