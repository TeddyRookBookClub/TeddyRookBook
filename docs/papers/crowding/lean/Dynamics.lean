/-
Crowding Out the Good: the gain rule (Theorem 6 (i)) proved from the equations of motion.

The crowd obeys  N'(t) = b (d (R(t) - u0)⁺ - N(t)),  quality is  Q = q0 - c N,  and reputation R is any
"fading-memory average" of Q. If the gain G = c d is below one, N(t) converges to the plateau
N* = d (q0 - u0) / (1 + G), whatever the fading-memory average is and wherever the solution starts.

Fading-memory averages proved here to qualify: reputation equal to quality, a delay (fixed, or varying within a
bound), one smoothing stage R' = a (Q - R), and any chain of these.

A solution is a function that satisfies the equation at every time after some starting time T0. Its values
before T0 (the history, which matters when news is delayed) are arbitrary.

Checked with Lean 4.36.0 and Mathlib v4.36.0:   lake env lean Dynamics.lean
-/
import Mathlib.Analysis.Calculus.Deriv.MeanValue
import Mathlib.Analysis.SpecialFunctions.ExpDeriv
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Ring

open Filter Topology

namespace Crowding

/-! ## A first-order lag follows its input -/

/-- If `N' = b (u - N)` after time `T0` and the input `u` is eventually at most `M`, then `N` is eventually at
most `M + ε`. -/
theorem lag_upper {b : ℝ} (hb : 0 < b) {u N : ℝ → ℝ} {T0 : ℝ}
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (u t - N t)) t) {M : ℝ} (hu : ∀ᶠ t in atTop, u t ≤ M)
    {ε : ℝ} (hε : 0 < ε) : ∀ᶠ t in atTop, N t ≤ M + ε := by
  obtain ⟨T', hT'⟩ := eventually_atTop.mp hu
  set T : ℝ := max T' (T0 + 1) with hTdef
  have hT : ∀ t, T ≤ t → u t ≤ M := fun t ht => hT' t (le_trans (le_max_left _ _) ht)
  have hT0 : T0 < T := lt_of_lt_of_le (by linarith) (le_max_right T' (T0 + 1))
  -- g(t) = (N(t) - M) e^{bt} does not increase after T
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
    · exact fun t ht => (hg t (lt_of_lt_of_le hT0 (interior_subset ht))).differentiableAt.differentiableWithinAt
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
  -- e^{bt} ≥ e^{bT} (1 + b (t - T))
  have hexp : Real.exp (b * T) * (1 + b * (t - T)) ≤ Real.exp (b * t) := by
    have e : Real.exp (b * t) = Real.exp (b * T) * Real.exp (b * (t - T)) := by
      rw [← Real.exp_add]; congr 1; ring
    rw [e]
    exact mul_le_mul_of_nonneg_left (by linarith [Real.add_one_le_exp (b * (t - T))]) hET.le
  -- b (t - T) ≥ K / ε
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

/-- The mirror image: if the input is eventually at least `m`, then `N` is eventually at least `m - ε`. -/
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

/-! ## Fading-memory averages -/

/-- `R` is a fading-memory average of `Q`: eventual bounds on `Q` pass to `R`, up to any margin. -/
structure FadingMemory (Q R : ℝ → ℝ) : Prop where
  upper : ∀ M, (∀ᶠ t in atTop, Q t ≤ M) → ∀ ε > 0, ∀ᶠ t in atTop, R t ≤ M + ε
  lower : ∀ m, (∀ᶠ t in atTop, m ≤ Q t) → ∀ ε > 0, ∀ᶠ t in atTop, m - ε ≤ R t

/-- Reputation equal to quality. -/
theorem FadingMemory.refl (Q : ℝ → ℝ) : FadingMemory Q Q where
  upper := fun _ h ε hε => h.mono fun _ ht => by linarith
  lower := fun _ h ε hε => h.mono fun _ ht => by linarith

/-- News that is late by a delay that may change over time but stays between `0` and `τmax`. -/
theorem FadingMemory.delay (Q : ℝ → ℝ) (τ : ℝ → ℝ) (τmax : ℝ) (hτ : ∀ t, τ t ≤ τmax) :
    FadingMemory Q (fun t => Q (t - τ t)) where
  upper := by
    intro M h ε hε
    obtain ⟨T, hT⟩ := eventually_atTop.mp h
    exact eventually_atTop.mpr ⟨T + τmax, fun t ht => by
      have := hT (t - τ t) (by linarith [hτ t]); linarith⟩
  lower := by
    intro m h ε hε
    obtain ⟨T, hT⟩ := eventually_atTop.mp h
    exact eventually_atTop.mpr ⟨T + τmax, fun t ht => by
      have := hT (t - τ t) (by linarith [hτ t]); linarith⟩

/-- One smoothing stage, `R' = a (Q - R)`. -/
theorem FadingMemory.stage {a : ℝ} (ha : 0 < a) {Q R : ℝ → ℝ} {T0 : ℝ}
    (hR : ∀ t, T0 < t → HasDerivAt R (a * (Q t - R t)) t) : FadingMemory Q R where
  upper := fun _ h _ hε => lag_upper ha hR h hε
  lower := fun _ h _ hε => lag_lower ha hR h hε

/-- A chain: a fading-memory average of a fading-memory average is one. -/
theorem FadingMemory.trans {Q R S : ℝ → ℝ} (h1 : FadingMemory Q R) (h2 : FadingMemory R S) :
    FadingMemory Q S where
  upper := by
    intro M h ε hε
    have hR := h1.upper M h (ε / 2) (by positivity)
    have hS := h2.upper (M + ε / 2) hR (ε / 2) (by positivity)
    exact hS.mono fun t ht => by linarith
  lower := by
    intro m h ε hε
    have hR := h1.lower m h (ε / 2) (by positivity)
    have hS := h2.lower (m - ε / 2) hR (ε / 2) (by positivity)
    exact hS.mono fun t ht => by linarith

/-! ## The gain rule -/

section GainRule

variable {b c d q0 u0 T0 : ℝ} {N R : ℝ → ℝ}

/-- One trip round the loop: if the crowd is eventually within `D` of the plateau, it is eventually within
`G D + η` of it. -/
theorem loop_contracts (hb : 0 < b) (hc : 0 < c) (hd : 0 < d) (hq : u0 < q0)
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (d * max (R t - u0) 0 - N t)) t)
    (hR : FadingMemory (fun t => q0 - c * N t) R)
    {D : ℝ} (hD : ∀ᶠ t in atTop, |N t - d * (q0 - u0) / (1 + c * d)| ≤ D)
    {η : ℝ} (hη : 0 < η) :
    ∀ᶠ t in atTop, |N t - d * (q0 - u0) / (1 + c * d)| ≤ c * d * D + η := by
  set Ns : ℝ := d * (q0 - u0) / (1 + c * d) with hNs
  have hpos : 0 < 1 + c * d := by positivity
  have hne : (1 + c * d) ≠ 0 := hpos.ne'
  have hq' : 0 < q0 - u0 := sub_pos.mpr hq
  -- the plateau quality, and the plateau as the response to it
  set Qs : ℝ := q0 - c * Ns with hQs
  have hQsu : Qs - u0 = (q0 - u0) / (1 + c * d) := by
    rw [hQs, hNs]; field_simp; ring
  have hQsu0 : 0 ≤ Qs - u0 := by rw [hQsu]; exact div_nonneg hq'.le hpos.le
  have hNsQ : Ns = d * max (Qs - u0) 0 := by
    rw [max_eq_left hQsu0, hQsu, hNs]; ring
  -- margins
  set δ : ℝ := η / (2 * d) with hδ
  have hδ0 : 0 < δ := by positivity
  have hdδ : d * δ = η / 2 := by rw [hδ]; field_simp
  -- quality is eventually within c D of Qs
  have hQup : ∀ᶠ t in atTop, q0 - c * N t ≤ Qs + c * D := hD.mono fun t ht => by
    have := (abs_le.mp ht).1
    have h2 : c * (Ns - D) ≤ c * N t := mul_le_mul_of_nonneg_left (by linarith) hc.le
    rw [hQs]; nlinarith
  have hQlo : ∀ᶠ t in atTop, Qs - c * D ≤ q0 - c * N t := hD.mono fun t ht => by
    have := (abs_le.mp ht).2
    have h2 : c * N t ≤ c * (Ns + D) := mul_le_mul_of_nonneg_left (by linarith) hc.le
    rw [hQs]; nlinarith
  -- so is reputation, up to δ
  have hRup := hR.upper _ hQup δ hδ0
  have hRlo := hR.lower _ hQlo δ hδ0
  -- the crowd's input is within d (c D + δ) of the plateau
  have hIup : ∀ᶠ t in atTop, d * max (R t - u0) 0 ≤ Ns + (c * d * D + η / 2) := hRup.mono fun t ht => by
    have h1 : |max (R t - u0) 0 - max (Qs - u0) 0| ≤ |(R t - u0) - (Qs - u0)| :=
      abs_max_sub_max_le_abs _ _ _
    have h2 : max (R t - u0) 0 - max (Qs - u0) 0 ≤ |max (R t - u0) 0 - max (Qs - u0) 0| := le_abs_self _
    have h3 : max (R t - u0) 0 ≤ max (Qs - u0) 0 + (c * D + δ) := by
      have hmono : max (R t - u0) 0 ≤ max (Qs + c * D + δ - u0) 0 :=
        max_le_max (by linarith) le_rfl
      have hbig : max (Qs + c * D + δ - u0) 0 ≤ max (Qs - u0) 0 + |c * D + δ| := by
        have := abs_max_sub_max_le_abs (Qs + c * D + δ - u0) (Qs - u0) 0
        have e : (Qs + c * D + δ - u0) - (Qs - u0) = c * D + δ := by ring
        rw [e] at this
        linarith [le_abs_self (max (Qs + c * D + δ - u0) 0 - max (Qs - u0) 0)]
      have hDnn : 0 ≤ D := le_trans (abs_nonneg _) (hD.exists.choose_spec)
      have hcd : 0 ≤ c * D + δ := by positivity
      rw [abs_of_nonneg hcd] at hbig
      linarith
    have h4 := mul_le_mul_of_nonneg_left h3 hd.le
    rw [hNsQ]; nlinarith
  have hIlo : ∀ᶠ t in atTop, Ns - (c * d * D + η / 2) ≤ d * max (R t - u0) 0 := hRlo.mono fun t ht => by
    have hDnn : 0 ≤ D := le_trans (abs_nonneg _) (hD.exists.choose_spec)
    have hcd : 0 ≤ c * D + δ := by positivity
    have h3 : max (Qs - u0) 0 - (c * D + δ) ≤ max (R t - u0) 0 := by
      have hmono : max (Qs - c * D - δ - u0) 0 ≤ max (R t - u0) 0 :=
        max_le_max (by linarith) le_rfl
      have hbig : max (Qs - u0) 0 - |c * D + δ| ≤ max (Qs - c * D - δ - u0) 0 := by
        have := abs_max_sub_max_le_abs (Qs - u0) (Qs - c * D - δ - u0) 0
        have e : (Qs - u0) - (Qs - c * D - δ - u0) = c * D + δ := by ring
        rw [e] at this
        linarith [le_abs_self (max (Qs - u0) 0 - max (Qs - c * D - δ - u0) 0)]
      rw [abs_of_nonneg hcd] at hbig
      linarith
    have h4 := mul_le_mul_of_nonneg_left h3 hd.le
    rw [hNsQ]; nlinarith
  -- and so is the crowd, up to η / 2
  have hNup := lag_upper hb hN hIup (ε := η / 2) (by positivity)
  have hNlo := lag_lower hb hN hIlo (ε := η / 2) (by positivity)
  filter_upwards [hNup, hNlo] with t h1 h2
  rw [abs_le]; constructor <;> linarith

/-- **The gain rule, from the equations of motion.** If the gain `G = c d` is below one, the crowd converges to
the plateau, for every fading-memory average `R` of quality and from every start. -/
theorem gain_rule_dynamics (hb : 0 < b) (hc : 0 < c) (hd : 0 < d) (hq : u0 < q0) (hG : c * d < 1)
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (d * max (R t - u0) 0 - N t)) t)
    (hR : FadingMemory (fun t => q0 - c * N t) R) :
    Tendsto N atTop (𝓝 (d * (q0 - u0) / (1 + c * d))) := by
  set Ns : ℝ := d * (q0 - u0) / (1 + c * d) with hNs
  have hG0 : 0 < c * d := mul_pos hc hd
  have hq' : 0 < q0 - u0 := sub_pos.mpr hq
  have hNs0 : 0 ≤ Ns := by rw [hNs]; positivity
  -- the crowd is eventually bounded, below and above
  have hI0 : ∀ᶠ t in atTop, (0 : ℝ) ≤ d * max (R t - u0) 0 :=
    Filter.Eventually.of_forall fun t => mul_nonneg hd.le (le_max_right _ _)
  have hNlo := lag_lower hb hN hI0 one_pos
  have hQup : ∀ᶠ t in atTop, q0 - c * N t ≤ q0 + c := hNlo.mono fun t ht => by nlinarith
  have hRup := hR.upper (q0 + c) hQup 1 one_pos
  have hIup : ∀ᶠ t in atTop, d * max (R t - u0) 0 ≤ d * (q0 + c + 1 - u0) := hRup.mono fun t ht => by
    apply mul_le_mul_of_nonneg_left _ hd.le
    exact max_le (by linarith) (by linarith)
  have hNup := lag_upper hb hN hIup one_pos
  set B : ℝ := d * (q0 + c + 1 - u0) + 1 with hB
  have hB0 : 0 ≤ B := by
    have : 0 ≤ d * (q0 + c + 1 - u0) := mul_nonneg hd.le (by linarith)
    rw [hB]; linarith
  have hbound : ∀ᶠ t in atTop, |N t - Ns| ≤ B + Ns + 1 := by
    filter_upwards [hNup, hNlo] with t h1 h2
    rw [abs_le]; constructor <;> linarith
  -- the set of radii that eventually hold
  set S : Set ℝ := {D | ∀ᶠ t in atTop, |N t - Ns| ≤ D} with hS
  have hSne : S.Nonempty := ⟨B + Ns + 1, hbound⟩
  have hSnn : ∀ D ∈ S, 0 ≤ D := fun D hD => le_trans (abs_nonneg _) (hD.exists.choose_spec)
  have hSbdd : BddBelow S := ⟨0, fun D hD => hSnn D hD⟩
  have hinf0 : 0 ≤ sInf S := le_csInf hSne hSnn
  have hstep : ∀ D ∈ S, ∀ η > 0, c * d * D + η ∈ S := fun D hD η hη =>
    loop_contracts hb hc hd hq hN hR hD hη
  -- the infimum of the radii is zero
  have hinf : sInf S = 0 := by
    by_contra hne
    have hpos : 0 < sInf S := lt_of_le_of_ne hinf0 (Ne.symm hne)
    set e : ℝ := sInf S * (1 - c * d) / 4 with he
    have he0 : 0 < e := by
      have : 0 < 1 - c * d := by linarith
      positivity
    obtain ⟨D, hDS, hDlt⟩ := exists_lt_of_csInf_lt hSne (show sInf S < sInf S + e by linarith)
    have hmem := hstep D hDS e he0
    have hle : sInf S ≤ c * d * D + e := csInf_le hSbdd hmem
    have h1 : c * d * D ≤ c * d * (sInf S + e) := mul_le_mul_of_nonneg_left hDlt.le hG0.le
    have h2 : c * d * e ≤ e := by nlinarith
    have h3 : 4 * e = sInf S * (1 - c * d) := by rw [he]; ring
    nlinarith
  -- hence convergence
  rw [Metric.tendsto_atTop]
  intro ε hε
  obtain ⟨D, hDS, hDlt⟩ := exists_lt_of_csInf_lt hSne (show sInf S < ε by rw [hinf]; exact hε)
  obtain ⟨T, hT⟩ := eventually_atTop.mp hDS
  exact ⟨T, fun t ht => by rw [Real.dist_eq]; exact lt_of_le_of_lt (hT t ht) hDlt⟩

end GainRule

/-! ## The cases named in the paper -/

/-- Reputation equal to quality (no lag at all). -/
theorem gain_rule_direct {b c d q0 u0 T0 : ℝ} {N : ℝ → ℝ} (hb : 0 < b) (hc : 0 < c) (hd : 0 < d)
    (hq : u0 < q0) (hG : c * d < 1)
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (d * max ((q0 - c * N t) - u0) 0 - N t)) t) :
    Tendsto N atTop (𝓝 (d * (q0 - u0) / (1 + c * d))) :=
  gain_rule_dynamics (R := fun t => q0 - c * N t) hb hc hd hq hG hN (FadingMemory.refl _)

/-- News that arrives late, by a fixed delay `τ ≥ 0` of any length (the equation of Proposition 5). -/
theorem gain_rule_delay {b c d q0 u0 τ T0 : ℝ} {N : ℝ → ℝ} (hb : 0 < b) (hc : 0 < c) (hd : 0 < d)
    (hq : u0 < q0) (hG : c * d < 1)
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (d * max ((q0 - c * N (t - τ)) - u0) 0 - N t)) t) :
    Tendsto N atTop (𝓝 (d * (q0 - u0) / (1 + c * d))) :=
  gain_rule_dynamics (R := fun t => q0 - c * N (t - τ)) hb hc hd hq hG hN
    (FadingMemory.delay (fun t => q0 - c * N t) (fun _ => τ) τ (fun _ => le_rfl))

/-- Smooth reputation, `R' = a (Q - R)` (the model of Section 4.1). -/
theorem gain_rule_smooth {a b c d q0 u0 T0 : ℝ} {N R : ℝ → ℝ} (ha : 0 < a) (hb : 0 < b) (hc : 0 < c)
    (hd : 0 < d) (hq : u0 < q0) (hG : c * d < 1)
    (hR : ∀ t, T0 < t → HasDerivAt R (a * ((q0 - c * N t) - R t)) t)
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (d * max (R t - u0) 0 - N t)) t) :
    Tendsto N atTop (𝓝 (d * (q0 - u0) / (1 + c * d))) :=
  gain_rule_dynamics hb hc hd hq hG hN (FadingMemory.stage ha hR)

/-- News passed through two smoothing stages at any two speeds. -/
theorem gain_rule_two_stages {a1 a2 b c d q0 u0 T0 : ℝ} {N R1 R2 : ℝ → ℝ} (ha1 : 0 < a1) (ha2 : 0 < a2)
    (hb : 0 < b) (hc : 0 < c) (hd : 0 < d) (hq : u0 < q0) (hG : c * d < 1)
    (hR1 : ∀ t, T0 < t → HasDerivAt R1 (a1 * ((q0 - c * N t) - R1 t)) t)
    (hR2 : ∀ t, T0 < t → HasDerivAt R2 (a2 * (R1 t - R2 t)) t)
    (hN : ∀ t, T0 < t → HasDerivAt N (b * (d * max (R2 t - u0) 0 - N t)) t) :
    Tendsto N atTop (𝓝 (d * (q0 - u0) / (1 + c * d))) :=
  gain_rule_dynamics hb hc hd hq hG hN ((FadingMemory.stage ha1 hR1).trans (FadingMemory.stage ha2 hR2))

end Crowding
