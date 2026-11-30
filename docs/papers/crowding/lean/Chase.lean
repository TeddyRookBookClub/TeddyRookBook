/-
Crowding Out the Good: on a chase, both groups keep changing venue (Theorem 14 (iii)), proved from the
equations of motion.

The chase model is
    x' = bI (S (β (κ x - γ y)) - x),     z' = a (x - z),     y' = bF (T z - y),
where the paper takes S = tanh and T = tanh(βF ·). Everything here is proved for any strictly increasing S and
T with S 0 = T 0 = 0 that grow at most linearly, and then for the paper's choice.

Main result (`chase_both_change_venue`): take any solution that repeats itself after some time P > 0 and is not
the resting point. If no settled state exists, then x, z and y each take both signs.

Also the time in a venue for sharp switching (Proposition 16): the general equation from the equations of a
half-period (`sharp_half_period`, `sharp_venue_equation`), that insiders stay until its end
(`sharp_insiders_stay`), and the closed form for equal speeds.

Checked with Lean 4.36.0 and Mathlib v4.36.0:   lake env lean Chase.lean
-/
import Mathlib.Analysis.Calculus.Deriv.MeanValue
import Mathlib.Analysis.Calculus.Deriv.Slope
import Mathlib.Analysis.Calculus.LocalExtr.Basic
import Mathlib.Analysis.SpecialFunctions.ExpDeriv
import Mathlib.Analysis.SpecialFunctions.Artanh
import Mathlib.Analysis.SpecialFunctions.Trigonometric.DerivHyp
import Mathlib.Analysis.SpecialFunctions.Pow.Real
import Mathlib.Analysis.SpecialFunctions.Log.Deriv
import Mathlib.Topology.Order.Compact
import Mathlib.Algebra.Field.Periodic
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Ring

open Filter Topology Set

namespace Crowding

/-! ## Tools for periodic functions -/

/-- A continuous periodic function attains a least value. -/
theorem periodic_exists_min {f : ℝ → ℝ} {P : ℝ} (hP : 0 < P) (hper : Function.Periodic f P)
    (hc : Continuous f) : ∃ t0, ∀ t, f t0 ≤ f t := by
  obtain ⟨t0, _, hmin⟩ := (isCompact_Icc (a := (0 : ℝ)) (b := P)).exists_isMinOn
    ⟨0, left_mem_Icc.mpr hP.le⟩ hc.continuousOn
  refine ⟨t0, fun t => ?_⟩
  obtain ⟨s, hs, hfs⟩ := hper.exists_mem_Ico₀ hP t
  rw [hfs]
  exact hmin ⟨hs.1, hs.2.le⟩

/-- At a least value the derivative is zero. -/
theorem deriv_zero_of_min {f : ℝ → ℝ} {f' t0 : ℝ} (hmin : ∀ t, f t0 ≤ f t) (hd : HasDerivAt f f' t0) :
    f' = 0 :=
  IsLocalMin.hasDerivAt_eq_zero (Filter.Eventually.of_forall hmin) hd

/-- A periodic lagged copy `w' = a (u - w)` stays above any floor of its input. -/
theorem periodic_lag_ge {a m P : ℝ} (ha : 0 < a) (hP : 0 < P) {u w : ℝ → ℝ}
    (hper : Function.Periodic w P) (hw : ∀ t, HasDerivAt w (a * (u t - w t)) t) (hu : ∀ t, m ≤ u t) :
    ∀ t, m ≤ w t := by
  have hc : Continuous w := continuous_iff_continuousAt.mpr fun t => (hw t).continuousAt
  obtain ⟨t0, hmin⟩ := periodic_exists_min hP hper hc
  have h0 : a * (u t0 - w t0) = 0 := deriv_zero_of_min hmin (hw t0)
  have h1 : u t0 - w t0 = 0 := by
    rcases mul_eq_zero.mp h0 with h | h
    · exact absurd h ha.ne'
    · exact h
  intro t
  linarith [hmin t, hu t0]

/-- A differentiable function that goes from a negative value to a positive one crosses zero at a moment when
its derivative is not negative. -/
theorem upcrossing {f f' : ℝ → ℝ} (hf : ∀ t, HasDerivAt f (f' t) t) {t1 t2 : ℝ} (h12 : t1 < t2)
    (h1 : f t1 < 0) (h2 : 0 < f t2) : ∃ t, f t = 0 ∧ 0 ≤ f' t := by
  have hc : Continuous f := continuous_iff_continuousAt.mpr fun t => (hf t).continuousAt
  set A : Set ℝ := Icc t1 t2 ∩ f ⁻¹' Iic 0 with hA
  have hAc : IsCompact A := (isCompact_Icc).inter_right (isClosed_Iic.preimage hc)
  have hAne : A.Nonempty := ⟨t1, ⟨le_rfl, h12.le⟩, h1.le⟩
  set ts := sSup A with hts
  have htsA : ts ∈ A := hAc.sSup_mem hAne
  have hbdd : BddAbove A := hAc.bddAbove
  have hts_le : f ts ≤ 0 := htsA.2
  have hts2 : ts < t2 := by
    rcases lt_or_eq_of_le htsA.1.2 with h | h
    · exact h
    · rw [h] at hts_le; linarith
  -- to the right of ts, up to t2, the function is positive
  have hpos : ∀ t, ts < t → t ≤ t2 → 0 < f t := by
    intro t ht ht2
    by_contra hneg
    have hmem : t ∈ A := ⟨⟨le_trans htsA.1.1 ht.le, ht2⟩, not_lt.mp hneg⟩
    have := le_csSup hbdd hmem
    linarith
  -- so f ts = 0
  have hright : Tendsto f (𝓝[>] ts) (𝓝 (f ts)) := (hc.tendsto ts).mono_left nhdsWithin_le_nhds
  have hev : ∀ᶠ t in 𝓝[>] ts, t ∈ Ioo ts t2 := Ioo_mem_nhdsGT hts2
  have hge : 0 ≤ f ts := ge_of_tendsto hright (hev.mono fun t ht => (hpos t ht.1 ht.2.le).le)
  have hzero : f ts = 0 := le_antisymm hts_le hge
  refine ⟨ts, hzero, ?_⟩
  -- and the slopes to the right are positive, so the derivative is not negative
  have hslope : Tendsto (slope f ts) (𝓝[>] ts) (𝓝 (f' ts)) :=
    (hasDerivAt_iff_tendsto_slope.mp (hf ts)).mono_left
      (nhdsWithin_mono _ fun t (ht : ts < t) => ne_of_gt ht)
  refine ge_of_tendsto hslope (hev.mono fun t ht => ?_)
  rw [slope_def_field, hzero, sub_zero]
  exact div_nonneg (hpos t ht.1 ht.2.le).le (by linarith [ht.1])

/-! ## A solution that touches the resting point stays there -/

/-- If `E' ≤ C E`, `E ≥ 0` and `E` vanishes at one moment, it vanishes ever after. -/
theorem zero_after_zero {E E' : ℝ → ℝ} {C t0 : ℝ} (hE : ∀ t, HasDerivAt E (E' t) t)
    (hle : ∀ t, E' t ≤ C * E t) (hnn : ∀ t, 0 ≤ E t) (h0 : E t0 = 0) : ∀ t, t0 ≤ t → E t = 0 := by
  have hg : ∀ t, HasDerivAt (fun s => E s * Real.exp (-C * s))
      (Real.exp (-C * t) * (E' t - C * E t)) t := by
    intro t
    have h2 : HasDerivAt (fun s => Real.exp (-C * s)) (Real.exp (-C * t) * (-C)) t :=
      (hasDerivAt_const_mul (-C)).exp
    exact ((hE t).mul h2).congr_deriv (by ring)
  have hmono : AntitoneOn (fun s => E s * Real.exp (-C * s)) (Ici t0) := by
    apply antitoneOn_of_deriv_nonpos (convex_Ici t0)
    · exact fun t _ => (hg t).continuousAt.continuousWithinAt
    · exact fun t _ => (hg t).differentiableAt.differentiableWithinAt
    · intro t _
      rw [(hg t).deriv]
      exact mul_nonpos_of_nonneg_of_nonpos (Real.exp_pos _).le (by linarith [hle t])
  intro t ht
  have h := hmono (mem_Ici.mpr le_rfl) (mem_Ici.mpr ht) ht
  simp only [h0, zero_mul] at h
  have hpos : 0 < Real.exp (-C * t) := Real.exp_pos _
  have : E t ≤ 0 := by
    by_contra hc
    have := mul_pos (not_le.mp hc) hpos
    linarith
  linarith [hnn t]

section Chase

variable {a bI bF β κ γ P LS LT : ℝ} {S T x z y : ℝ → ℝ}

set_option maxHeartbeats 1000000 in
/-- A periodic solution that touches the resting point is the resting point at all times. -/
theorem rest_forever (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β) (hκ : 0 < κ) (hγ : 0 < γ)
    (hP : 0 < P) (hLS : 0 ≤ LS) (hLT : 0 ≤ LT)
    (hS : ∀ u, |S u| ≤ LS * |u|) (hT : ∀ u, |T u| ≤ LT * |u|)
    (hx : ∀ t, HasDerivAt x (bI * (S (β * (κ * x t - γ * y t)) - x t)) t)
    (hz : ∀ t, HasDerivAt z (a * (x t - z t)) t)
    (hy : ∀ t, HasDerivAt y (bF * (T (z t) - y t)) t)
    (px : Function.Periodic x P) (pz : Function.Periodic z P) (py : Function.Periodic y P)
    {t0 : ℝ} (h0 : x t0 = 0 ∧ z t0 = 0 ∧ y t0 = 0) : ∀ t, x t = 0 ∧ z t = 0 ∧ y t = 0 := by
  set E : ℝ → ℝ := fun t => x t * x t + z t * z t + y t * y t with hE
  set C : ℝ := bI * LS * β * (2 * κ + γ) + a + bF * LT with hC
  have hEd : ∀ t, HasDerivAt E
      (2 * x t * (bI * (S (β * (κ * x t - γ * y t)) - x t)) + 2 * z t * (a * (x t - z t))
        + 2 * y t * (bF * (T (z t) - y t))) t := by
    intro t
    exact ((((hx t).mul (hx t)).add ((hz t).mul (hz t))).add ((hy t).mul (hy t))).congr_deriv (by ring)
  have hEnn : ∀ t, 0 ≤ E t := fun t => by
    show 0 ≤ x t * x t + z t * z t + y t * y t
    linarith [mul_self_nonneg (x t), mul_self_nonneg (z t), mul_self_nonneg (y t)]
  have hbound : ∀ t, 2 * x t * (bI * (S (β * (κ * x t - γ * y t)) - x t)) + 2 * z t * (a * (x t - z t))
        + 2 * y t * (bF * (T (z t) - y t)) ≤ C * E t := by
    intro t
    set X := x t
    set Z := z t
    set Y := y t
    set s := S (β * (κ * X - γ * Y))
    set τ := T Z
    -- |S| ≤ LS β (κ |X| + γ |Y|),  |T| ≤ LT |Z|
    have hs : |s| ≤ LS * (β * (κ * |X| + γ * |Y|)) := by
      have h1 := hS (β * (κ * X - γ * Y))
      have h2 : |β * (κ * X - γ * Y)| ≤ β * (κ * |X| + γ * |Y|) := by
        rw [abs_mul, abs_of_pos hβ]
        apply mul_le_mul_of_nonneg_left _ hβ.le
        calc |κ * X - γ * Y| ≤ |κ * X| + |γ * Y| := abs_sub _ _
          _ = κ * |X| + γ * |Y| := by rw [abs_mul, abs_mul, abs_of_pos hκ, abs_of_pos hγ]
      exact le_trans h1 (mul_le_mul_of_nonneg_left h2 hLS)
    have hτ : |τ| ≤ LT * |Z| := hT Z
    -- products
    have p1 : X * s ≤ |X| * (LS * (β * (κ * |X| + γ * |Y|))) := by
      calc X * s ≤ |X * s| := le_abs_self _
        _ = |X| * |s| := abs_mul _ _
        _ ≤ |X| * (LS * (β * (κ * |X| + γ * |Y|))) := mul_le_mul_of_nonneg_left hs (abs_nonneg _)
    have p2 : Y * τ ≤ |Y| * (LT * |Z|) := by
      calc Y * τ ≤ |Y * τ| := le_abs_self _
        _ = |Y| * |τ| := abs_mul _ _
        _ ≤ |Y| * (LT * |Z|) := mul_le_mul_of_nonneg_left hτ (abs_nonneg _)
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
    have k1 : 0 ≤ bI * LS * β * κ := by positivity
    have k2 : 0 ≤ bI * LS * β * γ := by positivity
    have k3 : 0 ≤ bF * LT := by positivity
    -- assemble
    have r1 : 2 * X * (bI * (s - X)) ≤ 2 * (bI * LS * β * κ) * (X * X)
        + (bI * LS * β * γ) * (X * X + Y * Y) := by
      have e : 2 * X * (bI * (s - X)) = 2 * bI * (X * s) - 2 * bI * (X * X) := by ring
      have e2 : |X| * (LS * (β * (κ * |X| + γ * |Y|)))
          = LS * β * κ * (|X| * |X|) + LS * β * γ * (|X| * |Y|) := by ring
      rw [e2, sx] at p1
      have h3 : 2 * bI * (X * s) ≤ 2 * bI * (LS * β * κ * (X * X) + LS * β * γ * (|X| * |Y|)) :=
        mul_le_mul_of_nonneg_left p1 (by positivity)
      have h4 : (bI * LS * β * γ) * (2 * (|X| * |Y|)) ≤ (bI * LS * β * γ) * (X * X + Y * Y) :=
        mul_le_mul_of_nonneg_left q1 k2
      have h5 : 0 ≤ bI * (X * X) := mul_nonneg hbI.le (mul_self_nonneg X)
      have e3 : (bI * LS * β * γ) * (2 * (|X| * |Y|)) = 2 * bI * (LS * β * γ * (|X| * |Y|)) := by ring
      have e4 : 2 * bI * (LS * β * κ * (X * X) + LS * β * γ * (|X| * |Y|))
          = 2 * (bI * LS * β * κ) * (X * X) + 2 * bI * (LS * β * γ * (|X| * |Y|)) := by ring
      linarith
    have r2 : 2 * Z * (a * (X - Z)) ≤ a * (Z * Z + X * X) := by
      have h := mul_le_mul_of_nonneg_left q3 ha.le
      have h5 : 0 ≤ a * (Z * Z) := mul_nonneg ha.le (mul_self_nonneg Z)
      have e : 2 * Z * (a * (X - Z)) = a * (2 * (Z * X)) - 2 * (a * (Z * Z)) := by ring
      linarith
    have r3 : 2 * Y * (bF * (τ - Y)) ≤ (bF * LT) * (Y * Y + Z * Z) := by
      have e : 2 * Y * (bF * (τ - Y)) = 2 * bF * (Y * τ) - 2 * bF * (Y * Y) := by ring
      have h3 : 2 * bF * (Y * τ) ≤ 2 * bF * (|Y| * (LT * |Z|)) :=
        mul_le_mul_of_nonneg_left p2 (by positivity)
      have h4 : (bF * LT) * (2 * (|Y| * |Z|)) ≤ (bF * LT) * (Y * Y + Z * Z) :=
        mul_le_mul_of_nonneg_left q2 k3
      have h5 : 0 ≤ bF * (Y * Y) := mul_nonneg hbF.le (mul_self_nonneg Y)
      have e3 : (bF * LT) * (2 * (|Y| * |Z|)) = 2 * bF * (|Y| * (LT * |Z|)) := by ring
      linarith
    have hXX := mul_self_nonneg X
    have hYY := mul_self_nonneg Y
    have hZZ := mul_self_nonneg Z
    have total : 2 * (bI * LS * β * κ) * (X * X) + (bI * LS * β * γ) * (X * X + Y * Y)
        + a * (Z * Z + X * X) + (bF * LT) * (Y * Y + Z * Z) ≤ C * (X * X + Z * Z + Y * Y) := by
      have e : C * (X * X + Z * Z + Y * Y)
          = 2 * (bI * LS * β * κ) * (X * X) + (bI * LS * β * γ) * (X * X + Y * Y)
            + a * (Z * Z + X * X) + (bF * LT) * (Y * Y + Z * Z)
            + (2 * (bI * LS * β * κ) * (Z * Z + Y * Y) + (bI * LS * β * γ) * (Z * Z)
              + a * (Y * Y) + (bF * LT) * (X * X)) := by rw [hC]; ring
      have hrest : 0 ≤ 2 * (bI * LS * β * κ) * (Z * Z + Y * Y) + (bI * LS * β * γ) * (Z * Z)
              + a * (Y * Y) + (bF * LT) * (X * X) := by positivity
      linarith
    show _ ≤ C * (X * X + Z * Z + Y * Y)
    linarith
  have h00 : E t0 = 0 := by
    show x t0 * x t0 + z t0 * z t0 + y t0 * y t0 = 0
    rw [h0.1, h0.2.1, h0.2.2]; ring
  have hfwd := zero_after_zero hEd hbound hEnn h00
  -- every time is, up to whole periods, later than t0
  have hEper : Function.Periodic E P := fun t => by
    show x (t + P) * x (t + P) + z (t + P) * z (t + P) + y (t + P) * y (t + P)
      = x t * x t + z t * z t + y t * y t
    rw [px t, pz t, py t]
  intro t
  obtain ⟨n, hn⟩ := exists_nat_gt ((t0 - t) / P)
  have hlater : t0 ≤ t + n * P := by
    have := (div_lt_iff₀ hP).mp hn
    linarith
  have hEn : E (t + n * P) = E t := by
    have := (hEper.nat_mul n) t
    simpa using this
  have hEt' : E t = 0 := by rw [← hEn]; exact hfwd _ hlater
  have hEt : x t * x t + z t * z t + y t * y t = 0 := hEt'
  have hxx := mul_self_nonneg (x t)
  have hzz := mul_self_nonneg (z t)
  have hyy := mul_self_nonneg (y t)
  refine ⟨mul_self_eq_zero.mp (by linarith), mul_self_eq_zero.mp (by linarith), mul_self_eq_zero.mp (by linarith)⟩

/-- **Insiders cannot stay on one side.** On a periodic solution, if insiders never favor venue B
(`x ≥ 0` throughout) and no settled state exists on that side, the solution passes through the resting point. -/
theorem insiders_cross (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β) (hγ : 0 < γ) (hP : 0 < P)
    (hSm : StrictMono S) (hTm : StrictMono T) (hS0 : S 0 = 0) (hT0 : T 0 = 0)
    (hx : ∀ t, HasDerivAt x (bI * (S (β * (κ * x t - γ * y t)) - x t)) t)
    (hz : ∀ t, HasDerivAt z (a * (x t - z t)) t)
    (hy : ∀ t, HasDerivAt y (bF * (T (z t) - y t)) t)
    (px : Function.Periodic x P) (pz : Function.Periodic z P) (py : Function.Periodic y P)
    (hno : ∀ m, 0 < m → ∀ w, S (β * (κ * m - γ * w)) = m → w < T m)
    (hpos : ∀ t, 0 ≤ x t) : ∃ t, x t = 0 ∧ z t = 0 ∧ y t = 0 := by
  have hcx : Continuous x := continuous_iff_continuousAt.mpr fun t => (hx t).continuousAt
  obtain ⟨t2, hmin⟩ := periodic_exists_min hP px hcx
  set m := x t2 with hm
  -- followers' belief and followers themselves stay above the floor
  have hzge : ∀ t, m ≤ z t := periodic_lag_ge ha hP pz hz hmin
  have hyge : ∀ t, T m ≤ y t :=
    periodic_lag_ge hbF hP py hy fun t => hTm.monotone (hzge t)
  -- at the minimum of x
  have hd : bI * (S (β * (κ * x t2 - γ * y t2)) - x t2) = 0 := deriv_zero_of_min hmin (hx t2)
  have hSeq : S (β * (κ * m - γ * y t2)) = m := by
    rcases mul_eq_zero.mp hd with h | h
    · exact absurd h hbI.ne'
    · linarith
  rcases (hpos t2).lt_or_eq with hmpos | hmzero
  · -- a positive minimum would be a settled state
    have := hno m hmpos (y t2) hSeq
    linarith [hyge t2]
  · -- the minimum is zero
    have hm0 : m = 0 := hmzero.symm
    rw [hm0] at hSeq
    have h1 : β * (κ * 0 - γ * y t2) = 0 := hSm.injective (by rw [hSeq, hS0])
    have hy0 : y t2 = 0 := by
      have h2 : β * γ * y t2 = 0 := by linarith
      rcases mul_eq_zero.mp h2 with h | h
      · exact absurd h (mul_pos hβ hγ).ne'
      · exact h
    -- so y is at its least value, and z is zero too
    have hymin : ∀ t, y t2 ≤ y t := fun t => by
      have := hyge t; rw [hm0, hT0] at this; linarith
    have hdy : bF * (T (z t2) - y t2) = 0 := deriv_zero_of_min hymin (hy t2)
    have hTz : T (z t2) = 0 := by
      rcases mul_eq_zero.mp hdy with h | h
      · exact absurd h hbF.ne'
      · linarith
    have hz0 : z t2 = 0 := hTm.injective (by rw [hTz, hT0])
    exact ⟨t2, hm0, hz0, hy0⟩

/-- **Followers cannot stay on one side either.** If insiders take both signs but followers never favor
venue B (`y ≥ 0` throughout), the solution passes through the resting point. -/
theorem followers_cross (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β) (hγ : 0 < γ) (hP : 0 < P)
    (hSm : StrictMono S) (hTm : StrictMono T) (hS0 : S 0 = 0) (hT0 : T 0 = 0)
    (hx : ∀ t, HasDerivAt x (bI * (S (β * (κ * x t - γ * y t)) - x t)) t)
    (hy : ∀ t, HasDerivAt y (bF * (T (z t) - y t)) t)
    (px : Function.Periodic x P)
    (hneg : ∃ t, x t < 0) (hposx : ∃ t, 0 < x t)
    (hpos : ∀ t, 0 ≤ y t) : ∃ t, x t = 0 ∧ z t = 0 ∧ y t = 0 := by
  obtain ⟨t1, h1⟩ := hneg
  obtain ⟨t2, h2⟩ := hposx
  -- move t2 to the right of t1 by whole periods
  obtain ⟨n, hn⟩ := exists_nat_gt ((t1 - t2) / P)
  have hlater : t1 < t2 + n * P := by
    have := (div_lt_iff₀ hP).mp hn
    linarith
  have h2' : 0 < x (t2 + n * P) := by
    have := (px.nat_mul n) t2
    rw [this]; exact h2
  obtain ⟨t, hxt, hdx⟩ := upcrossing hx hlater h1 h2'
  -- at the crossing S(-βγ y) ≥ 0, so y ≤ 0
  rw [hxt] at hdx
  have hS : 0 ≤ S (β * (κ * 0 - γ * y t)) := by
    have : 0 ≤ S (β * (κ * 0 - γ * y t)) - 0 := nonneg_of_mul_nonneg_right hdx hbI
    linarith
  have harg : 0 ≤ β * (κ * 0 - γ * y t) := by
    have hS' : S 0 ≤ S (β * (κ * 0 - γ * y t)) := by rw [hS0]; exact hS
    exact hSm.le_iff_le.mp hS'
  have hy0 : y t = 0 := by
    have h3 : β * γ * y t ≤ 0 := by linarith
    have h4 : y t ≤ 0 := by
      by_contra hc
      have := mul_pos (mul_pos hβ hγ) (not_le.mp hc)
      linarith
    linarith [hpos t]
  have hymin : ∀ s, y t ≤ y s := fun s => by rw [hy0]; exact hpos s
  have hdy : bF * (T (z t) - y t) = 0 := deriv_zero_of_min hymin (hy t)
  have hTz : T (z t) = 0 := by
    rcases mul_eq_zero.mp hdy with h | h
    · exact absurd h hbF.ne'
    · linarith
  exact ⟨t, hxt, hTm.injective (by rw [hTz, hT0]), hy0⟩

/-- Where followers are at their most negative, their belief is negative too. -/
theorem belief_negative (hbF : 0 < bF) (hP : 0 < P) (hTm : StrictMono T) (hT0 : T 0 = 0)
    (hy : ∀ t, HasDerivAt y (bF * (T (z t) - y t)) t) (py : Function.Periodic y P)
    (hneg : ∃ t, y t < 0) : ∃ t, z t < 0 := by
  have hcy : Continuous y := continuous_iff_continuousAt.mpr fun t => (hy t).continuousAt
  obtain ⟨t3, hmin⟩ := periodic_exists_min hP py hcy
  obtain ⟨t, ht⟩ := hneg
  have hdy : bF * (T (z t3) - y t3) = 0 := deriv_zero_of_min hmin (hy t3)
  have hTz : T (z t3) = y t3 := by
    rcases mul_eq_zero.mp hdy with h | h
    · exact absurd h hbF.ne'
    · linarith
  refine ⟨t3, ?_⟩
  have : T (z t3) < T 0 := by rw [hTz, hT0]; linarith [hmin t]
  exact hTm.lt_iff_lt.mp this

end Chase

/-! ## The mirror image, and the full statement -/

section Mirror

variable {a bI bF β κ γ P LS LT : ℝ} {S T x z y : ℝ → ℝ}

/-- The mirrored response `u ↦ -S(-u)`. -/
def mirror (S : ℝ → ℝ) : ℝ → ℝ := fun u => -S (-u)

theorem mirror_strictMono (hS : StrictMono S) : StrictMono (mirror S) := fun u v huv => by
  unfold mirror
  have : S (-v) < S (-u) := hS (by linarith)
  linarith

theorem mirror_zero (hS0 : S 0 = 0) : mirror S 0 = 0 := by simp [mirror, hS0]

/-- **Theorem 14 (iii).** Take a periodic solution of the chase equations that is not the resting point, and
suppose no settled state exists on either side. Then insiders (`x`), the followers' belief (`z`) and the
followers (`y`) each take both signs: both groups change venue again and again, for ever. -/
theorem chase_both_change_venue (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β) (hκ : 0 < κ)
    (hγ : 0 < γ) (hP : 0 < P) (hLS : 0 ≤ LS) (hLT : 0 ≤ LT)
    (hSm : StrictMono S) (hTm : StrictMono T) (hS0 : S 0 = 0) (hT0 : T 0 = 0)
    (hSl : ∀ u, |S u| ≤ LS * |u|) (hTl : ∀ u, |T u| ≤ LT * |u|)
    (hx : ∀ t, HasDerivAt x (bI * (S (β * (κ * x t - γ * y t)) - x t)) t)
    (hz : ∀ t, HasDerivAt z (a * (x t - z t)) t)
    (hy : ∀ t, HasDerivAt y (bF * (T (z t) - y t)) t)
    (px : Function.Periodic x P) (pz : Function.Periodic z P) (py : Function.Periodic y P)
    (hno : ∀ m, 0 < m → ∀ w, S (β * (κ * m - γ * w)) = m → w < T m)
    (hno' : ∀ m, m < 0 → ∀ w, S (β * (κ * m - γ * w)) = m → T m < w)
    {t0 : ℝ} (hnot : ¬(x t0 = 0 ∧ z t0 = 0 ∧ y t0 = 0)) :
    ((∃ t, x t < 0) ∧ ∃ t, 0 < x t) ∧ ((∃ t, z t < 0) ∧ ∃ t, 0 < z t) ∧ ((∃ t, y t < 0) ∧ ∃ t, 0 < y t) := by
  -- the solution never touches the resting point
  have hnever : ¬∃ t, x t = 0 ∧ z t = 0 ∧ y t = 0 := by
    rintro ⟨t, ht⟩
    exact hnot (rest_forever ha hbI hbF hβ hκ hγ hP hLS hLT hSl hTl hx hz hy px pz py ht t0)
  -- the mirrored solution
  have hx' : ∀ t, HasDerivAt (fun s => -x s)
      (bI * (mirror S (β * (κ * (fun s => -x s) t - γ * (fun s => -y s) t)) - (fun s => -x s) t)) t := by
    intro t
    refine (hx t).neg.congr_deriv ?_
    have e : -(β * (κ * -x t - γ * -y t)) = β * (κ * x t - γ * y t) := by ring
    show -(bI * (S (β * (κ * x t - γ * y t)) - x t)) = bI * (-S (-(β * (κ * -x t - γ * -y t))) - -x t)
    rw [e]; ring
  have hz' : ∀ t, HasDerivAt (fun s => -z s) (a * ((fun s => -x s) t - (fun s => -z s) t)) t :=
    fun t => (hz t).neg.congr_deriv (by ring)
  have hy' : ∀ t, HasDerivAt (fun s => -y s) (bF * (mirror T ((fun s => -z s) t) - (fun s => -y s) t)) t := by
    intro t
    refine (hy t).neg.congr_deriv ?_
    show -(bF * (T (z t) - y t)) = bF * (-T (- -z t) - -y t)
    rw [neg_neg]; ring
  have px' : Function.Periodic (fun s => -x s) P := fun t => by show -x (t + P) = -x t; rw [px t]
  have pz' : Function.Periodic (fun s => -z s) P := fun t => by show -z (t + P) = -z t; rw [pz t]
  have py' : Function.Periodic (fun s => -y s) P := fun t => by show -y (t + P) = -y t; rw [py t]
  have hnoM : ∀ m, 0 < m → ∀ w, mirror S (β * (κ * m - γ * w)) = m → w < mirror T m := by
    intro m hm w hw
    have e : -(β * (κ * m - γ * w)) = β * (κ * (-m) - γ * (-w)) := by ring
    have hw' : -S (-(β * (κ * m - γ * w))) = m := hw
    rw [e] at hw'
    have := hno' (-m) (by linarith) (-w) (by linarith)
    show w < -T (-m)
    linarith
  have hSm' := mirror_strictMono hSm
  have hTm' := mirror_strictMono hTm
  have hS0' := mirror_zero hS0
  have hT0' := mirror_zero hT0
  -- insiders
  have hxneg : ∃ t, x t < 0 := by
    by_contra hc
    exact hnever (insiders_cross ha hbI hbF hβ hγ hP hSm hTm hS0 hT0 hx hz hy px pz py hno
      fun t => not_lt.mp fun h => hc ⟨t, h⟩)
  have hxpos : ∃ t, 0 < x t := by
    by_contra hc
    obtain ⟨t, h1, h2, h3⟩ := insiders_cross ha hbI hbF hβ hγ hP hSm' hTm' hS0' hT0' hx' hz' hy' px' pz' py'
      hnoM fun t => by
        have : x t ≤ 0 := not_lt.mp fun h => hc ⟨t, h⟩
        show 0 ≤ -x t; linarith
    exact hnever ⟨t, by simpa using h1, by simpa using h2, by simpa using h3⟩
  -- followers
  have hyneg : ∃ t, y t < 0 := by
    by_contra hc
    exact hnever (followers_cross hbI hbF hβ hγ hP hSm hTm hS0 hT0 hx hy px hxneg hxpos
      fun t => not_lt.mp fun h => hc ⟨t, h⟩)
  have hypos : ∃ t, 0 < y t := by
    by_contra hc
    obtain ⟨t, h1, h2, h3⟩ := followers_cross (z := fun s => -z s) hbI hbF hβ hγ hP hSm' hTm' hS0' hT0'
      hx' hy' px'
      (by obtain ⟨t, ht⟩ := hxpos; exact ⟨t, by show -x t < 0; linarith⟩)
      (by obtain ⟨t, ht⟩ := hxneg; exact ⟨t, by show 0 < -x t; linarith⟩)
      fun t => by
        have : y t ≤ 0 := not_lt.mp fun h => hc ⟨t, h⟩
        show 0 ≤ -y t; linarith
    exact hnever ⟨t, by simpa using h1, by simpa using h2, by simpa using h3⟩
  -- the followers' belief
  have hzneg : ∃ t, z t < 0 := belief_negative hbF hP hTm hT0 hy py hyneg
  have hzpos : ∃ t, 0 < z t := by
    obtain ⟨t, ht⟩ := belief_negative (z := fun s => -z s) hbF hP hTm' hT0' hy' py'
      (by obtain ⟨t, ht⟩ := hypos; exact ⟨t, by show -y t < 0; linarith⟩)
    exact ⟨t, by have ht' : -z t < 0 := ht; linarith⟩
  exact ⟨⟨hxneg, hxpos⟩, ⟨hzneg, hzpos⟩, ⟨hyneg, hypos⟩⟩

end Mirror

/-! ## The paper's choice: S = tanh, T = tanh(βF ·) -/

section Tanh

/-- `tanh` is strictly increasing. -/
theorem tanh_strictMono : StrictMono Real.tanh := by
  intro u v huv
  by_contra h
  have h' : Real.tanh v ≤ Real.tanh u := not_lt.mp h
  have := Real.artanh_le_artanh (Real.neg_one_lt_tanh v) (Real.tanh_lt_one u) h'
  rw [Real.artanh_tanh, Real.artanh_tanh] at this
  linarith

/-- For `u ≥ 0`, `tanh u ≤ 2u` (a crude bound; all that is needed is some linear bound). -/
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

variable {a bI bF β βF κ γ P : ℝ} {x z y : ℝ → ℝ}

/-- **Theorem 14 (iii) for the equations of the paper.** Suppose `γ` exceeds `Γ(m)` for every `0 < m < 1`,
written without division as `κ m - artanh m / β < γ tanh (βF m)`; this is the condition `γ > γ*` that no
settled state exists. Then on every periodic solution other than the resting point, insiders, the followers'
belief and the followers each take both signs. -/
theorem chase_both_change_venue_tanh (ha : 0 < a) (hbI : 0 < bI) (hbF : 0 < bF) (hβ : 0 < β)
    (hβF : 0 < βF) (hκ : 0 < κ) (hγ : 0 < γ) (hP : 0 < P)
    (hx : ∀ t, HasDerivAt x (bI * (Real.tanh (β * (κ * x t - γ * y t)) - x t)) t)
    (hz : ∀ t, HasDerivAt z (a * (x t - z t)) t)
    (hy : ∀ t, HasDerivAt y (bF * (Real.tanh (βF * z t) - y t)) t)
    (px : Function.Periodic x P) (pz : Function.Periodic z P) (py : Function.Periodic y P)
    (hΓ : ∀ m, 0 < m → m < 1 → κ * m - Real.artanh m / β < γ * Real.tanh (βF * m))
    {t0 : ℝ} (hnot : ¬(x t0 = 0 ∧ z t0 = 0 ∧ y t0 = 0)) :
    ((∃ t, x t < 0) ∧ ∃ t, 0 < x t) ∧ ((∃ t, z t < 0) ∧ ∃ t, 0 < z t) ∧ ((∃ t, y t < 0) ∧ ∃ t, 0 < y t) := by
  have hTm : StrictMono (fun u => Real.tanh (βF * u)) := fun u v huv =>
    tanh_strictMono (mul_lt_mul_of_pos_left huv hβF)
  have hT0 : (fun u => Real.tanh (βF * u)) 0 = 0 := by simp
  have hTl : ∀ u, |(fun u => Real.tanh (βF * u)) u| ≤ (2 * βF) * |u| := fun u => by
    have := abs_tanh_le (βF * u)
    rw [abs_mul, abs_of_pos hβF] at this
    show |Real.tanh (βF * u)| ≤ 2 * βF * |u|
    linarith
  -- no settled state on the positive side
  have hno : ∀ m, 0 < m → ∀ w, Real.tanh (β * (κ * m - γ * w)) = m → w < Real.tanh (βF * m) := by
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
  -- and none on the negative side, by symmetry
  have hno' : ∀ m, m < 0 → ∀ w, Real.tanh (β * (κ * m - γ * w)) = m → Real.tanh (βF * m) < w := by
    intro m hm w hw
    have e : β * (κ * (-m) - γ * (-w)) = -(β * (κ * m - γ * w)) := by ring
    have hw' : Real.tanh (β * (κ * (-m) - γ * (-w))) = -m := by rw [e, Real.tanh_neg, hw]
    have h := hno (-m) (by linarith) (-w) hw'
    have e2 : βF * (-m) = -(βF * m) := by ring
    rw [e2, Real.tanh_neg] at h
    linarith
  exact chase_both_change_venue (S := Real.tanh) (T := fun u => Real.tanh (βF * u)) (LS := 2)
    (LT := 2 * βF) ha hbI hbF hβ hκ hγ hP (by norm_num) (by positivity) tanh_strictMono hTm
    Real.tanh_zero hT0 abs_tanh_le hTl hx hz hy px pz py hno hno' hnot

end Tanh

/-! ## The time in a venue for sharp switching with equal speeds (Proposition 16) -/

/-- With `θ = κ / γ` in `(0, 1)`, the time `T = (2 / r) artanh √θ` solves `tanh² (r T / 2) = θ`. -/
theorem sharp_venue_time {r θ : ℝ} (hr : 0 < r) (hθ0 : 0 < θ) (hθ1 : θ < 1) :
    Real.tanh (r * (2 / r * Real.artanh (Real.sqrt θ)) / 2) ^ 2 = θ := by
  have e : r * (2 / r * Real.artanh (Real.sqrt θ)) / 2 = Real.artanh (Real.sqrt θ) := by field_simp
  have h1 : Real.sqrt θ < 1 := by
    rw [← Real.sqrt_one]
    exact Real.sqrt_lt_sqrt hθ0.le hθ1
  have h0 : (-1 : ℝ) < Real.sqrt θ := by linarith [Real.sqrt_nonneg θ]
  rw [e, Real.tanh_artanh ⟨h0, h1⟩, Real.sq_sqrt hθ0.le]

/-- It is the only positive solution. -/
theorem sharp_venue_time_unique {r θ T : ℝ} (hr : 0 < r) (hT : 0 < T)
    (h : Real.tanh (r * T / 2) ^ 2 = θ) : T = 2 / r * Real.artanh (Real.sqrt θ) := by
  have hpos : 0 < Real.tanh (r * T / 2) := by
    have h0 : (0 : ℝ) < r * T / 2 := by positivity
    have := tanh_strictMono h0
    rwa [Real.tanh_zero] at this
  have hs : Real.sqrt θ = Real.tanh (r * T / 2) := by
    rw [← h, Real.sqrt_sq hpos.le]
  rw [hs, Real.artanh_tanh]
  field_simp

/-! ## The time in a venue for sharp switching, the general equation (Proposition 16) -/

/-- A function that is continuous on `[u, v]` with derivative zero inside takes the same value at both ends. -/
theorem const_of_deriv_zero_Icc {F : ℝ → ℝ} {u v : ℝ} (huv : u ≤ v) (hc : ContinuousOn F (Icc u v))
    (hd : ∀ t, u < t → t < v → HasDerivAt F 0 t) : F v = F u := by
  have hmono : MonotoneOn F (Icc u v) := by
    apply monotoneOn_of_deriv_nonneg (convex_Icc u v) hc
    · intro t ht
      rw [interior_Icc] at ht
      exact (hd t ht.1 ht.2).differentiableAt.differentiableWithinAt
    · intro t ht
      rw [interior_Icc] at ht
      rw [(hd t ht.1 ht.2).deriv]
  have hanti : AntitoneOn F (Icc u v) := by
    apply antitoneOn_of_deriv_nonpos (convex_Icc u v) hc
    · intro t ht
      rw [interior_Icc] at ht
      exact (hd t ht.1 ht.2).differentiableAt.differentiableWithinAt
    · intro t ht
      rw [interior_Icc] at ht
      rw [(hd t ht.1 ht.2).deriv]
  exact le_antisymm (hanti (left_mem_Icc.mpr huv) (right_mem_Icc.mpr huv) huv)
    (hmono (left_mem_Icc.mpr huv) (right_mem_Icc.mpr huv) huv)

/-- **Proposition 16, the general equation, from the equations of motion.** Over a half-period `[0, T]` in which
insiders stay in venue A, belief obeys `z' = a (1 - z)` and starts at minus its final value. Let `t₁` be a moment
at which belief is zero. Followers drift toward B before `t₁` and toward A after it, start at `-θ` and end at
`θ`. Then `e^{a t₁} = 2 / (1 + e^{-aT})` and
`θ = 1 - 2 e^{-b T} / (1 + e^{-b T}) · e^{b t₁}`. -/
theorem sharp_half_period {a b T t1 θ : ℝ} {z y : ℝ → ℝ} (h0 : 0 ≤ t1) (h1 : t1 ≤ T)
    (hzc : ContinuousOn z (Icc 0 T))
    (hz : ∀ t, 0 < t → t < T → HasDerivAt z (a * (1 - z t)) t)
    (hsym : z T = -z 0) (hz1 : z t1 = 0)
    (hyc : ContinuousOn y (Icc 0 T))
    (hy1 : ∀ t, 0 < t → t < t1 → HasDerivAt y (b * (-1 - y t)) t)
    (hy2 : ∀ t, t1 < t → t < T → HasDerivAt y (b * (1 - y t)) t)
    (hy0 : y 0 = -θ) (hyT : y T = θ) :
    Real.exp (a * t1) = 2 / (1 + Real.exp (-(a * T))) ∧
      θ = 1 - 2 * Real.exp (-(b * T)) / (1 + Real.exp (-(b * T))) * Real.exp (b * t1) := by
  have hT : 0 ≤ T := le_trans h0 h1
  have hexpc : ∀ k : ℝ, Continuous (fun s : ℝ => Real.exp (k * s)) := fun k =>
    Real.continuous_exp.comp (continuous_const.mul continuous_id)
  have hE : ∀ (k u : ℝ), HasDerivAt (fun s => Real.exp (k * s)) (Real.exp (k * u) * k) u := fun k u =>
    (hasDerivAt_const_mul k).exp
  -- belief: (z - 1) e^{a s} is constant on [0, T]
  have hG1c : ContinuousOn (fun s => (z s - 1) * Real.exp (a * s)) (Icc 0 T) :=
    (hzc.sub continuousOn_const).mul (hexpc a).continuousOn
  have hG1d : ∀ t, 0 < t → t < T → HasDerivAt (fun s => (z s - 1) * Real.exp (a * s)) 0 t := by
    intro t ht ht'
    exact (((hz t ht ht').sub_const 1).mul (hE a t)).congr_deriv (by ring)
  have e1 := const_of_deriv_zero_Icc hT hG1c hG1d
  have e2 := const_of_deriv_zero_Icc h0 (hG1c.mono (Icc_subset_Icc le_rfl h1))
    (fun t ht ht' => hG1d t ht (lt_of_lt_of_le ht' h1))
  simp only [mul_zero, Real.exp_zero, mul_one] at e1 e2
  rw [hsym] at e1
  rw [hz1] at e2
  -- followers: (y + 1) e^{b s} on [0, t₁], (y - 1) e^{b s} on [t₁, T]
  have hG2c : ContinuousOn (fun s => (y s + 1) * Real.exp (b * s)) (Icc 0 t1) :=
    ((hyc.mono (Icc_subset_Icc le_rfl h1)).add continuousOn_const).mul (hexpc b).continuousOn
  have hG2d : ∀ t, 0 < t → t < t1 → HasDerivAt (fun s => (y s + 1) * Real.exp (b * s)) 0 t := by
    intro t ht ht'
    exact (((hy1 t ht ht').add_const 1).mul (hE b t)).congr_deriv (by ring)
  have hG3c : ContinuousOn (fun s => (y s - 1) * Real.exp (b * s)) (Icc t1 T) :=
    ((hyc.mono (Icc_subset_Icc h0 le_rfl)).sub continuousOn_const).mul (hexpc b).continuousOn
  have hG3d : ∀ t, t1 < t → t < T → HasDerivAt (fun s => (y s - 1) * Real.exp (b * s)) 0 t := by
    intro t ht ht'
    exact (((hy2 t ht ht').sub_const 1).mul (hE b t)).congr_deriv (by ring)
  have e3 := const_of_deriv_zero_Icc h0 hG2c hG2d
  have e4 := const_of_deriv_zero_Icc h1 hG3c hG3d
  simp only [mul_zero, Real.exp_zero, mul_one] at e3
  rw [hy0] at e3
  rw [hyT] at e4
  constructor
  · have hA : 0 < Real.exp (a * T) := Real.exp_pos _
    have hinv : Real.exp (a * T) * (Real.exp (a * T))⁻¹ = 1 := mul_inv_cancel₀ hA.ne'
    rw [Real.exp_neg, eq_div_iff (by positivity)]
    have e5 : Real.exp (a * t1) = 1 - z 0 := by linarith
    rw [e5]
    linear_combination (Real.exp (a * T))⁻¹ * e1 + (z 0 + 1) * hinv
  · have hB : 0 < Real.exp (b * T) := Real.exp_pos _
    have hinv : Real.exp (b * T) * (Real.exp (b * T))⁻¹ = 1 := mul_inv_cancel₀ hB.ne'
    have hX : 2 * Real.exp (b * t1) = (1 - θ) * (1 + Real.exp (b * T)) := by linarith
    rw [Real.exp_neg]
    have hne : (1 + (Real.exp (b * T))⁻¹) ≠ 0 := by positivity
    have h2 : 2 * (Real.exp (b * T))⁻¹ * Real.exp (b * t1) = (1 - θ) * (1 + (Real.exp (b * T))⁻¹) := by
      linear_combination (Real.exp (b * T))⁻¹ * hX + (1 - θ) * hinv
    have h3 : 2 * (Real.exp (b * T))⁻¹ / (1 + (Real.exp (b * T))⁻¹) * Real.exp (b * t1) = 1 - θ := by
      rw [div_mul_eq_mul_div, h2, mul_div_assoc, div_self hne, mul_one]
    linarith

/-- The same in the form displayed in the paper:
`θ = 1 - 2 e^{-bT} / (1 + e^{-bT}) · (2 / (1 + e^{-aT}))^{b/a}`. -/
theorem sharp_venue_equation {a b T t1 θ : ℝ} {z y : ℝ → ℝ} (ha : 0 < a) (h0 : 0 ≤ t1) (h1 : t1 ≤ T)
    (hzc : ContinuousOn z (Icc 0 T))
    (hz : ∀ t, 0 < t → t < T → HasDerivAt z (a * (1 - z t)) t)
    (hsym : z T = -z 0) (hz1 : z t1 = 0)
    (hyc : ContinuousOn y (Icc 0 T))
    (hy1 : ∀ t, 0 < t → t < t1 → HasDerivAt y (b * (-1 - y t)) t)
    (hy2 : ∀ t, t1 < t → t < T → HasDerivAt y (b * (1 - y t)) t)
    (hy0 : y 0 = -θ) (hyT : y T = θ) :
    θ = 1 - 2 * Real.exp (-(b * T)) / (1 + Real.exp (-(b * T)))
      * (2 / (1 + Real.exp (-(a * T)))) ^ (b / a) := by
  obtain ⟨hA, hB⟩ := sharp_half_period h0 h1 hzc hz hsym hz1 hyc hy1 hy2 hy0 hyT
  have e : b * t1 = a * t1 * (b / a) := by field_simp
  rw [← hA, ← Real.exp_mul, ← e]
  exact hB

/-- **Insiders do stay for the whole half-period.** With `0 < θ < 1`, on the half-period above the followers'
share stays below `θ` until the end, so insiders (who leave when it reaches `θ = κ / γ`) have no reason to move
earlier. -/
theorem sharp_insiders_stay {b T t1 θ : ℝ} {y : ℝ → ℝ} (hb : 0 < b) (hθ0 : 0 < θ) (hθ1 : θ < 1)
    (hyc : ContinuousOn y (Icc 0 T))
    (hy1 : ∀ t, 0 < t → t < t1 → HasDerivAt y (b * (-1 - y t)) t)
    (hy2 : ∀ t, t1 < t → t < T → HasDerivAt y (b * (1 - y t)) t)
    (hy0 : y 0 = -θ) (hyT : y T = θ) :
    ∀ s, 0 ≤ s → s < T → y s < θ := by
  intro s hs0 hsT
  have hexpc : Continuous (fun u : ℝ => Real.exp (b * u)) :=
    Real.continuous_exp.comp (continuous_const.mul continuous_id)
  have hE : ∀ u : ℝ, HasDerivAt (fun v => Real.exp (b * v)) (Real.exp (b * u) * b) u := fun u =>
    (hasDerivAt_const_mul b).exp
  by_contra hcon
  have hge : θ ≤ y s := not_lt.mp hcon
  rcases le_or_gt s t1 with hs1 | hs1
  · -- before belief crosses zero: (y + 1) e^{b u} is constant on [0, s]
    have hc : ContinuousOn (fun u => (y u + 1) * Real.exp (b * u)) (Icc 0 s) :=
      ((hyc.mono (Icc_subset_Icc le_rfl hsT.le)).add continuousOn_const).mul hexpc.continuousOn
    have hd : ∀ t, 0 < t → t < s → HasDerivAt (fun u => (y u + 1) * Real.exp (b * u)) 0 t := by
      intro t ht ht'
      exact (((hy1 t ht (lt_of_lt_of_le ht' hs1)).add_const 1).mul (hE t)).congr_deriv (by ring)
    have e := const_of_deriv_zero_Icc hs0 hc hd
    simp only [mul_zero, Real.exp_zero, mul_one] at e
    rw [hy0] at e
    have h2 : 1 ≤ Real.exp (b * s) := Real.one_le_exp (mul_nonneg hb.le hs0)
    have h3 : y s + 1 ≤ (y s + 1) * Real.exp (b * s) :=
      le_mul_of_one_le_right (by linarith) h2
    linarith
  · -- after: (y - 1) e^{b u} is constant on [s, T]
    have hc : ContinuousOn (fun u => (y u - 1) * Real.exp (b * u)) (Icc s T) :=
      ((hyc.mono (Icc_subset_Icc hs0 le_rfl)).sub continuousOn_const).mul hexpc.continuousOn
    have hd : ∀ t, s < t → t < T → HasDerivAt (fun u => (y u - 1) * Real.exp (b * u)) 0 t := by
      intro t ht ht'
      exact (((hy2 t (lt_trans hs1 ht) ht').sub_const 1).mul (hE t)).congr_deriv (by ring)
    have e := const_of_deriv_zero_Icc hsT.le hc hd
    rw [hyT] at e
    have h2 : Real.exp (b * s) < Real.exp (b * T) :=
      Real.exp_lt_exp.mpr (mul_lt_mul_of_pos_left hsT hb)
    have h3 : (θ - 1) * Real.exp (b * T) < (θ - 1) * Real.exp (b * s) :=
      mul_lt_mul_of_neg_left h2 (by linarith)
    have h4 : (θ - 1) * Real.exp (b * s) ≤ (y s - 1) * Real.exp (b * s) :=
      mul_le_mul_of_nonneg_right (by linarith) (Real.exp_pos _).le
    linarith

/-- **The symmetric cycle of Proposition 16 exists.** For every `0 < θ < 1` and all positive speeds there are
a half-period `T`, a moment `0 < t₁ < T`, and a belief `z` and a followers' share `y` with these properties.
Belief obeys `z' = a (1 - z)` (insiders are in venue A), ends at minus its starting value, and is negative before
`t₁` and positive after it. Followers obey `y' = b (-1 - y)` before `t₁` and `y' = b (1 - y)` after it, start at
`-θ`, stay below `θ` until `T`, and reach `θ` exactly at `T`. Mirroring these functions gives the next
half-period, and so on. -/
theorem sharp_cycle_exists {a b θ : ℝ} (ha : 0 < a) (hb : 0 < b) (hθ0 : 0 < θ) (hθ1 : θ < 1) :
    ∃ T t1 : ℝ, ∃ z y : ℝ → ℝ, 0 < t1 ∧ t1 < T ∧
      (∀ t, HasDerivAt z (a * (1 - z t)) t) ∧ z T = -z 0 ∧ z t1 = 0 ∧
      (∀ t, t < t1 → z t < 0) ∧ (∀ t, t1 < t → 0 < z t) ∧
      Continuous y ∧ (∀ t, t < t1 → HasDerivAt y (b * (-1 - y t)) t) ∧
      (∀ t, t1 < t → HasDerivAt y (b * (1 - y t)) t) ∧
      y 0 = -θ ∧ y T = θ ∧ (∀ s, 0 ≤ s → s < T → y s < θ) := by
  -- the moment belief crosses zero, as a function of the half-period
  set τ : ℝ → ℝ := fun T => Real.log (2 / (1 + Real.exp (-(a * T)))) / a with hτ
  set F : ℝ → ℝ := fun T => 2 * Real.exp (-(b * T)) * Real.exp (b * τ T) / (1 + Real.exp (-(b * T)))
    with hF
  have hLpos : ∀ T : ℝ, 0 < 2 / (1 + Real.exp (-(a * T))) := fun T => by positivity
  have hexpc : ∀ k : ℝ, Continuous (fun T : ℝ => Real.exp (-(k * T))) := fun k =>
    Real.continuous_exp.comp ((continuous_const.mul continuous_id).neg)
  have hden : ∀ k T : ℝ, 1 + Real.exp (-(k * T)) ≠ 0 := fun k T =>
    ne_of_gt (by have := Real.exp_pos (-(k * T)); linarith)
  have hτc : Continuous τ := by
    rw [hτ]
    refine Continuous.div_const (Continuous.log ?_ (fun T => (hLpos T).ne')) a
    exact continuous_const.div (continuous_const.add (hexpc a)) (hden a)
  have hFc : Continuous F := by
    rw [hF]
    refine Continuous.div ?_ (continuous_const.add (hexpc b)) (hden b)
    exact (continuous_const.mul (hexpc b)).mul (Real.continuous_exp.comp (continuous_const.mul hτc))
  have hF0 : F 0 = 1 := by
    simp only [hF, hτ]
    norm_num
  -- F is small far out
  set C : ℝ := Real.exp (b * (Real.log 2 / a)) with hC
  have hCpos : 0 < C := Real.exp_pos _
  have hFle : ∀ T : ℝ, 0 < T → F T ≤ 2 * C / (b * T) := by
    intro T hT
    have h1 : τ T ≤ Real.log 2 / a := by
      simp only [hτ]
      apply div_le_div_of_nonneg_right _ ha.le
      apply Real.log_le_log (hLpos T)
      rw [div_le_iff₀ (by positivity)]
      nlinarith [Real.exp_pos (-(a * T))]
    have h2 : Real.exp (b * τ T) ≤ C := Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_left h1 hb.le)
    have h3 : Real.exp (-(b * T)) ≤ 1 / (b * T) := by
      rw [Real.exp_neg, ← one_div]
      apply one_div_le_one_div_of_le (by positivity)
      linarith [Real.add_one_le_exp (b * T)]
    have h4 : 0 < Real.exp (-(b * T)) := Real.exp_pos _
    have h5 : 0 < Real.exp (b * τ T) := Real.exp_pos _
    calc F T ≤ 2 * Real.exp (-(b * T)) * Real.exp (b * τ T) := by
          simp only [hF]
          apply div_le_self (by positivity)
          linarith
      _ ≤ 2 * (1 / (b * T)) * C := by gcongr
      _ = 2 * C / (b * T) := by ring
  set T0 : ℝ := 2 * (2 * C) / ((1 - θ) * b) with hT0
  have hT0pos : 0 < T0 := by rw [hT0]; apply div_pos (by positivity); nlinarith
  have hFT0 : F T0 ≤ 1 - θ := by
    refine le_trans (hFle T0 hT0pos) ?_
    have h1θ : 0 < 1 - θ := by linarith
    rw [hT0, div_le_iff₀ (by positivity)]
    field_simp
    nlinarith
  obtain ⟨T, hTmem, hFT⟩ : ∃ T ∈ Icc (0 : ℝ) T0, F T = 1 - θ :=
    intermediate_value_Icc' hT0pos.le hFc.continuousOn ⟨hFT0, by rw [hF0]; linarith⟩
  have hT : 0 < T := by
    rcases hTmem.1.lt_or_eq with h | h
    · exact h
    · rw [← h, hF0] at hFT; linarith
  -- the pieces
  set E : ℝ := Real.exp (-(a * T)) with hE
  have hEpos : 0 < E := Real.exp_pos _
  have hE1 : E < 1 := by
    have h1 : Real.exp (-(a * T)) < Real.exp 0 :=
      Real.exp_lt_exp.mpr (by have := mul_pos ha hT; linarith)
    rwa [Real.exp_zero] at h1
  set t1 : ℝ := τ T with ht1
  have hexp1 : Real.exp (a * t1) = 2 / (1 + E) := by
    have e : a * t1 = Real.log (2 / (1 + E)) := by simp only [ht1, hτ, hE]; field_simp
    rw [e, Real.exp_log (hLpos T)]
  have ht1pos : 0 < t1 := by
    have h1 : 0 < Real.log (2 / (1 + E)) := by
      apply Real.log_pos
      rw [lt_div_iff₀ (by positivity)]
      linarith
    simp only [ht1, hτ]
    exact div_pos h1 ha
  have ht1T : t1 < T := by
    have h1 : Real.log (2 / (1 + E)) < a * T := by
      rw [Real.log_lt_iff_lt_exp (hLpos T)]
      have e : Real.exp (a * T) = E⁻¹ := by rw [hE, Real.exp_neg, inv_inv]
      rw [e, div_lt_iff₀ (by positivity), ← one_div, div_mul_eq_mul_div, lt_div_iff₀ hEpos]
      nlinarith
    simp only [ht1, hτ]
    rw [div_lt_iff₀ ha]
    linarith
  set B : ℝ := Real.exp (-(b * T)) with hB
  have hBpos : 0 < B := Real.exp_pos _
  set X : ℝ := Real.exp (b * t1) with hX
  have hXpos : 0 < X := Real.exp_pos _
  have hkey : (1 - θ) * (1 + B) = 2 * B * X := by
    have h1 : 2 * B * X / (1 + B) = 1 - θ := hFT
    rw [div_eq_iff (by positivity)] at h1
    linarith
  set Y1 : ℝ := -1 + (1 - θ) * Real.exp (-(b * t1)) with hY1
  let z : ℝ → ℝ := fun t => 1 - Real.exp (a * (t1 - t))
  let y : ℝ → ℝ := fun t => if t ≤ t1 then -1 + (1 - θ) * Real.exp (-(b * t))
    else 1 - (1 - Y1) * Real.exp (-(b * (t - t1)))
  have hz : ∀ t, HasDerivAt z (a * (1 - z t)) t := by
    intro t
    have h1 : HasDerivAt (fun s : ℝ => a * (t1 - s)) (a * (0 - 1)) t :=
      ((hasDerivAt_const t t1).sub (hasDerivAt_id t)).const_mul a
    have h2 := (h1.exp).const_sub 1
    refine h2.congr_deriv ?_
    show -(Real.exp (a * (t1 - t)) * (a * (0 - 1))) = a * (1 - (1 - Real.exp (a * (t1 - t))))
    ring
  have hy1 : ∀ t, t < t1 → HasDerivAt y (b * (-1 - y t)) t := by
    intro t ht
    have h1 : HasDerivAt (fun s : ℝ => -(b * s)) (-(b * 1)) t := ((hasDerivAt_id t).const_mul b).neg
    have h2 : HasDerivAt (fun s : ℝ => -1 + (1 - θ) * Real.exp (-(b * s)))
        ((1 - θ) * (Real.exp (-(b * t)) * (-(b * 1)))) t := ((h1.exp).const_mul (1 - θ)).const_add (-1)
    have heq : y =ᶠ[𝓝 t] fun s : ℝ => -1 + (1 - θ) * Real.exp (-(b * s)) := by
      refine Filter.eventuallyEq_of_mem (Iio_mem_nhds ht) (fun s hs => ?_)
      have hs' : s ≤ t1 := le_of_lt hs
      show (if s ≤ t1 then _ else _) = _
      simp only [hs', ↓reduceIte]
    refine (h2.congr_of_eventuallyEq heq).congr_deriv ?_
    have ht' : t ≤ t1 := ht.le
    show _ = b * (-1 - (if t ≤ t1 then _ else _))
    simp only [ht', ↓reduceIte]; ring
  have hy2 : ∀ t, t1 < t → HasDerivAt y (b * (1 - y t)) t := by
    intro t ht
    have h1 : HasDerivAt (fun s : ℝ => -(b * (s - t1))) (-(b * 1)) t :=
      (((hasDerivAt_id t).sub_const t1).const_mul b).neg
    have h2 : HasDerivAt (fun s : ℝ => 1 - (1 - Y1) * Real.exp (-(b * (s - t1))))
        (-((1 - Y1) * (Real.exp (-(b * (t - t1))) * (-(b * 1))))) t :=
      ((h1.exp).const_mul (1 - Y1)).const_sub 1
    have heq : y =ᶠ[𝓝 t] fun s : ℝ => 1 - (1 - Y1) * Real.exp (-(b * (s - t1))) := by
      refine Filter.eventuallyEq_of_mem (Ioi_mem_nhds ht) (fun s hs => ?_)
      have hs' : ¬ (s ≤ t1) := not_le.mpr hs
      show (if s ≤ t1 then _ else _) = _
      simp only [hs', ↓reduceIte]
    refine (h2.congr_of_eventuallyEq heq).congr_deriv ?_
    have ht' : ¬ (t ≤ t1) := not_le.mpr ht
    show _ = b * (1 - (if t ≤ t1 then _ else _))
    simp only [ht', ↓reduceIte]; ring
  have hyc : Continuous y := by
    apply Continuous.if_le (by fun_prop) (by fun_prop) continuous_id continuous_const
    intro t ht
    have ht' : t = t1 := ht
    rw [ht', hY1]
    simp
  have hy0 : y 0 = -θ := by
    have h0 : (0 : ℝ) ≤ t1 := ht1pos.le
    show (if (0 : ℝ) ≤ t1 then _ else _) = _
    simp only [h0, ↓reduceIte, mul_zero, neg_zero, Real.exp_zero, mul_one]; ring
  have hyT : y T = θ := by
    have hT' : ¬ (T ≤ t1) := not_le.mpr ht1T
    show (if T ≤ t1 then _ else _) = _
    simp only [hT', ↓reduceIte]
    have e1 : Real.exp (-(b * (T - t1))) = B * X := by
      rw [hB, hX, ← Real.exp_add]; congr 1; ring
    have e2 : Real.exp (-(b * t1)) * X = 1 := by
      rw [hX, ← Real.exp_add]; simp
    rw [e1, hY1]
    linear_combination hkey + ((1 - θ) * B) * e2
  refine ⟨T, t1, z, y, ht1pos, ht1T, hz, ?_, ?_, ?_, ?_, hyc, hy1, hy2, hy0, hyT, ?_⟩
  · show 1 - Real.exp (a * (t1 - T)) = -(1 - Real.exp (a * (t1 - 0)))
    have e1 : Real.exp (a * (t1 - T)) = 2 / (1 + E) * E := by
      rw [← hexp1, hE, ← Real.exp_add]; congr 1; ring
    rw [e1, sub_zero, hexp1]
    field_simp
    ring
  · show 1 - Real.exp (a * (t1 - t1)) = 0
    simp
  · intro t ht
    show 1 - Real.exp (a * (t1 - t)) < 0
    have : Real.exp 0 < Real.exp (a * (t1 - t)) := Real.exp_lt_exp.mpr (mul_pos ha (by linarith))
    rw [Real.exp_zero] at this
    linarith
  · intro t ht
    show 0 < 1 - Real.exp (a * (t1 - t))
    have : Real.exp (a * (t1 - t)) < Real.exp 0 :=
      Real.exp_lt_exp.mpr (mul_neg_of_pos_of_neg ha (by linarith))
    rw [Real.exp_zero] at this
    linarith
  · exact sharp_insiders_stay hb hθ0 hθ1 hyc.continuousOn (fun t _ ht => hy1 t ht)
      (fun t ht _ => hy2 t ht) hy0 hyT

/-- The right side of the venue-time equation falls as the half-period grows: with
`g(T) = 2 e^{-bT} / (1 + e^{-bT}) · e^{b t₁(T)}` and `t₁(T) = log (2 / (1 + e^{-aT})) / a`, `g` is strictly
decreasing on `T ≥ 0`. -/
theorem sharp_rhs_strictAnti {a b : ℝ} (ha : 0 < a) (hb : 0 < b) :
    StrictAntiOn (fun T : ℝ => 2 * Real.exp (-(b * T)) / (1 + Real.exp (-(b * T)))
      * Real.exp (b * (Real.log (2 / (1 + Real.exp (-(a * T)))) / a))) (Ici 0) := by
  set Λ : ℝ → ℝ := fun T => Real.log 2 - b * T - Real.log (1 + Real.exp (-(b * T)))
    + b * ((Real.log 2 - Real.log (1 + Real.exp (-(a * T)))) / a) with hΛ
  have hpos : ∀ k T : ℝ, 0 < 1 + Real.exp (-(k * T)) := fun k T => by
    have := Real.exp_pos (-(k * T)); linarith
  have hEd : ∀ k T : ℝ, HasDerivAt (fun s : ℝ => Real.exp (-(k * s))) (Real.exp (-(k * T)) * (-(k * 1))) T :=
    fun k T => (((hasDerivAt_id T).const_mul k).neg).exp
  have hLd : ∀ k T : ℝ, HasDerivAt (fun s : ℝ => Real.log (1 + Real.exp (-(k * s))))
      (Real.exp (-(k * T)) * (-(k * 1)) / (1 + Real.exp (-(k * T)))) T :=
    fun k T => ((hEd k T).const_add 1).log (hpos k T).ne'
  have hΛd : ∀ T : ℝ, HasDerivAt Λ
      (0 - b * 1 - Real.exp (-(b * T)) * (-(b * 1)) / (1 + Real.exp (-(b * T)))
        + b * ((0 - Real.exp (-(a * T)) * (-(a * 1)) / (1 + Real.exp (-(a * T)))) / a)) T := by
    intro T
    exact (((hasDerivAt_const T (Real.log 2)).sub ((hasDerivAt_id T).const_mul b)).sub (hLd b T)).add
      ((((hasDerivAt_const T (Real.log 2)).sub (hLd a T)).div_const a).const_mul b)
  have hanti : StrictAntiOn Λ (Ici 0) := by
    apply strictAntiOn_of_deriv_neg (convex_Ici 0)
    · exact fun T _ => (hΛd T).continuousAt.continuousWithinAt
    · intro T hT
      rw [interior_Ici] at hT
      rw [(hΛd T).deriv]
      have hA0 : 0 < Real.exp (-(a * T)) := Real.exp_pos _
      have hB0 : 0 < Real.exp (-(b * T)) := Real.exp_pos _
      have hA1 : Real.exp (-(a * T)) < 1 := by
        have : Real.exp (-(a * T)) < Real.exp 0 :=
          Real.exp_lt_exp.mpr (by have := mul_pos ha hT; linarith)
        rwa [Real.exp_zero] at this
      have hB1 : Real.exp (-(b * T)) < 1 := by
        have : Real.exp (-(b * T)) < Real.exp 0 :=
          Real.exp_lt_exp.mpr (by have := mul_pos hb hT; linarith)
        rwa [Real.exp_zero] at this
      have e : 0 - b * 1 - Real.exp (-(b * T)) * (-(b * 1)) / (1 + Real.exp (-(b * T)))
          + b * ((0 - Real.exp (-(a * T)) * (-(a * 1)) / (1 + Real.exp (-(a * T)))) / a)
          = b * (Real.exp (-(a * T)) * Real.exp (-(b * T)) - 1)
            / ((1 + Real.exp (-(a * T))) * (1 + Real.exp (-(b * T)))) := by
        have := (hpos a T).ne'
        have := (hpos b T).ne'
        field_simp
        ring
      rw [e]
      apply div_neg_of_neg_of_pos _ (mul_pos (hpos a T) (hpos b T))
      have : Real.exp (-(a * T)) * Real.exp (-(b * T)) < 1 := by nlinarith
      nlinarith
  have hG : ∀ T : ℝ, 2 * Real.exp (-(b * T)) / (1 + Real.exp (-(b * T)))
      * Real.exp (b * (Real.log (2 / (1 + Real.exp (-(a * T)))) / a)) = Real.exp (Λ T) := by
    intro T
    have h2 : (0 : ℝ) < 2 := two_pos
    show _ = Real.exp (Real.log 2 - b * T - Real.log (1 + Real.exp (-(b * T)))
      + b * ((Real.log 2 - Real.log (1 + Real.exp (-(a * T)))) / a))
    rw [Real.exp_add, Real.exp_sub, Real.exp_sub, Real.exp_log h2, Real.exp_log (hpos b T),
      ← Real.log_div h2.ne' (hpos a T).ne', Real.exp_neg]
    have e : Real.exp (b * T) ≠ 0 := (Real.exp_pos _).ne'
    have := (hpos b T).ne'
    rw [Real.exp_neg] at this
    field_simp
  intro T hT T' hT' hlt
  show 2 * Real.exp (-(b * T')) / (1 + Real.exp (-(b * T')))
      * Real.exp (b * (Real.log (2 / (1 + Real.exp (-(a * T')))) / a))
    < 2 * Real.exp (-(b * T)) / (1 + Real.exp (-(b * T)))
      * Real.exp (b * (Real.log (2 / (1 + Real.exp (-(a * T)))) / a))
  rw [hG T, hG T']
  exact Real.exp_lt_exp.mpr (hanti hT hT' hlt)

/-- **The half-period of Proposition 16 is unique.** Two half-periods of the kind described in
`sharp_half_period`, with the same `θ` and the same speeds, have the same length and the same moment at which
belief crosses zero. -/
theorem sharp_half_period_unique {a b θ T t1 T' t1' : ℝ} {z y z' y' : ℝ → ℝ} (ha : 0 < a) (hb : 0 < b)
    (hT : 0 ≤ T) (hT' : 0 ≤ T')
    (h0 : 0 ≤ t1) (h1 : t1 ≤ T) (hzc : ContinuousOn z (Icc 0 T))
    (hz : ∀ t, 0 < t → t < T → HasDerivAt z (a * (1 - z t)) t) (hsym : z T = -z 0) (hz1 : z t1 = 0)
    (hyc : ContinuousOn y (Icc 0 T)) (hy1 : ∀ t, 0 < t → t < t1 → HasDerivAt y (b * (-1 - y t)) t)
    (hy2 : ∀ t, t1 < t → t < T → HasDerivAt y (b * (1 - y t)) t) (hy0 : y 0 = -θ) (hyT : y T = θ)
    (h0' : 0 ≤ t1') (h1' : t1' ≤ T') (hzc' : ContinuousOn z' (Icc 0 T'))
    (hz' : ∀ t, 0 < t → t < T' → HasDerivAt z' (a * (1 - z' t)) t) (hsym' : z' T' = -z' 0)
    (hz1' : z' t1' = 0)
    (hyc' : ContinuousOn y' (Icc 0 T')) (hy1' : ∀ t, 0 < t → t < t1' → HasDerivAt y' (b * (-1 - y' t)) t)
    (hy2' : ∀ t, t1' < t → t < T' → HasDerivAt y' (b * (1 - y' t)) t) (hy0' : y' 0 = -θ)
    (hyT' : y' T' = θ) :
    T = T' ∧ t1 = t1' := by
  obtain ⟨hA, hB⟩ := sharp_half_period h0 h1 hzc hz hsym hz1 hyc hy1 hy2 hy0 hyT
  obtain ⟨hA', hB'⟩ := sharp_half_period h0' h1' hzc' hz' hsym' hz1' hyc' hy1' hy2' hy0' hyT'
  have ht : ∀ {T t1 : ℝ}, Real.exp (a * t1) = 2 / (1 + Real.exp (-(a * T))) →
      b * t1 = b * (Real.log (2 / (1 + Real.exp (-(a * T)))) / a) := by
    intro T t1 h
    rw [← h, Real.log_exp]
    field_simp
  rw [ht hA] at hB
  rw [ht hA'] at hB'
  have hanti := sharp_rhs_strictAnti ha hb
  have hTT : T = T' := by
    apply hanti.injOn (mem_Ici.mpr hT) (mem_Ici.mpr hT')
    show 2 * Real.exp (-(b * T)) / (1 + Real.exp (-(b * T)))
        * Real.exp (b * (Real.log (2 / (1 + Real.exp (-(a * T)))) / a))
      = 2 * Real.exp (-(b * T')) / (1 + Real.exp (-(b * T')))
        * Real.exp (b * (Real.log (2 / (1 + Real.exp (-(a * T')))) / a))
    linarith
  refine ⟨hTT, ?_⟩
  rw [← hTT] at hA'
  have h3 : Real.exp (a * t1) = Real.exp (a * t1') := by rw [hA, hA']
  have h4 := Real.exp_injective h3
  exact mul_left_cancel₀ ha.ne' h4

end Crowding
