/-
Crowding Out the Good: Lean 4 formalization of the new propositions and corollaries
added to the paper:

- Corollary 5 (`cor:firstpeak`): the first peak is strictly the highest (`lyapunov_at_peak`,
  `first_peak_strictly_highest`).
- Proposition 5 / Fate 2 (`prop:delay`): Hopf onset period bounds 2 τ_c < T_c < 4 τ_c for all G > 1
  (`arccos_neg_inv_gt_half_pi`, `arccos_neg_inv_lt_pi`, `hopf_period_bounds`).
- Proposition 14 (`prop:hopf`): supercriticality of the mix bifurcation, ℓ₁ < 0
  (`hopf_N1_neg`, `hopf_first_lyapunov_neg`).
- Proposition (`prop:settled-hopf`): Hopf boundary of the asymmetric settled state —
  characteristic polynomial expansion (`settled_charpoly_expand`), pre-fold instability
  (`settled_prefold_unstable`), and the speed-independent stability region M_x < -8 A_x
  (`settled_speed_independent_stable`).
- Proposition (`prop:hump`): hump-shaped quality (network effects then crowding) —
  quadratic equilibria (`hump_roots_satisfy_quad`), free-standing regime (`hump_freestanding`),
  critical-mass regime (`hump_critical_mass_pos`), effective crowding slope (`hump_effective_gain`),
  Jacobian determinants (`hump_jacobian_dets`), and delay-independent stability (`hump_delay_independent_iff`).
- Proposition (`prop:potts`): K-venue Potts chase — characteristic polynomial (`potts_charpoly_expand`)
  and Routh-Hurwitz stability window (`potts_stable_iff`).
- Zero-pressure revival race (`thm:revive`, algebraic core): geometric growth of the gap
  (`revival_gap_geom`) and finite-time sign reversal (`revival_eventually_neg`).
- Möbius bridge (`rem:rhythm` (ii)): golden ratio reciprocal as the unique positive fixed point
  of R ↦ 1 / (1 + R) (`mobius_fixed_point_iff`, `mobius_golden_unique`).
-/
import Mathlib.Tactic
import Mathlib.Analysis.SpecialFunctions.Trigonometric.Inverse

namespace Crowding.Upgrades

/-! ### Corollary 5: The first peak is strictly the highest -/

/-- At a local maximum with positive deviation n > 0 and φ(r) = d r = n (so r = n / d),
the Lyapunov function V(r, n) = 2 b (½ d r²) + a c n² reduces to (b / d + a c) n². -/
theorem lyapunov_at_peak {a b c d r n : ℝ} (hd : 0 < d) (hr : r = n / d) :
    2 * b * (d * r ^ 2 / 2) + a * c * n ^ 2 = (b / d + a * c) * n ^ 2 := by
  rw [hr]
  field_simp [hd.ne']

/-- Corollary 5 (First peak is strictly the highest): since V strictly decreases along
a non-equilibrium trajectory, any later peak n₂ > 0 with strictly smaller Lyapunov value
must be strictly lower than the first peak n₁ > 0. -/
theorem first_peak_strictly_highest {a b c d r₁ n₁ r₂ n₂ : ℝ}
    (ha : 0 < a) (hb : 0 < b) (hc : 0 < c) (hd : 0 < d)
    (hn₁ : 0 < n₁) (hn₂ : 0 < n₂)
    (hr₁ : r₁ = n₁ / d) (hr₂ : r₂ = n₂ / d)
    (hV : 2 * b * (d * r₂ ^ 2 / 2) + a * c * n₂ ^ 2
        < 2 * b * (d * r₁ ^ 2 / 2) + a * c * n₁ ^ 2) :
    n₂ < n₁ := by
  rw [lyapunov_at_peak hd hr₁, lyapunov_at_peak hd hr₂] at hV
  have hcoeff : 0 < b / d + a * c := by positivity
  have hsq : n₂ ^ 2 < n₁ ^ 2 := lt_of_mul_lt_mul_left hV hcoeff.le
  nlinarith

/-! ### Proposition 5 (Fate 2): Hopf onset period bounds -/

/-- For every G > 1, arccos(-1/G) > π / 2. -/
theorem arccos_neg_inv_gt_half_pi {G : ℝ} (hG : 1 < G) :
    Real.pi / 2 < Real.arccos (-1 / G) := by
  have hneg : -1 / G < 0 := div_neg_of_neg_of_pos (by norm_num) (by linarith)
  have hge : (-1 : ℝ) ≤ -1 / G := by
    rw [le_div_iff₀ (by linarith : (0 : ℝ) < G)]; linarith
  have hlt := Real.arccos_lt_arccos hge hneg (by norm_num)
  rwa [Real.arccos_zero] at hlt

/-- For every G > 1, arccos(-1/G) < π. -/
theorem arccos_neg_inv_lt_pi {G : ℝ} (hG : 1 < G) :
    Real.arccos (-1 / G) < Real.pi := by
  have hgt : (-1 : ℝ) < -1 / G := by
    rw [lt_div_iff₀ (by linarith : (0 : ℝ) < G)]; linarith
  have hle : -1 / G ≤ 1 := by
    rw [div_le_iff₀ (by linarith : (0 : ℝ) < G)]; linarith
  have hlt := Real.arccos_lt_arccos (le_refl (-1)) hgt hle
  rwa [Real.arccos_neg_one] at hlt

/-- Hopf onset period bounds: for every G > 1 and critical delay τ_c > 0,
the onset oscillation period T_c = 2 π τ_c / arccos(-1/G) satisfies 2 τ_c < T_c < 4 τ_c. -/
theorem hopf_period_bounds {G τc : ℝ} (hG : 1 < G) (hτ : 0 < τc) :
    2 * τc < 2 * Real.pi * τc / Real.arccos (-1 / G)
      ∧ 2 * Real.pi * τc / Real.arccos (-1 / G) < 4 * τc := by
  have hlo := arccos_neg_inv_gt_half_pi hG
  have hhi := arccos_neg_inv_lt_pi hG
  have hpos : 0 < Real.arccos (-1 / G) := by linarith [Real.pi_pos]
  constructor
  · rw [lt_div_iff₀ hpos]
    nlinarith
  · rw [div_lt_iff₀ hpos]
    nlinarith

/-! ### Proposition 14: Supercriticality of the mix bifurcation -/

/-- The numerator N₁ in the first Lyapunov coefficient is strictly negative whenever
a, b_F, b_I, ω > 0 and ω² < a b_F. -/
theorem hopf_N1_neg {a bF bI ω : ℝ}
    (ha : 0 < a) (hbF : 0 < bF) (hbI : 0 < bI) (hω : 0 < ω)
    (hω2 : ω ^ 2 < a * bF) :
    ω ^ 4 - (a ^ 3 * bF + a ^ 3 * bI + a ^ 2 * bF ^ 2 + a ^ 2 * bF * bI
      + a * bF ^ 3 + a * bF ^ 2 * bI + 2 * a * bF * ω ^ 2 + 2 * a * bI * ω ^ 2
      + bF ^ 3 * bI + 2 * bF * bI * ω ^ 2) < 0 := by
  have h4 : ω ^ 4 < a ^ 2 * bF ^ 2 := by
    have h1 : 0 < ω ^ 2 := sq_pos_of_pos hω
    nlinarith
  have hpos : 0 < a ^ 3 * bF + a ^ 3 * bI + a ^ 2 * bF * bI
      + a * bF ^ 3 + a * bF ^ 2 * bI + 2 * a * bF * ω ^ 2 + 2 * a * bI * ω ^ 2
      + bF ^ 3 * bI + 2 * bF * bI * ω ^ 2 := by positivity
  linarith

/-- Proposition 14 (Supercriticality of the mix bifurcation): the first Lyapunov
coefficient ℓ₁ is strictly negative at every mix Hopf point. -/
theorem hopf_first_lyapunov_neg {a bF bI βF ω c2 ℓ1 : ℝ}
    (ha : 0 < a) (hbF : 0 < bF) (hbI : 0 < bI) (hβF : 0 < βF) (hω : 0 < ω)
    (hω2 : ω ^ 2 < a * bF)
    (hℓ : 2 * ω * ℓ1 =
      (a + bF) * (bI ^ 2 + ω ^ 2) / (bI ^ 2 * ((a + bF) ^ 2 * (ω ^ 2 + c2 ^ 2)))
        * (ω ^ 4 - (a ^ 3 * bF + a ^ 3 * bI + a ^ 2 * bF ^ 2 + a ^ 2 * bF * bI
          + a * bF ^ 3 + a * bF ^ 2 * bI + 2 * a * bF * ω ^ 2 + 2 * a * bI * ω ^ 2
          + bF ^ 3 * bI + 2 * bF * bI * ω ^ 2))
      - a ^ 2 * βF ^ 2 * (a + bF) * (bF ^ 2 + ω ^ 2)
        / ((a + bF) ^ 2 * (ω ^ 2 + c2 ^ 2))) :
    ℓ1 < 0 := by
  have hD : 0 < (a + bF) ^ 2 * (ω ^ 2 + c2 ^ 2) := by positivity
  have hN1 := hopf_N1_neg ha hbF hbI hω hω2
  have hterm1 : (a + bF) * (bI ^ 2 + ω ^ 2) / (bI ^ 2 * ((a + bF) ^ 2 * (ω ^ 2 + c2 ^ 2)))
      * (ω ^ 4 - (a ^ 3 * bF + a ^ 3 * bI + a ^ 2 * bF ^ 2 + a ^ 2 * bF * bI
        + a * bF ^ 3 + a * bF ^ 2 * bI + 2 * a * bF * ω ^ 2 + 2 * a * bI * ω ^ 2
        + bF ^ 3 * bI + 2 * bF * bI * ω ^ 2)) < 0 :=
    mul_neg_of_pos_of_neg (by positivity) hN1
  have hterm2 : 0 < a ^ 2 * βF ^ 2 * (a + bF) * (bF ^ 2 + ω ^ 2)
      / ((a + bF) ^ 2 * (ω ^ 2 + c2 ^ 2)) := by positivity
  have h2ωℓ : 2 * ω * ℓ1 < 0 := by linarith
  nlinarith

/-! ### Proposition (`prop:settled-hopf`): Hopf boundary of the asymmetric settled state -/

/-- Characteristic polynomial of the asymmetric settled state expands to a monic cubic. -/
theorem settled_charpoly_expand (lam a bF Ax Mx : ℝ) :
    (lam - Ax) * (lam + a) * (lam + bF) + a * bF * Mx
      = lam ^ 3 + (a + bF - Ax) * lam ^ 2 + (a * bF - Ax * (a + bF)) * lam
        + a * bF * (Mx - Ax) := by
  ring

/-- Pre-fold instability: whenever A_x > 0 and a + b_F < 4 A_x (in particular whenever
a + b_F < 2 A_x), the linear coefficient c₁ = a b_F - A_x (a + b_F) is strictly negative,
so the settled state loses stability via Hopf bifurcation strictly before the fold M_x = A_x. -/
theorem settled_prefold_unstable {a bF Ax : ℝ}
    (ha : 0 < a) (hbF : 0 < bF) (_hAx : 0 < Ax) (hsum : a + bF < 4 * Ax) :
    a * bF - Ax * (a + bF) < 0 := by
  have hamgm : 4 * (a * bF) ≤ (a + bF) ^ 2 := by nlinarith [sq_nonneg (a - bF)]
  have hs : 0 < a + bF := by linarith
  nlinarith

/-- Speed-independent stability region: whenever A_x < 0 and 0 < M_x < -8 A_x,
the settled state satisfies all three Routh-Hurwitz conditions (c₂ > 0, c₁ > 0, c₀ > 0,
and c₂ c₁ > c₀) for EVERY pair of positive speeds a, b_F > 0. -/
theorem settled_speed_independent_stable {a bF Ax Mx : ℝ}
    (ha : 0 < a) (hbF : 0 < bF) (hAx : Ax < 0) (hMx_pos : 0 < Mx) (hMx_lt : Mx < -8 * Ax) :
    let c2 := a + bF - Ax
    let c1 := a * bF - Ax * (a + bF)
    let c0 := a * bF * (Mx - Ax)
    0 < c2 ∧ 0 < c1 ∧ 0 < c0 ∧ c0 < c2 * c1 := by
  intro c2 c1 c0
  set u := -Ax
  set s := a + bF
  set p := a * bF
  have hu : 0 < u := by linarith
  have hs : 0 < s := by linarith
  have hp : 0 < p := by positivity
  have hamgm : 4 * p ≤ s ^ 2 := by nlinarith [sq_nonneg (a - bF)]
  refine ⟨by dsimp [c2]; linarith, by dsimp [c1]; nlinarith, by dsimp [c0]; nlinarith, ?_⟩
  have hsq : (4 * u * p) ^ 2 ≤ ((p + u ^ 2) * s) ^ 2 := by
    have h1 : (p + u ^ 2) ^ 2 * (4 * p) ≤ (p + u ^ 2) ^ 2 * s ^ 2 :=
      mul_le_mul_of_nonneg_left hamgm (sq_nonneg _)
    have h2 : (4 * u * p) ^ 2 ≤ (p + u ^ 2) ^ 2 * (4 * p) := by
      have : (p + u ^ 2) ^ 2 * (4 * p) - (4 * u * p) ^ 2 = 4 * p * (p - u ^ 2) ^ 2 := by ring
      nlinarith [sq_nonneg (p - u ^ 2)]
    linarith
  have hlin : 4 * u * p ≤ (p + u ^ 2) * s := by
    have hL : 0 ≤ 4 * u * p := by positivity
    have hR : 0 ≤ (p + u ^ 2) * s := by positivity
    nlinarith
  have h8 : 8 * u * p ≤ u * s ^ 2 + (p + u ^ 2) * s := by nlinarith
  have hid : c2 * c1 - c0 = u * s ^ 2 + (p + u ^ 2) * s - p * Mx := by
    dsimp [c2, c1, c0, u, s, p]; ring
  nlinarith

/-! ### Proposition (`prop:hump`): Hump-shaped quality (network effects then crowding) -/

/-- Both roots N_± = ((G₁ - 1) ± √Δ) / (2 c₂ d) satisfy the equilibrium quadratic
c₂ d N² - (G₁ - 1) N - d (q₀ - u₀) = 0 whenever Δ ≥ 0. -/
theorem hump_roots_satisfy_quad {c2 d G1 q0 u0 : ℝ}
    (hc2 : 0 < c2) (hd : 0 < d)
    (hΔ : 0 ≤ (G1 - 1) ^ 2 + 4 * c2 * d ^ 2 * (q0 - u0)) :
    let Δ := (G1 - 1) ^ 2 + 4 * c2 * d ^ 2 * (q0 - u0)
    let Np := ((G1 - 1) + Real.sqrt Δ) / (2 * c2 * d)
    let Nm := ((G1 - 1) - Real.sqrt Δ) / (2 * c2 * d)
    c2 * d * Np ^ 2 - (G1 - 1) * Np - d * (q0 - u0) = 0
      ∧ c2 * d * Nm ^ 2 - (G1 - 1) * Nm - d * (q0 - u0) = 0 := by
  intro Δ Np Nm
  have hsq : Real.sqrt Δ ^ 2 = Δ := Real.sq_sqrt hΔ
  have hden : 2 * c2 * d ≠ 0 := by positivity
  constructor
  · dsimp [Np]
    field_simp [hden]
    nlinarith [hsq]
  · dsimp [Nm]
    field_simp [hden]
    nlinarith [hsq]

/-- Free-standing regime (q₀ > u₀): Δ > 0 and there is a unique positive equilibrium
N_+ > 0 > N_-. -/
theorem hump_freestanding {c2 d G1 q0 u0 : ℝ}
    (hc2 : 0 < c2) (hd : 0 < d) (hq : u0 < q0) :
    let Δ := (G1 - 1) ^ 2 + 4 * c2 * d ^ 2 * (q0 - u0)
    0 < Δ
      ∧ 0 < ((G1 - 1) + Real.sqrt Δ) / (2 * c2 * d)
      ∧ ((G1 - 1) - Real.sqrt Δ) / (2 * c2 * d) < 0 := by
  intro Δ
  have hpos : 0 < 4 * c2 * d ^ 2 * (q0 - u0) := by
    have : 0 < q0 - u0 := by linarith
    positivity
  have hΔ : 0 < Δ := by dsimp [Δ]; nlinarith [sq_nonneg (G1 - 1)]
  have hsq : (G1 - 1) ^ 2 < Real.sqrt Δ ^ 2 := by
    rw [Real.sq_sqrt hΔ.le]; dsimp [Δ]; linarith
  have hrt_pos : 0 < Real.sqrt Δ := Real.sqrt_pos.mpr hΔ
  have habs : |G1 - 1| < Real.sqrt Δ := by
    have := sq_lt_sq.mp hsq
    rwa [abs_of_pos hrt_pos] at this
  obtain ⟨hlt2, hlt1⟩ := abs_lt.mp habs
  have hden : 0 < 2 * c2 * d := by positivity
  refine ⟨hΔ, div_pos (by linarith) hden, div_neg_of_neg_of_pos (by linarith) hden⟩

/-- Critical-mass regime (q₀ < u₀): when G₁ > 1 and Δ > 0, both equilibria are positive
with 0 < N_- < N_+. -/
theorem hump_critical_mass_pos {c2 d G1 q0 u0 : ℝ}
    (hc2 : 0 < c2) (hd : 0 < d) (hq : q0 < u0) (hG1 : 1 < G1)
    (hΔ : 0 < (G1 - 1) ^ 2 + 4 * c2 * d ^ 2 * (q0 - u0)) :
    let Δ := (G1 - 1) ^ 2 + 4 * c2 * d ^ 2 * (q0 - u0)
    0 < ((G1 - 1) - Real.sqrt Δ) / (2 * c2 * d)
      ∧ ((G1 - 1) - Real.sqrt Δ) / (2 * c2 * d) < ((G1 - 1) + Real.sqrt Δ) / (2 * c2 * d) := by
  intro Δ
  have hneg : 4 * c2 * d ^ 2 * (q0 - u0) < 0 := by
    have : q0 - u0 < 0 := by linarith
    nlinarith [mul_pos hc2 (sq_pos_of_pos hd)]
  have hsq : Real.sqrt Δ ^ 2 < (G1 - 1) ^ 2 := by
    rw [Real.sq_sqrt hΔ.le]; linarith
  have hrt_pos : 0 < Real.sqrt Δ := Real.sqrt_pos.mpr hΔ
  have hrt_lt : Real.sqrt Δ < G1 - 1 := by nlinarith
  have hden : 0 < 2 * c2 * d := by positivity
  exact ⟨div_pos (by linarith) hden, div_lt_div_of_pos_right (by linarith) hden⟩

/-- Effective crowding slope at the two equilibria:
-Q'(N_+) d = √Δ - 1 and -Q'(N_-) d = -√Δ - 1, where Q'(N) = c₁ - 2 c₂ N and G₁ = c₁ d. -/
theorem hump_effective_gain {c1 c2 d q0 u0 : ℝ} (hc2 : 0 < c2) (hd : 0 < d) :
    let G1 := c1 * d
    let Δ := (G1 - 1) ^ 2 + 4 * c2 * d ^ 2 * (q0 - u0)
    let Np := ((G1 - 1) + Real.sqrt Δ) / (2 * c2 * d)
    let Nm := ((G1 - 1) - Real.sqrt Δ) / (2 * c2 * d);
    (-(c1 - 2 * c2 * Np)) * d = Real.sqrt Δ - 1
      ∧ (-(c1 - 2 * c2 * Nm)) * d = -Real.sqrt Δ - 1 := by
  intro G1 Δ Np Nm
  have hden : 2 * c2 * d ≠ 0 := by positivity
  constructor
  · dsimp [Np, G1]; field_simp [hden]; ring
  · dsimp [Nm, G1]; field_simp [hden]; ring

/-- Jacobian determinants at N_+ (stable node/focus) and N_- (saddle):
det J(N_+) = a b √Δ > 0 and det J(N_-) = -a b √Δ < 0. -/
theorem hump_jacobian_dets {a b c1 c2 d q0 u0 : ℝ}
    (ha : 0 < a) (hb : 0 < b) (hc2 : 0 < c2) (hd : 0 < d)
    (hΔ : 0 < (c1 * d - 1) ^ 2 + 4 * c2 * d ^ 2 * (q0 - u0)) :
    let G1 := c1 * d
    let Δ := (G1 - 1) ^ 2 + 4 * c2 * d ^ 2 * (q0 - u0)
    let Np := ((G1 - 1) + Real.sqrt Δ) / (2 * c2 * d)
    let Nm := ((G1 - 1) - Real.sqrt Δ) / (2 * c2 * d)
    0 < a * b * (1 - (c1 - 2 * c2 * Np) * d)
      ∧ a * b * (1 - (c1 - 2 * c2 * Nm) * d) < 0 := by
  intro G1 Δ Np Nm
  obtain ⟨hp, hm⟩ := hump_effective_gain (q0 := q0) (u0 := u0) (c1 := c1) hc2 hd
  have hrt : 0 < Real.sqrt Δ := Real.sqrt_pos.mpr hΔ
  have ep : 1 - (c1 - 2 * c2 * Np) * d = Real.sqrt Δ := by
    dsimp [Np, Δ, G1] at hp ⊢; linarith
  have em : 1 - (c1 - 2 * c2 * Nm) * d = -Real.sqrt Δ := by
    dsimp [Nm, Δ, G1] at hm ⊢; linarith
  rw [ep, em]
  exact ⟨by positivity, by nlinarith [mul_pos ha hb]⟩

/-- Delay-independent stability condition G_eff = √Δ - 1 ≤ 1 holds iff Δ ≤ 4. -/
theorem hump_delay_independent_iff {Δ : ℝ} (hΔ : 0 ≤ Δ) :
    Real.sqrt Δ - 1 ≤ 1 ↔ Δ ≤ 4 := by
  constructor
  · intro h
    have h2 : Real.sqrt Δ ≤ 2 := by linarith
    have := mul_self_le_mul_self (Real.sqrt_nonneg Δ) h2
    rw [Real.mul_self_sqrt hΔ] at this
    linarith
  · intro h
    have : Real.sqrt Δ ≤ Real.sqrt 4 := Real.sqrt_le_sqrt h
    have h4 : Real.sqrt 4 = 2 := by
      rw [show (4 : ℝ) = 2 ^ 2 by norm_num, Real.sqrt_sq (by norm_num)]
    linarith

/-! ### Proposition (`prop:potts`): K-venue Potts chase -/

/-- Characteristic polynomial of the symmetric K-venue Potts chase at the even mix. -/
theorem potts_charpoly_expand (lam a bF bI β βF γ K AK : ℝ)
    (hbI : bI ≠ 0) (hβ : β ≠ 0) (hβF : βF ≠ 0) (hK : K ≠ 0) :
    let γ0K := K ^ 2 * AK / (bI * β * βF)
    (lam - AK) * (lam + a) * (lam + bF) + a * bF * bI * β * βF * γ / K ^ 2
      = lam ^ 3 + (a + bF - AK) * lam ^ 2 + (a * bF - AK * (a + bF)) * lam
        + (a * bF * bI * β * βF / K ^ 2) * (γ - γ0K) := by
  intro γ0K
  dsimp [γ0K]
  field_simp [hbI, hβ, hβF, hK]
  ring

/-- Routh-Hurwitz stability window for the K-venue Potts chase:
c₂ > 0, c₀ > 0, and c₀ < c₂ c₁ hold iff A_K < a b_F / (a + b_F) and γ_{0,K} < γ < γ_{mix,K}. -/
theorem potts_stable_iff {a bF bI β βF γ K AK : ℝ}
    (ha : 0 < a) (hbF : 0 < bF) (hbI : 0 < bI) (hβ : 0 < β) (hβF : 0 < βF) (hK : 0 < K) :
    let γ0K := K ^ 2 * AK / (bI * β * βF)
    let γmixK := K ^ 2 * (a + bF - AK) * (a * bF - AK * (a + bF)) / (a * bF * bI * β * βF) + γ0K
    let c2 := a + bF - AK
    let c1 := a * bF - AK * (a + bF)
    let c0 := (a * bF * bI * β * βF / K ^ 2) * (γ - γ0K)
    (0 < c2 ∧ 0 < c0 ∧ c0 < c2 * c1)
      ↔ (AK < a * bF / (a + bF) ∧ γ0K < γ ∧ γ < γmixK) := by
  intro γ0K γmixK c2 c1 c0
  have hs : 0 < a + bF := by linarith
  have hfac : 0 < a * bF * bI * β * βF / K ^ 2 := by positivity
  have hc0_iff : 0 < c0 ↔ γ0K < γ := by
    dsimp [c0]
    constructor
    · intro h; nlinarith
    · intro h; exact mul_pos hfac (by linarith)
  have hrh_iff : c0 < c2 * c1 ↔ γ < γmixK := by
    dsimp [c0, γmixK]
    have hden : a * bF * bI * β * βF / K ^ 2 ≠ 0 := hfac.ne'
    have heq : (a * bF * bI * β * βF / K ^ 2)
        * (K ^ 2 * c2 * c1 / (a * bF * bI * β * βF)) = c2 * c1 := by
      field_simp [ha.ne', hbF.ne', hbI.ne', hβ.ne', hβF.ne', hK.ne']
    constructor
    · intro h
      have h1 : (a * bF * bI * β * βF / K ^ 2) * (γ - γ0K)
          < (a * bF * bI * β * βF / K ^ 2) * (K ^ 2 * c2 * c1 / (a * bF * bI * β * βF)) := by
        linarith
      have h2 := lt_of_mul_lt_mul_left h1 hfac.le
      linarith
    · intro h
      have h1 : γ - γ0K < K ^ 2 * c2 * c1 / (a * bF * bI * β * βF) := by linarith
      have h2 := mul_lt_mul_of_pos_left h1 hfac
      linarith
  have hAK_iff : AK < a * bF / (a + bF) ↔ 0 < c1 := by
    dsimp [c1]
    rw [lt_div_iff₀ hs]
    constructor <;> intro h <;> linarith
  have hc1_imp_c2 : 0 < c1 → 0 < c2 := by
    intro h
    dsimp [c1, c2] at h ⊢
    nlinarith [sq_nonneg (a - bF)]
  constructor
  · rintro ⟨hc2, hc0, hrh⟩
    have hc1 : 0 < c1 := by nlinarith
    exact ⟨hAK_iff.mpr hc1, hc0_iff.mp hc0, hrh_iff.mp hrh⟩
  · rintro ⟨hAK, hlo, hhi⟩
    have hc1 := hAK_iff.mp hAK
    exact ⟨hc1_imp_c2 hc1, hc0_iff.mpr hlo, hrh_iff.mpr hhi⟩

/-! ### Zero-pressure revival race (`thm:revive`, algebraic core) -/

/-- Exact geometric growth of the gap b_L / (k - 1) - λ_n under the iteration
λ_{n+1} = k λ_n - b_L. -/
theorem revival_gap_geom {k bL : ℝ} (hk : k ≠ 1) {lam : ℕ → ℝ}
    (hstep : ∀ n, lam (n + 1) = k * lam n - bL) (n : ℕ) :
    bL / (k - 1) - lam n = k ^ n * (bL / (k - 1) - lam 0) := by
  have hk1 : k - 1 ≠ 0 := sub_ne_zero.mpr hk
  induction n with
  | zero => simp
  | succ n ih =>
    rw [hstep n, pow_succ', mul_assoc, ← ih]
    field_simp [hk1]
    ring

/-- If k > 1 and the initial value starts below the critical threshold b_L / (k - 1),
the iteration λ_{n+1} = k λ_n - b_L becomes strictly negative in finite time. -/
theorem revival_eventually_neg {k bL : ℝ} (hk : 1 < k) {lam : ℕ → ℝ}
    (hstep : ∀ n, lam (n + 1) = k * lam n - bL)
    (h0 : lam 0 < bL / (k - 1)) :
    ∃ n : ℕ, lam n < 0 := by
  set δ := bL / (k - 1) - lam 0
  have hδ : 0 < δ := by linarith
  obtain ⟨n, hn⟩ := ((tendsto_pow_atTop_atTop_of_one_lt hk).eventually
    (Filter.eventually_gt_atTop (bL / (k - 1) / δ))).exists
  refine ⟨n, ?_⟩
  have hgap := revival_gap_geom hk.ne' hstep n
  have hmul : bL / (k - 1) < k ^ n * δ := (div_lt_iff₀ hδ).mp hn
  linarith

/-! ### Möbius bridge (`rem:rhythm` (ii)) -/

/-- For R > 0, R = 1 / (1 + R) iff R² + R - 1 = 0. -/
theorem mobius_fixed_point_iff {R : ℝ} (hR : 0 < R) :
    R = 1 / (1 + R) ↔ R ^ 2 + R - 1 = 0 := by
  have h1 : 1 + R ≠ 0 := by linarith
  rw [eq_div_iff h1]
  constructor <;> intro h <;> nlinarith

/-- The golden ratio reciprocal (√5 - 1) / 2 is the unique positive fixed point
of R ↦ 1 / (1 + R). -/
theorem mobius_golden_unique {R : ℝ} (hR : 0 < R) :
    R = 1 / (1 + R) ↔ R = (Real.sqrt 5 - 1) / 2 := by
  rw [mobius_fixed_point_iff hR]
  have h5 : Real.sqrt 5 ^ 2 = 5 := Real.sq_sqrt (by norm_num)
  have hrt_pos : 0 < Real.sqrt 5 := Real.sqrt_pos.mpr (by norm_num)
  constructor
  · intro h
    have hfac : (2 * R + 1 - Real.sqrt 5) * (2 * R + 1 + Real.sqrt 5) = 0 := by
      nlinarith [h5]
    rcases mul_eq_zero.mp hfac with h1 | h2
    · linarith
    · linarith
  · intro h
    rw [h]
    nlinarith [h5]

end Crowding.Upgrades
