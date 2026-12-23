/-
Crowding Out the Good, Section 7 ("What the model suggests"), from the equations of motion.

1. Proposition 18. A share `s < 1/2` of the crowd does the opposite of the news:
     N' = b (d (s (q0 - u0) + (1 - 2 s) (R - u0)⁺) - N),   Q = q0 - c N.
   If (1 - 2 s) c d < 1, the crowd settles for every fading-memory average R of Q and from every start. The change of
   variable N = M + d s (q0 - u0) turns the equation into that of the gain rule, with a lower ceiling and a lower gain.

2. Proposition 17. For any news R at all, the long-run covariance of quality with the demand D = d (R - u0)⁺ that the
   news calls up is -c times the variance of the crowd. So visits made in proportion to the news meet a quality below
   the average over time. Exact over a period for a periodic crowd; in the limit for any bounded one.

Checked with Lean 4.36.0 and Mathlib v4.36.0, together with Dynamics.lean.
-/
import Dynamics
import Mathlib.MeasureTheory.Integral.IntervalIntegral.FundThmCalculus

open Filter Topology MeasureTheory

namespace Crowding

/-! ## The opposite, taken up by many -/

section Contrarian

variable {b c d q0 u0 s T0 : ℝ} {N R : ℝ → ℝ}

/-- The two ways of writing the demand agree. -/
theorem contrarian_demand (s x D : ℝ) : (1 - s) * x + s * (D - x) = s * D + (1 - 2 * s) * x := by ring

/-- The shifted crowd obeys the equation of the gain rule. -/
theorem contrarian_shift
    (hN : ∀ t, T0 < t →
      HasDerivAt N (b * (d * ((1 - s) * max (R t - u0) 0 + s * (q0 - u0 - max (R t - u0) 0)) - N t)) t) :
    ∀ t, T0 < t → HasDerivAt (fun t => N t - d * s * (q0 - u0))
      (b * (d * (1 - 2 * s) * max (R t - u0) 0 - (N t - d * s * (q0 - u0)))) t :=
  fun t ht => ((hN t ht).sub_const _).congr_deriv (by ring)

/-- **Proposition 18, first case** (`s G ≤ 1`, strict): the crowd settles, from every start. -/
theorem contrarian_settles (hb : 0 < b) (hc : 0 < c) (hd : 0 < d) (hq : u0 < q0) (hs : s < 1 / 2)
    (hG : (1 - 2 * s) * (c * d) < 1) (hsG : s * (c * d) < 1)
    (hN : ∀ t, T0 < t →
      HasDerivAt N (b * (d * ((1 - s) * max (R t - u0) 0 + s * (q0 - u0 - max (R t - u0) 0)) - N t)) t)
    (hR : FadingMemory (fun t => q0 - c * N t) R) :
    Tendsto (fun t => q0 - c * N t) atTop
      (𝓝 (u0 + (q0 - u0) * ((1 - s * (c * d)) / (1 + (1 - 2 * s) * (c * d))))) := by
  have hs' : 0 < 1 - 2 * s := by linarith
  have hd' : 0 < d * (1 - 2 * s) := mul_pos hd hs'
  have hq' : 0 < q0 - u0 := sub_pos.mpr hq
  have hlow : u0 < q0 - c * (d * s * (q0 - u0)) := by nlinarith
  have hR' : FadingMemory (fun t => (q0 - c * (d * s * (q0 - u0))) - c * (N t - d * s * (q0 - u0))) R := by
    have e : (fun t => (q0 - c * (d * s * (q0 - u0))) - c * (N t - d * s * (q0 - u0)))
        = fun t => q0 - c * N t := by funext t; ring
    rw [e]; exact hR
  have h := gain_rule_dynamics hb hc hd' hlow (by nlinarith) (contrarian_shift hN) hR'
  have h2 := (h.const_mul c).const_sub (q0 - c * (d * s * (q0 - u0)))
  obtain ⟨X, hX⟩ : ∃ X, X = 1 + (1 - 2 * s) * (c * d) := ⟨_, rfl⟩
  have hX0 : X ≠ 0 := by rw [hX]; positivity
  have hX' : 1 + c * (d * (1 - 2 * s)) = X := by rw [hX]; ring
  rw [hX'] at h2
  rw [← hX]
  convert h2 using 1
  · funext t; ring
  · congr 1; field_simp; rw [hX]; ring

/-- **Proposition 18, second case** (`1 ≤ s G`): the crowd settles, at a quality no better than the alternative. -/
theorem contrarian_settles_low (hb : 0 < b) (hc : 0 < c) (hd : 0 < d) (hq : u0 < q0) (hs : s < 1 / 2)
    (hsG : 1 ≤ s * (c * d))
    (hN : ∀ t, T0 < t →
      HasDerivAt N (b * (d * ((1 - s) * max (R t - u0) 0 + s * (q0 - u0 - max (R t - u0) 0)) - N t)) t)
    (hR : FadingMemory (fun t => q0 - c * N t) R) :
    Tendsto (fun t => q0 - c * N t) atTop (𝓝 (u0 + (q0 - u0) * (1 - s * (c * d)))) := by
  have hs' : 0 < 1 - 2 * s := by linarith
  have hd' : 0 < d * (1 - 2 * s) := mul_pos hd hs'
  have hq' : 0 < q0 - u0 := sub_pos.mpr hq
  have hM := contrarian_shift hN
  rw [Metric.tendsto_atTop]
  intro ε hε
  set k : ℝ := 2 * (c + 1) * (d * (1 - 2 * s) + 1) with hk
  have hk0 : 0 < k := by positivity
  set e : ℝ := ε / (2 * (c * k + c + 1)) with he
  have he0 : 0 < e := by positivity
  have hee : 2 * (c * k + c + 1) * e = ε := by rw [he]; field_simp
  have hlo := lag_lower hb hM (m := 0) (Eventually.of_forall fun t => by positivity) he0
  have hQ : ∀ᶠ t in atTop, q0 - c * N t ≤ u0 + c * e := hlo.mono fun t ht => by nlinarith
  have hRu := hR.upper _ hQ e he0
  have hin : ∀ᶠ t in atTop, d * (1 - 2 * s) * max (R t - u0) 0 ≤ d * (1 - 2 * s) * (c * e + e) :=
    hRu.mono fun t ht => mul_le_mul_of_nonneg_left (max_le (by linarith) (by positivity)) hd'.le
  have hup := lag_upper hb hM hin he0
  obtain ⟨T, hT⟩ := eventually_atTop.mp (hlo.and hup)
  refine ⟨T, fun t ht => ?_⟩
  obtain ⟨h1, h2⟩ := hT t ht
  have hx : q0 - c * N t - (u0 + (q0 - u0) * (1 - s * (c * d))) = -(c * (N t - d * s * (q0 - u0))) := by ring
  rw [Real.dist_eq, hx, abs_neg, abs_mul, abs_of_pos hc]
  have h3 : d * (1 - 2 * s) * (c * e + e) + e ≤ k * e := by
    rw [hk]; nlinarith [mul_pos hd' he0, mul_pos hc he0, mul_pos (mul_pos hd' hc) he0]
  have h4 : |N t - d * s * (q0 - u0)| ≤ k * e + e := by
    rw [abs_le]; constructor <;> nlinarith [mul_pos hk0 he0]
  have h5 := mul_le_mul_of_nonneg_left h4 hc.le
  nlinarith [mul_pos (mul_pos hc hk0) he0, mul_pos hc he0]

/-- The settled quality is below the plateau (first case). -/
theorem contrarian_below_plateau {G s : ℝ} (hG : 1 < G) (hs : 0 < s) (hs2 : s < 1 / 2) :
    (1 - s * G) / (1 + (1 - 2 * s) * G) < 1 / (1 + G) := by
  have h1 : 0 < 1 + (1 - 2 * s) * G := by nlinarith
  rw [div_lt_div_iff₀ h1 (by linarith)]
  nlinarith [mul_pos hs (by linarith : 0 < G), mul_pos (mul_pos hs (by linarith : 0 < G)) (sub_pos.mpr hG)]

end Contrarian

/-! ## Good news is a reason to stay away -/

section Average

variable {b c q0 t0 : ℝ} {N D : ℝ → ℝ}

/-- The mean of `f` over `[t0, t0 + T]`. -/
noncomputable def avg (t0 T : ℝ) (f : ℝ → ℝ) : ℝ := (∫ t in t0..(t0 + T), f t) / T

/-- The excess of demand over the crowd integrates to the change in the crowd. -/
theorem integral_excess (hb : 0 < b) (hNc : Continuous N) (hDc : Continuous D) {T : ℝ} (hT : 0 ≤ T)
    (hN : ∀ t, t0 < t → HasDerivAt N (b * (D t - N t)) t) :
    ∫ t in t0..(t0 + T), (D t - N t) = (N (t0 + T) - N t0) / b := by
  have h := intervalIntegral.integral_eq_sub_of_hasDerivAt_of_le (by linarith : t0 ≤ t0 + T)
    (hNc.continuousOn) (fun x hx => hN x hx.1)
    ((continuous_const.mul (hDc.sub hNc)).intervalIntegrable t0 (t0 + T))
  rw [intervalIntegral.integral_const_mul] at h
  field_simp; linarith

/-- The same, weighted by the crowd. -/
theorem integral_excess_mul (hb : 0 < b) (hNc : Continuous N) (hDc : Continuous D) {T : ℝ} (hT : 0 ≤ T)
    (hN : ∀ t, t0 < t → HasDerivAt N (b * (D t - N t)) t) :
    ∫ t in t0..(t0 + T), N t * (D t - N t) = (N (t0 + T) ^ 2 - N t0 ^ 2) / (2 * b) := by
  have hd : ∀ x ∈ Set.Ioo t0 (t0 + T), HasDerivAt (fun t => N t ^ 2) (2 * b * (N x * (D x - N x))) x := by
    intro x hx
    have h1 : HasDerivAt (fun t => N t * N t) (b * (D x - N x) * N x + N x * (b * (D x - N x))) x :=
      (hN x hx.1).mul (hN x hx.1)
    have e : (fun t => N t ^ 2) = fun t => N t * N t := by funext t; ring
    rw [e]
    exact h1.congr_deriv (by ring)
  have hc2 : ContinuousOn (fun t => N t ^ 2) (Set.Icc t0 (t0 + T)) := (hNc.pow 2).continuousOn
  have hcont : Continuous fun t => 2 * b * (N t * (D t - N t)) := continuous_const.mul (hNc.mul (hDc.sub hNc))
  have h := intervalIntegral.integral_eq_sub_of_hasDerivAt_of_le (by linarith : t0 ≤ t0 + T) hc2 hd
    (hcont.intervalIntegrable _ _)
  rw [intervalIntegral.integral_const_mul] at h
  field_simp; linarith

/-- The exact identity over a window: covariance of quality and demand, plus `c` times the variance of the crowd,
is a boundary term. -/
theorem covariance_identity (hb : 0 < b) (hNc : Continuous N) (hDc : Continuous D) {T : ℝ} (hT : 0 < T)
    (hN : ∀ t, t0 < t → HasDerivAt N (b * (D t - N t)) t) :
    avg t0 T (fun t => (q0 - c * N t) * D t) - avg t0 T (fun t => q0 - c * N t) * avg t0 T D
      + c * (avg t0 T (fun t => N t ^ 2) - avg t0 T N ^ 2)
      = c * (avg t0 T N * ((N (t0 + T) - N t0) / b / T) - (N (t0 + T) ^ 2 - N t0 ^ 2) / (2 * b) / T) := by
  have iN := hNc.intervalIntegrable (μ := volume) t0 (t0 + T)
  have iD := hDc.intervalIntegrable (μ := volume) t0 (t0 + T)
  have iN2 : IntervalIntegrable (fun t => N t ^ 2) volume t0 (t0 + T) := (hNc.pow 2).intervalIntegrable _ _
  have iND : IntervalIntegrable (fun t => N t * D t) volume t0 (t0 + T) := (hNc.mul hDc).intervalIntegrable _ _
  have e1 := integral_excess hb hNc hDc hT.le hN
  have e2 := integral_excess_mul hb hNc hDc hT.le hN
  rw [intervalIntegral.integral_sub iD iN] at e1
  have e2' : (∫ t in t0..(t0 + T), N t * D t) - ∫ t in t0..(t0 + T), N t ^ 2
      = (N (t0 + T) ^ 2 - N t0 ^ 2) / (2 * b) := by
    rw [← e2, ← intervalIntegral.integral_sub iND iN2]
    exact intervalIntegral.integral_congr fun t _ => by ring
  have e3 : ∫ t in t0..(t0 + T), (q0 - c * N t) * D t
      = q0 * (∫ t in t0..(t0 + T), D t) - c * ∫ t in t0..(t0 + T), N t * D t := by
    rw [← intervalIntegral.integral_const_mul, ← intervalIntegral.integral_const_mul,
      ← intervalIntegral.integral_sub (iD.const_mul q0) (iND.const_mul c)]
    exact intervalIntegral.integral_congr fun t _ => by ring
  have e4 : ∫ t in t0..(t0 + T), (q0 - c * N t) = q0 * T - c * ∫ t in t0..(t0 + T), N t := by
    rw [intervalIntegral.integral_sub intervalIntegrable_const (iN.const_mul c),
      intervalIntegral.integral_const, intervalIntegral.integral_const_mul]
    simp; ring
  unfold avg
  rw [e3, e4, ← e1, ← e2']
  field_simp
  ring

/-- **Proposition 17, for a crowd that repeats.** Over a period, the covariance of quality with the demand called up
by the news is exactly `-c` times the variance of the crowd, whatever the news is. -/
theorem covariance_periodic (hb : 0 < b) (hNc : Continuous N) (hDc : Continuous D) {T : ℝ} (hT : 0 < T)
    (hN : ∀ t, t0 < t → HasDerivAt N (b * (D t - N t)) t) (hper : N (t0 + T) = N t0) :
    avg t0 T (fun t => (q0 - c * N t) * D t) - avg t0 T (fun t => q0 - c * N t) * avg t0 T D
      = -(c * (avg t0 T (fun t => N t ^ 2) - avg t0 T N ^ 2)) := by
  have h := covariance_identity (q0 := q0) (c := c) hb hNc hDc hT hN
  rw [hper] at h; simp only [sub_self, zero_div, mul_zero] at h; linarith

/-- **Proposition 17, in the long run**, for any bounded crowd. -/
theorem covariance_limit (hb : 0 < b) (hNc : Continuous N) (hDc : Continuous D) {B : ℝ}
    (hB : ∀ t, t0 ≤ t → |N t| ≤ B) (hN : ∀ t, t0 < t → HasDerivAt N (b * (D t - N t)) t) :
    Tendsto (fun T => avg t0 T (fun t => (q0 - c * N t) * D t) - avg t0 T (fun t => q0 - c * N t) * avg t0 T D
      + c * (avg t0 T (fun t => N t ^ 2) - avg t0 T N ^ 2)) atTop (𝓝 0) := by
  have hB0 : 0 ≤ B := le_trans (abs_nonneg _) (hB t0 le_rfl)
  have key : Tendsto (fun T : ℝ => |c| * (3 * B ^ 2 / b) / T) atTop (𝓝 0) := tendsto_const_nhds.div_atTop tendsto_id
  refine squeeze_zero_norm' ?_ key
  filter_upwards [eventually_gt_atTop 0] with T hT
  rw [covariance_identity hb hNc hDc hT hN, Real.norm_eq_abs, abs_mul]
  have hA : |avg t0 T N| ≤ B := by
    unfold avg
    rw [abs_div, abs_of_pos hT, div_le_iff₀ hT]
    have := intervalIntegral.norm_integral_le_of_norm_le_const (a := t0) (b := t0 + T) (f := N) (C := B)
      (fun x hx => by
        rw [Set.uIoc_of_le (by linarith)] at hx; exact hB x hx.1.le)
    simpa [abs_of_pos hT] using this
  have h1 := hB t0 le_rfl
  have h2 := hB (t0 + T) (by linarith)
  have d1 : |N (t0 + T) - N t0| ≤ 2 * B := (abs_sub _ _).trans (by linarith)
  have d2 : |N (t0 + T) ^ 2 - N t0 ^ 2| ≤ 2 * B ^ 2 := by
    have a1 := sq_le_sq' (abs_le.mp h1).1 (abs_le.mp h1).2
    have a2 := sq_le_sq' (abs_le.mp h2).1 (abs_le.mp h2).2
    rw [abs_le]; constructor <;> nlinarith [sq_nonneg (N t0), sq_nonneg (N (t0 + T))]
  rw [mul_div_assoc]
  refine mul_le_mul_of_nonneg_left ?_ (abs_nonneg c)
  have t1 : |avg t0 T N * ((N (t0 + T) - N t0) / b / T)| ≤ B * (2 * B / b / T) := by
    rw [abs_mul, abs_div, abs_div, abs_of_pos hb, abs_of_pos hT]
    gcongr
  have t2 : |(N (t0 + T) ^ 2 - N t0 ^ 2) / (2 * b) / T| ≤ 2 * B ^ 2 / (2 * b) / T := by
    rw [abs_div, abs_div, abs_of_pos hT, abs_of_pos (by positivity : 0 < 2 * b)]
    gcongr
  calc _ ≤ _ := abs_sub _ _
    _ ≤ B * (2 * B / b / T) + 2 * B ^ 2 / (2 * b) / T := add_le_add t1 t2
    _ = 3 * B ^ 2 / b / T := by field_simp; ring

/-- Visits in proportion to the demand meet, on average, a quality below the average over time by `c` times the
variance of the crowd over its mean. (`m` mean quality, `q` mean of quality times demand, `n` mean demand.) -/
theorem visit_average {m q n c V : ℝ} (hn : 0 < n) (hc : 0 < c) (hV : 0 < V) (h : q - m * n = -(c * V)) :
    q / n = m - c * V / n ∧ q / n < m := by
  have e : q / n = m - c * V / n := by field_simp; linarith
  exact ⟨e, by rw [e]; linarith [div_pos (mul_pos hc hV) hn]⟩

end Average

end Crowding
