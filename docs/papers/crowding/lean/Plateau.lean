/-
Crowding Out the Good: every path leads to the plateau (Proposition 1), proved from the equations of motion.

The headcount model with smooth reputation is
    R' = a (q0 - c N - R),     N' = b (d (R - u0)⁺ - N),
with a, b, c, d > 0 and u0 < q0. Main result (`plateau_global`): every solution converges to the plateau
    R* = u0 + (q0 - u0) / (1 + c d),     N* = d (q0 - u0) / (1 + c d),
whatever the gain G = c d and whatever the speeds. A solution is a pair of functions satisfying the equations
at every time after some starting time T0.

Also (`ceiling_dynamics`): a crowd that starts between 0 and d (q0 - u0) = (1 + G) N*, with reputation at most
q0, never exceeds that ceiling.

The proof does not use the Poincaré-Bendixson theorem. With r = R - R*, n = N - N* and
φ(r) = d (r + ρ)⁺ - d ρ (ρ = R* - u0), the equations read r' = a (-c n - r), n' = b (φ(r) - n), and
    V = 2 b Φ(r) + a c n²,   Φ(r) = ∫₀ʳ φ,
satisfies V' = -2 a b φ(r) r - 2 a b c n² ≤ 0. Barbalat's lemma, used twice, turns this into convergence.

Checked with Lean 4.36.0 and Mathlib v4.36.0:   lake env lean Plateau.lean
-/
import Mathlib.Analysis.Calculus.Deriv.MeanValue
import Mathlib.Analysis.Calculus.Deriv.Slope
import Mathlib.Analysis.Calculus.Deriv.Pow
import Mathlib.Analysis.SpecialFunctions.ExpDeriv
import Mathlib.Topology.Order.MonotoneConvergence
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Ring
import Mathlib.Tactic.LinearCombination

open Filter Topology Set

namespace Crowding.Plateau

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

/-! ## The square of the positive part is differentiable -/

/-- `x ↦ (x⁺)²` has derivative `2 x⁺`. -/
theorem hasDerivAt_sq_pos_part (s : ℝ) : HasDerivAt (fun x : ℝ => max x 0 ^ 2) (2 * max s 0) s := by
  rcases lt_trichotomy s 0 with hs | hs | hs
  · have h : (fun x : ℝ => max x 0 ^ 2) =ᶠ[𝓝 s] fun _ => (0 : ℝ) := by
      filter_upwards [gt_mem_nhds hs] with x hx
      rw [max_eq_right hx.le]; ring
    have h0 : HasDerivAt (fun _ : ℝ => (0 : ℝ)) 0 s := hasDerivAt_const s 0
    rw [max_eq_right hs.le, mul_zero]
    exact h0.congr_of_eventuallyEq h
  · rw [hs, max_self, mul_zero, hasDerivAt_iff_tendsto_slope]
    have hbound : ∀ x : ℝ, |slope (fun x : ℝ => max x 0 ^ 2) 0 x| ≤ |x| := by
      intro x
      rw [slope_def_field]
      simp only [max_self, sub_zero]
      rw [show (0 : ℝ) ^ 2 = 0 by norm_num, sub_zero]
      by_cases hx : x = 0
      · rw [hx]; simp
      · rw [abs_div, div_le_iff₀ (abs_pos.mpr hx)]
        have h1 : |max x 0 ^ 2| = max x 0 ^ 2 := abs_of_nonneg (sq_nonneg _)
        rw [h1]
        have h2 : max x 0 ≤ |x| := max_le (le_abs_self x) (abs_nonneg x)
        have h3 : 0 ≤ max x 0 := le_max_right _ _
        nlinarith
    have hup : Tendsto (fun x : ℝ => |x|) (𝓝[≠] 0) (𝓝 0) := by
      have := (continuous_abs.tendsto (0 : ℝ)).mono_left (nhdsWithin_le_nhds (s := {0}ᶜ))
      simpa using this
    have hlo : Tendsto (fun x : ℝ => -|x|) (𝓝[≠] 0) (𝓝 0) := by
      have := hup.neg
      simpa using this
    exact tendsto_of_tendsto_of_tendsto_of_le_of_le hlo hup
      (fun x => (abs_le.mp (hbound x)).1) (fun x => (abs_le.mp (hbound x)).2)
  · have h : (fun x : ℝ => max x 0 ^ 2) =ᶠ[𝓝 s] fun x => x ^ 2 := by
      filter_upwards [lt_mem_nhds hs] with x hx
      rw [max_eq_left hx.le]
    have h0 : HasDerivAt (fun x : ℝ => x ^ 2) (2 * s) s := by
      have := hasDerivAt_pow 2 s
      simpa using this
    rw [max_eq_left hs.le]
    exact h0.congr_of_eventuallyEq h

/-! ## The response `φ` and its integral `Φ` -/

/-- How entry responds to a deviation `s` of reputation from the plateau. -/
def phi (d ρ s : ℝ) : ℝ := d * max (s + ρ) 0 - d * ρ

/-- The integral of `φ` from `0`. -/
noncomputable def Phi (d ρ s : ℝ) : ℝ := d / 2 * max (s + ρ) 0 ^ 2 - d * ρ * s - d * ρ ^ 2 / 2

theorem phi_zero {d ρ : ℝ} (hρ : 0 ≤ ρ) : phi d ρ 0 = 0 := by
  unfold phi
  rw [zero_add, max_eq_left hρ]; ring

theorem abs_phi_sub_le {d : ℝ} (hd : 0 ≤ d) (ρ s s' : ℝ) : |phi d ρ s - phi d ρ s'| ≤ d * |s - s'| := by
  unfold phi
  have h := abs_max_sub_max_le_abs (s + ρ) (s' + ρ) 0
  have e : s + ρ - (s' + ρ) = s - s' := by ring
  rw [e] at h
  have e2 : d * max (s + ρ) 0 - d * ρ - (d * max (s' + ρ) 0 - d * ρ)
      = d * (max (s + ρ) 0 - max (s' + ρ) 0) := by ring
  rw [e2, abs_mul, abs_of_nonneg hd]
  exact mul_le_mul_of_nonneg_left h hd

theorem abs_phi_le {d ρ : ℝ} (hd : 0 ≤ d) (hρ : 0 ≤ ρ) (s : ℝ) : |phi d ρ s| ≤ d * |s| := by
  have := abs_phi_sub_le hd ρ s 0
  rwa [phi_zero hρ, sub_zero, sub_zero] at this

theorem phi_mul_self_nonneg {d ρ : ℝ} (hd : 0 < d) (hρ : 0 < ρ) (s : ℝ) : 0 ≤ phi d ρ s * s := by
  unfold phi
  rcases le_total 0 (s + ρ) with h | h
  · rw [max_eq_left h]
    have : (d * (s + ρ) - d * ρ) * s = d * (s * s) := by ring
    rw [this]
    exact mul_nonneg hd.le (mul_self_nonneg s)
  · rw [max_eq_right h]
    have : (d * 0 - d * ρ) * s = d * ρ * (-s) := by ring
    rw [this]
    exact mul_nonneg (mul_pos hd hρ).le (by linarith)

theorem Phi_nonneg {d ρ : ℝ} (hd : 0 < d) (hρ : 0 < ρ) (s : ℝ) : 0 ≤ Phi d ρ s := by
  unfold Phi
  rcases le_total 0 (s + ρ) with h | h
  · rw [max_eq_left h]
    have : d / 2 * (s + ρ) ^ 2 - d * ρ * s - d * ρ ^ 2 / 2 = d / 2 * (s * s) := by ring
    rw [this]
    exact mul_nonneg (by positivity) (mul_self_nonneg s)
  · rw [max_eq_right h]
    have : d / 2 * (0 : ℝ) ^ 2 - d * ρ * s - d * ρ ^ 2 / 2 = d * ρ * (-s - ρ / 2) := by ring
    rw [this]
    exact mul_nonneg (mul_pos hd hρ).le (by linarith)

/-- `Φ` along a path: its derivative is `φ` times the path's derivative. -/
theorem hasDerivAt_Phi_comp (d ρ : ℝ) {r : ℝ → ℝ} {r' t : ℝ} (hr : HasDerivAt r r' t) :
    HasDerivAt (fun s => Phi d ρ (r s)) (phi d ρ (r t) * r') t := by
  have hc : HasDerivAt ((fun x : ℝ => max x 0 ^ 2) ∘ fun s => r s + ρ) (2 * max (r t + ρ) 0 * r') t :=
    HasDerivAt.comp t (hasDerivAt_sq_pos_part (r t + ρ)) (hr.add_const ρ)
  have h1 := ((hc.const_mul (d / 2)).fun_sub (hr.const_mul (d * ρ))).sub_const (d * ρ ^ 2 / 2)
  refine h1.congr_deriv ?_
  unfold phi
  ring

/-! ## The deviations tend to zero -/

section Main

variable {a b c d ρ T0 : ℝ} {r n : ℝ → ℝ}

set_option maxHeartbeats 2000000 in
/-- If `r' = a (-c n - r)` and `n' = b (φ(r) - n)`, then `r` and `n` tend to zero. -/
theorem deviations_tend_to_zero (ha : 0 < a) (hb : 0 < b) (hc : 0 < c) (hd : 0 < d) (hρ : 0 < ρ)
    (hr : ∀ t, T0 < t → HasDerivAt r (a * (-c * n t - r t)) t)
    (hn : ∀ t, T0 < t → HasDerivAt n (b * (phi d ρ (r t) - n t)) t) :
    Tendsto r atTop (𝓝 0) ∧ Tendsto n atTop (𝓝 0) := by
  -- the Lyapunov function and its derivative
  have hV : ∀ t, T0 < t → HasDerivAt (fun s => 2 * b * Phi d ρ (r s) + a * c * (n s * n s))
      (-(2 * a * b * (phi d ρ (r t) * r t)) - 2 * a * b * c * (n t * n t)) t := by
    intro t ht
    have h1 := (hasDerivAt_Phi_comp d ρ (hr t ht)).const_mul (2 * b)
    have h2 : HasDerivAt (fun s => n s * n s)
        (b * (phi d ρ (r t) - n t) * n t + n t * (b * (phi d ρ (r t) - n t))) t :=
      (hn t ht).mul (hn t ht)
    exact (h1.add (h2.const_mul (a * c))).congr_deriv (by ring)
  have hVd_nonpos : ∀ t, -(2 * a * b * (phi d ρ (r t) * r t)) - 2 * a * b * c * (n t * n t) ≤ 0 := by
    intro t
    have h1 := phi_mul_self_nonneg hd hρ (r t)
    have h2 := mul_self_nonneg (n t)
    have h3 : 0 ≤ 2 * a * b * (phi d ρ (r t) * r t) := by positivity
    have h4 : 0 ≤ 2 * a * b * c * (n t * n t) := by positivity
    linarith
  set t1 : ℝ := T0 + 1 with ht1
  have ht1T : T0 < t1 := by rw [ht1]; linarith
  have hVanti : AntitoneOn (fun s => 2 * b * Phi d ρ (r s) + a * c * (n s * n s)) (Ici t1) := by
    apply antitoneOn_of_deriv_nonpos (convex_Ici t1)
    · exact fun t ht => (hV t (lt_of_lt_of_le ht1T ht)).continuousAt.continuousWithinAt
    · exact fun t ht =>
        (hV t (lt_of_lt_of_le ht1T (interior_subset ht))).differentiableAt.differentiableWithinAt
    · intro t ht
      rw [interior_Ici] at ht
      rw [(hV t (lt_trans ht1T ht)).deriv]
      exact hVd_nonpos t
  have hVnn : ∀ t, 0 ≤ 2 * b * Phi d ρ (r t) + a * c * (n t * n t) := fun t => by
    have h1 := Phi_nonneg hd hρ (r t)
    have h2 := mul_self_nonneg (n t)
    positivity
  set V1 : ℝ := 2 * b * Phi d ρ (r t1) + a * c * (n t1 * n t1) with hV1
  have hVle : ∀ t, t1 ≤ t → 2 * b * Phi d ρ (r t) + a * c * (n t * n t) ≤ V1 := fun t ht =>
    hVanti (mem_Ici.mpr le_rfl) (mem_Ici.mpr ht) ht
  -- n is bounded
  set K : ℝ := V1 / (a * c) with hK
  have hK0 : 0 ≤ K := div_nonneg (hVnn t1) (by positivity)
  set Bn : ℝ := K + 1 with hBn
  have hBn0 : 0 < Bn := by rw [hBn]; linarith
  have hnB : ∀ t, t1 ≤ t → |n t| ≤ Bn := by
    intro t ht
    have h1 := hVle t ht
    have h2 : 0 ≤ 2 * b * Phi d ρ (r t) := by have := Phi_nonneg hd hρ (r t); positivity
    have h3 : a * c * (n t * n t) ≤ V1 := by linarith
    have h4 : n t * n t ≤ K := by
      rw [hK, le_div_iff₀ (by positivity)]; linarith
    rcases le_total |n t| 1 with h | h
    · rw [hBn]; linarith
    · have h5 : |n t| * 1 ≤ |n t| * |n t| := mul_le_mul_of_nonneg_left h (abs_nonneg _)
      rw [abs_mul_abs_self] at h5
      rw [hBn]; linarith
  -- r is bounded, because it follows -c n
  have hu_up : ∀ᶠ t in atTop, (fun t => -c * n t) t ≤ c * Bn := eventually_atTop.mpr ⟨t1, fun t ht => by
    have := (abs_le.mp (hnB t ht)).1
    show -c * n t ≤ c * Bn
    nlinarith⟩
  have hu_lo : ∀ᶠ t in atTop, -(c * Bn) ≤ (fun t => -c * n t) t := eventually_atTop.mpr ⟨t1, fun t ht => by
    have := (abs_le.mp (hnB t ht)).2
    show -(c * Bn) ≤ -c * n t
    nlinarith⟩
  have hr_up := lag_upper ha (u := fun t => -c * n t) hr hu_up one_pos
  have hr_lo := lag_lower ha (u := fun t => -c * n t) hr hu_lo one_pos
  set Br : ℝ := c * Bn + 1 with hBr
  have hBr0 : 0 < Br := by rw [hBr]; positivity
  obtain ⟨T2, hT2⟩ := eventually_atTop.mp (hr_up.and hr_lo)
  set T3 : ℝ := max T2 t1 with hT3
  have hT3a : T2 ≤ T3 := le_max_left _ _
  have hT3b : t1 ≤ T3 := le_max_right _ _
  have hT3T : T0 < T3 := lt_of_lt_of_le ht1T hT3b
  have hrB : ∀ t, T3 < t → |r t| ≤ Br := fun t ht => by
    obtain ⟨h1, h2⟩ := hT2 t (by linarith)
    rw [abs_le, hBr]; constructor <;> linarith
  have hnB' : ∀ t, T3 < t → |n t| ≤ Bn := fun t ht => hnB t (by linarith)
  -- so r and n change at bounded rates
  set Lr : ℝ := a * (c * Bn + Br) with hLr
  set Ln : ℝ := b * (d * Br + Bn) with hLn
  have hLr0 : 0 < Lr := by rw [hLr]; positivity
  have hLn0 : 0 < Ln := by rw [hLn]; positivity
  have hphiB : ∀ t, T3 < t → |phi d ρ (r t)| ≤ d * Br := fun t ht =>
    le_trans (abs_phi_le hd.le hρ.le (r t)) (mul_le_mul_of_nonneg_left (hrB t ht) hd.le)
  have hrd : ∀ t, T3 < t → |a * (-c * n t - r t)| ≤ Lr := fun t ht => by
    rw [abs_mul, abs_of_pos ha, hLr]
    apply mul_le_mul_of_nonneg_left _ ha.le
    have h1 : |-c * n t - r t| ≤ |-c * n t| + |r t| := abs_sub _ _
    have h2 : |-c * n t| = c * |n t| := by rw [abs_mul, abs_neg, abs_of_pos hc]
    have h3 : c * |n t| ≤ c * Bn := mul_le_mul_of_nonneg_left (hnB' t ht) hc.le
    linarith [hrB t ht]
  have hnd : ∀ t, T3 < t → |b * (phi d ρ (r t) - n t)| ≤ Ln := fun t ht => by
    rw [abs_mul, abs_of_pos hb, hLn]
    apply mul_le_mul_of_nonneg_left _ hb.le
    have h1 : |phi d ρ (r t) - n t| ≤ |phi d ρ (r t)| + |n t| := abs_sub _ _
    linarith [hphiB t ht, hnB' t ht]
  have hrl : ∀ s t, T3 < s → s ≤ t → |r t - r s| ≤ Lr * (t - s) := fun s t hs hst =>
    abs_change_le (T0 := T3) (fun u hu => hr u (lt_trans hT3T hu)) hrd hs hst
  have hnl : ∀ s t, T3 < s → s ≤ t → |n t - n s| ≤ Ln * (t - s) := fun s t hs hst =>
    abs_change_le (T0 := T3) (fun u hu => hn u (lt_trans hT3T hu)) hnd hs hst
  -- V converges, because it decreases and is bounded below
  have hVlim : ∃ L, Tendsto (fun s => 2 * b * Phi d ρ (r s) + a * c * (n s * n s)) atTop (𝓝 L) := by
    have hWanti : Antitone (fun s => 2 * b * Phi d ρ (r (max s t1)) + a * c * (n (max s t1) * n (max s t1))) :=
      fun s t hst => hVanti (mem_Ici.mpr (le_max_right _ _)) (mem_Ici.mpr (le_max_right _ _))
        (max_le_max hst le_rfl)
    have hWbdd : BddBelow (range fun s =>
        2 * b * Phi d ρ (r (max s t1)) + a * c * (n (max s t1) * n (max s t1))) :=
      ⟨0, by rintro _ ⟨s, rfl⟩; exact hVnn (max s t1)⟩
    refine ⟨_, (tendsto_atTop_ciInf hWanti hWbdd).congr' ?_⟩
    filter_upwards [eventually_ge_atTop t1] with s hs
    rw [max_eq_left hs]
  obtain ⟨L, hL⟩ := hVlim
  -- the derivative of V changes at a bounded rate
  set K1 : ℝ := 4 * a * b * d * Br * Lr + 4 * a * b * c * Bn * Ln + 1 with hK1
  have hK10 : 0 < K1 := by rw [hK1]; positivity
  have hgl : ∀ s t, T3 < s → s ≤ t →
      |(-(2 * a * b * (phi d ρ (r t) * r t)) - 2 * a * b * c * (n t * n t))
        - (-(2 * a * b * (phi d ρ (r s) * r s)) - 2 * a * b * c * (n s * n s))| ≤ K1 * (t - s) := by
    intro s t hs hst
    have ht : T3 < t := lt_of_lt_of_le hs hst
    have hdr := hrl s t hs hst
    have hdn := hnl s t hs hst
    have hA : |phi d ρ (r t) * r t - phi d ρ (r s) * r s| ≤ 2 * d * Br * (Lr * (t - s)) := by
      have e : phi d ρ (r t) * r t - phi d ρ (r s) * r s
          = phi d ρ (r t) * (r t - r s) + r s * (phi d ρ (r t) - phi d ρ (r s)) := by ring
      rw [e]
      have h1 : |phi d ρ (r t) * (r t - r s)| ≤ d * Br * (Lr * (t - s)) := by
        rw [abs_mul]
        exact mul_le_mul (hphiB t ht) hdr (abs_nonneg _) (by positivity)
      have h2 : |r s * (phi d ρ (r t) - phi d ρ (r s))| ≤ Br * (d * (Lr * (t - s))) := by
        rw [abs_mul]
        have h3 := abs_phi_sub_le hd.le ρ (r t) (r s)
        have h4 : d * |r t - r s| ≤ d * (Lr * (t - s)) := mul_le_mul_of_nonneg_left hdr hd.le
        exact mul_le_mul (hrB s hs) (le_trans h3 h4) (abs_nonneg _) hBr0.le
      have h5 := abs_add_le (phi d ρ (r t) * (r t - r s)) (r s * (phi d ρ (r t) - phi d ρ (r s)))
      have e2 : d * Br * (Lr * (t - s)) + Br * (d * (Lr * (t - s))) = 2 * d * Br * (Lr * (t - s)) := by
        ring
      linarith
    have hB : |n t * n t - n s * n s| ≤ 2 * Bn * (Ln * (t - s)) := by
      have e : n t * n t - n s * n s = (n t + n s) * (n t - n s) := by ring
      rw [e, abs_mul]
      have h1 : |n t + n s| ≤ 2 * Bn := by
        have := abs_add_le (n t) (n s)
        linarith [hnB' t ht, hnB' s hs]
      exact mul_le_mul h1 hdn (abs_nonneg _) (by positivity)
    have e : (-(2 * a * b * (phi d ρ (r t) * r t)) - 2 * a * b * c * (n t * n t))
        - (-(2 * a * b * (phi d ρ (r s) * r s)) - 2 * a * b * c * (n s * n s))
        = -(2 * a * b) * (phi d ρ (r t) * r t - phi d ρ (r s) * r s)
          + -(2 * a * b * c) * (n t * n t - n s * n s) := by ring
    rw [e]
    have h1 : |-(2 * a * b) * (phi d ρ (r t) * r t - phi d ρ (r s) * r s)|
        ≤ 2 * a * b * (2 * d * Br * (Lr * (t - s))) := by
      rw [abs_mul, abs_neg, abs_of_pos (by positivity : (0 : ℝ) < 2 * a * b)]
      exact mul_le_mul_of_nonneg_left hA (by positivity)
    have h2 : |-(2 * a * b * c) * (n t * n t - n s * n s)|
        ≤ 2 * a * b * c * (2 * Bn * (Ln * (t - s))) := by
      rw [abs_mul, abs_neg, abs_of_pos (by positivity : (0 : ℝ) < 2 * a * b * c)]
      exact mul_le_mul_of_nonneg_left hB (by positivity)
    have h3 := abs_add_le (-(2 * a * b) * (phi d ρ (r t) * r t - phi d ρ (r s) * r s))
      (-(2 * a * b * c) * (n t * n t - n s * n s))
    have hts : 0 ≤ t - s := by linarith
    have e2 : K1 * (t - s) = 2 * a * b * (2 * d * Br * (Lr * (t - s)))
        + 2 * a * b * c * (2 * Bn * (Ln * (t - s))) + (t - s) := by rw [hK1]; ring
    linarith
  have hg0 := barbalat (T0 := T3) hK10 (fun t ht => hV t (lt_trans hT3T ht)) hgl hL
  -- hence n tends to zero
  have hn0 : Tendsto n atTop (𝓝 0) := by
    rw [Metric.tendsto_atTop] at hg0 ⊢
    intro ε hε
    obtain ⟨T, hT⟩ := hg0 (2 * a * b * c * (ε * ε)) (by positivity)
    refine ⟨T, fun t ht => ?_⟩
    have h1 := hT t ht
    rw [Real.dist_eq, sub_zero] at h1 ⊢
    have h2 := (abs_lt.mp h1).1
    have h3 : 0 ≤ 2 * a * b * (phi d ρ (r t) * r t) := by
      have := phi_mul_self_nonneg hd hρ (r t); positivity
    have h4 : 2 * a * b * c * (n t * n t) < 2 * a * b * c * (ε * ε) := by linarith
    have h5 : n t * n t < ε * ε := lt_of_mul_lt_mul_left h4 (by positivity)
    by_contra hcn
    have hcn' : ε ≤ |n t| := not_lt.mp hcn
    have h6 : ε * ε ≤ |n t| * |n t| := mul_le_mul hcn' hcn' hε.le (abs_nonneg _)
    rw [abs_mul_abs_self] at h6
    linarith
  -- n converges and its derivative changes at a bounded rate, so the derivative tends to zero
  set K2 : ℝ := b * (d * Lr + Ln) + 1 with hK2
  have hK20 : 0 < K2 := by rw [hK2]; positivity
  have hg2l : ∀ s t, T3 < s → s ≤ t →
      |b * (phi d ρ (r t) - n t) - b * (phi d ρ (r s) - n s)| ≤ K2 * (t - s) := by
    intro s t hs hst
    have hdr := hrl s t hs hst
    have hdn := hnl s t hs hst
    have e : b * (phi d ρ (r t) - n t) - b * (phi d ρ (r s) - n s)
        = b * ((phi d ρ (r t) - phi d ρ (r s)) - (n t - n s)) := by ring
    rw [e, abs_mul, abs_of_pos hb]
    have h1 : |(phi d ρ (r t) - phi d ρ (r s)) - (n t - n s)|
        ≤ |phi d ρ (r t) - phi d ρ (r s)| + |n t - n s| := abs_sub _ _
    have h2 := abs_phi_sub_le hd.le ρ (r t) (r s)
    have h3 : d * |r t - r s| ≤ d * (Lr * (t - s)) := mul_le_mul_of_nonneg_left hdr hd.le
    have h4 : |(phi d ρ (r t) - phi d ρ (r s)) - (n t - n s)| ≤ (d * Lr + Ln) * (t - s) := by
      have e3 : (d * Lr + Ln) * (t - s) = d * (Lr * (t - s)) + Ln * (t - s) := by ring
      linarith
    have h5 := mul_le_mul_of_nonneg_left h4 hb.le
    have hts : 0 ≤ t - s := by linarith
    have e2 : K2 * (t - s) = b * ((d * Lr + Ln) * (t - s)) + (t - s) := by rw [hK2]; ring
    linarith
  have hg20 := barbalat (T0 := T3) hK20 (fun t ht => hn t (lt_trans hT3T ht)) hg2l hn0
  -- so φ(r) tends to zero
  have hphi0 : Tendsto (fun t => phi d ρ (r t)) atTop (𝓝 0) := by
    have h1 : Tendsto (fun t => b * (phi d ρ (r t) - n t) / b + n t) atTop (𝓝 (0 / b + 0)) :=
      (hg20.div_const b).add hn0
    have e : (fun t => b * (phi d ρ (r t) - n t) / b + n t) = fun t => phi d ρ (r t) := by
      funext t; field_simp; ring
    rw [e] at h1
    simpa using h1
  -- and r tends to zero
  have hr0 : Tendsto r atTop (𝓝 0) := by
    rw [Metric.tendsto_atTop] at hphi0 ⊢
    intro ε hε
    have hε' : 0 < min ε ρ := lt_min hε hρ
    obtain ⟨T, hT⟩ := hphi0 (d * min ε ρ) (by positivity)
    refine ⟨T, fun t ht => ?_⟩
    have h1 := hT t ht
    rw [Real.dist_eq, sub_zero] at h1 ⊢
    unfold phi at h1
    rcases le_total 0 (r t + ρ) with h | h
    · rw [max_eq_left h] at h1
      have e : d * (r t + ρ) - d * ρ = d * r t := by ring
      rw [e, abs_mul, abs_of_pos hd] at h1
      have h2 : |r t| < min ε ρ := lt_of_mul_lt_mul_left h1 hd.le
      exact lt_of_lt_of_le h2 (min_le_left _ _)
    · rw [max_eq_right h] at h1
      have e : d * 0 - d * ρ = -(d * ρ) := by ring
      rw [e, abs_neg, abs_of_pos (mul_pos hd hρ)] at h1
      have h2 : ρ < min ε ρ := lt_of_mul_lt_mul_left h1 hd.le
      exact absurd h2 (not_lt.mpr (min_le_right _ _))
  exact ⟨hr0, hn0⟩

end Main

/-! ## Every path leads to the plateau -/

/-- **Proposition 1.** Every solution of `R' = a (q0 - c N - R)`, `N' = b (d (R - u0)⁺ - N)` converges to
the plateau, for all positive `a`, `b`, `c`, `d` and from every start. -/
theorem plateau_global {a b c d q0 u0 T0 : ℝ} {R N : ℝ → ℝ} (ha : 0 < a) (hb : 0 < b) (hc : 0 < c)
    (hd : 0 < d) (hq : u0 < q0)
    (hR : ∀ t, T0 < t → HasDerivAt R (a * (q0 - c * N t - R t)) t)
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (d * max (R t - u0) 0 - N t)) t) :
    Tendsto R atTop (𝓝 (u0 + (q0 - u0) / (1 + c * d))) ∧
      Tendsto N atTop (𝓝 (d * (q0 - u0) / (1 + c * d))) := by
  set ρ : ℝ := (q0 - u0) / (1 + c * d) with hρdef
  have hpos : 0 < 1 + c * d := by positivity
  have hρ : 0 < ρ := div_pos (sub_pos.mpr hq) hpos
  have hρeq : ρ * (1 + c * d) = q0 - u0 := by rw [hρdef]; field_simp
  have hr : ∀ t, T0 < t → HasDerivAt (fun s => R s - (u0 + ρ))
      (a * (-c * (fun s => N s - d * ρ) t - (fun s => R s - (u0 + ρ)) t)) t := by
    intro t ht
    refine ((hR t ht).sub_const (u0 + ρ)).congr_deriv ?_
    show a * (q0 - c * N t - R t) = a * (-c * (N t - d * ρ) - (R t - (u0 + ρ)))
    linear_combination (-a) * hρeq
  have hn : ∀ t, T0 < t → HasDerivAt (fun s => N s - d * ρ)
      (b * (phi d ρ ((fun s => R s - (u0 + ρ)) t) - (fun s => N s - d * ρ) t)) t := by
    intro t ht
    refine ((hN t ht).sub_const (d * ρ)).congr_deriv ?_
    show b * (d * max (R t - u0) 0 - N t) = b * (phi d ρ (R t - (u0 + ρ)) - (N t - d * ρ))
    unfold phi
    have e : R t - (u0 + ρ) + ρ = R t - u0 := by ring
    rw [e]; ring
  obtain ⟨h1, h2⟩ := deviations_tend_to_zero ha hb hc hd hρ hr hn
  constructor
  · have := h1.add_const (u0 + ρ)
    simpa using this
  · have e : d * (q0 - u0) / (1 + c * d) = d * ρ := by rw [hρdef]; ring
    rw [e]
    have := h2.add_const (d * ρ)
    simpa using this

/-! ## The ceiling (Proposition 3, last part) -/

/-- **The crowd never exceeds `(1 + G) N* = d (q0 - u0)`.** If at some moment the crowd is between `0` and
`d (q0 - u0)` and reputation is at most `q0`, then this stays so for ever. -/
theorem ceiling_dynamics {a b c d q0 u0 T0 t0 : ℝ} {R N : ℝ → ℝ} (ha : 0 < a) (hb : 0 < b) (hc : 0 < c)
    (hd : 0 < d) (hq : u0 < q0) (ht0 : T0 < t0)
    (hR : ∀ t, T0 < t → HasDerivAt R (a * (q0 - c * N t - R t)) t)
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (d * max (R t - u0) 0 - N t)) t)
    (hN0 : 0 ≤ N t0) (hN1 : N t0 ≤ d * (q0 - u0)) (hR0 : R t0 ≤ q0) :
    ∀ t, t0 ≤ t → 0 ≤ N t ∧ N t ≤ d * (q0 - u0) ∧ R t ≤ q0 := by
  have hNnn : ∀ t, t0 ≤ t → 0 ≤ N t :=
    lag_stays_ge hb ht0 (u := fun t => d * max (R t - u0) 0) hN
      (fun t _ => mul_nonneg hd.le (le_max_right _ _)) hN0
  have hRle : ∀ t, t0 ≤ t → R t ≤ q0 :=
    lag_stays_le ha ht0 (u := fun t => q0 - c * N t) hR
      (fun t ht => by
        have := mul_nonneg hc.le (hNnn t ht)
        show q0 - c * N t ≤ q0
        linarith) hR0
  have hNle : ∀ t, t0 ≤ t → N t ≤ d * (q0 - u0) :=
    lag_stays_le hb ht0 (u := fun t => d * max (R t - u0) 0) hN
      (fun t ht => by
        show d * max (R t - u0) 0 ≤ d * (q0 - u0)
        apply mul_le_mul_of_nonneg_left _ hd.le
        exact max_le (by linarith [hRle t ht]) (by linarith)) hN1
  exact fun t ht => ⟨hNnn t ht, hNle t ht, hRle t ht⟩

/-- `d (q0 - u0)` is `(1 + G)` times the plateau. -/
theorem ceiling_eq {c d q0 u0 : ℝ} (hc : 0 < c) (hd : 0 < d) :
    d * (q0 - u0) = (1 + c * d) * (d * (q0 - u0) / (1 + c * d)) := by
  have : (1 + c * d) ≠ 0 := by positivity
  field_simp

end Crowding.Plateau
