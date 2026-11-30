/-
Crowding Out the Good: the working channel of the composition model, for the equations themselves
(Proposition 9).

The composition model is
    R' = a (H / (H + L) - R),     H' = bH (F(R) - H),     L' = bL (m R - L).
At a resting point with trust R* > 0 we have H* = F(R*), L* = m R* and m R*² = F(R*) (1 - R*). Proposition 9
is about the roots of the linear part there. `Linearization.lean` turns it into statements about solutions:

- `composition_rest_stable`: if the Routh-Hurwitz test holds for the cubic of Proposition 9, every solution that
  starts near the resting point tends to it at an exponential rate. `composition_stable_all_speeds`: this is so
  for all speeds when P ≤ 1 (part (i)).
- `composition_unstable`: if c₀ > 0 and c₂c₁ < c₀ there are solutions that start arbitrarily near the resting
  point and move a fixed distance away. `composition_slow_unwanted_unstable`: this is so when 1 < P < 2 - R* and
  the unwanted users are slow enough (part (ii)).
- `composition_tipped_unstable`: the same when P > 2 - R* (part (iii)).

The statements are in deviations (ρ, η, λ) = (R - R*, H - H*, L - L*). About F they assume only a second-order
expansion at R*: |F(R* + s) - F(R*) - F' s| ≤ C_F s² for small s, which every twice continuously differentiable
F has.

Checked with Lean 4.36.0 and Mathlib v4.36.0:   lake build Composition
-/
import Instability

open Set Filter Topology WithLp
open scoped Matrix RealInnerProductSpace

namespace Crowding.Composition

open Crowding.Linearization Crowding.Instability

/-- The linear part at the resting point, in the order `(ρ, η, λ)`, with `S = H* + L*`. -/
noncomputable def compJac (a bH bL m Rs F0 F' : ℝ) : Matrix (Fin 3) (Fin 3) ℝ :=
  !![-a, a * (m * Rs / (F0 + m * Rs) ^ 2), a * (-F0 / (F0 + m * Rs) ^ 2);
     bH * F', -bH, 0; bL * m, 0, -bL]

theorem compJac_cubic (a bH bL m Rs F0 F' : ℝ) :
    compJac a bH bL m Rs F0 F' * compJac a bH bL m Rs F0 F' * compJac a bH bL m Rs F0 F'
      = -(a + bH + bL) • (compJac a bH bL m Rs F0 F' * compJac a bH bL m Rs F0 F')
        - (a * bH + a * bL + bH * bL - a * bH * (m * Rs / (F0 + m * Rs) ^ 2 * F')
            - a * bL * (-F0 / (F0 + m * Rs) ^ 2 * m)) • compJac a bH bL m Rs F0 F'
        - (a * bH * bL * (1 - m * Rs / (F0 + m * Rs) ^ 2 * F' - -F0 / (F0 + m * Rs) ^ 2 * m))
            • (1 : Matrix (Fin 3) (Fin 3) ℝ) := by
  ext i j
  fin_cases i <;> fin_cases j <;>
    simp [compJac, Matrix.mul_apply, Fin.sum_univ_three] <;> ring

/-- What the quotient `H / (H + L)` adds to its linear part. -/
theorem quotient_remainder {F0 Ls η lam : ℝ} (hS : 0 < F0 + Ls) (hF0 : 0 ≤ F0) {x : ℝ}
    (hη : |η| ≤ x) (hl : |lam| ≤ x) (hx : x ≤ (F0 + Ls) / 4) :
    |(F0 + η) / ((F0 + η) + (Ls + lam)) - F0 / (F0 + Ls) - Ls / (F0 + Ls) ^ 2 * η
        - -F0 / (F0 + Ls) ^ 2 * lam| ≤ 4 * (F0 + Ls + 2 * F0) / (F0 + Ls) ^ 3 * x ^ 2 := by
  set S : ℝ := F0 + Ls with hSdef
  have hx0 : 0 ≤ x := le_trans (abs_nonneg _) hη
  have hs : |η + lam| ≤ 2 * x := by
    have := abs_add_le η lam
    linarith
  have hden : S / 2 ≤ S + (η + lam) := by
    have := (abs_le.mp hs).1
    linarith
  have hden0 : 0 < S + (η + lam) := by linarith
  have e : (F0 + η) / ((F0 + η) + (Ls + lam)) - F0 / S - Ls / S ^ 2 * η - -F0 / S ^ 2 * lam
      = -((S * η - F0 * (η + lam)) * (η + lam)) / (S ^ 2 * (S + (η + lam))) := by
    have h1 : (F0 + η) + (Ls + lam) = S + (η + lam) := by rw [hSdef]; ring
    rw [h1]
    have hLs : Ls = S - F0 := by rw [hSdef]; ring
    rw [hLs]
    field_simp
    ring
  rw [e, abs_div, abs_neg, abs_mul, abs_of_pos (by positivity : 0 < S ^ 2 * (S + (η + lam)))]
  have hnum : |S * η - F0 * (η + lam)| ≤ (S + 2 * F0) * x := by
    have h1 : |S * η - F0 * (η + lam)| ≤ |S * η| + |F0 * (η + lam)| := by
      have := abs_add_le (S * η) (-(F0 * (η + lam)))
      rwa [abs_neg, ← sub_eq_add_neg] at this
    rw [abs_mul, abs_mul, abs_of_pos hS, abs_of_nonneg hF0] at h1
    have h2 := mul_le_mul_of_nonneg_left hη hS.le
    have h3 := mul_le_mul_of_nonneg_left hs hF0
    linarith
  have hnum2 : |S * η - F0 * (η + lam)| * |η + lam| ≤ (S + 2 * F0) * x * (2 * x) :=
    mul_le_mul hnum hs (abs_nonneg _) (by positivity)
  have hden2 : S ^ 2 * (S / 2) ≤ S ^ 2 * (S + (η + lam)) :=
    mul_le_mul_of_nonneg_left hden (by positivity)
  calc |S * η - F0 * (η + lam)| * |η + lam| / (S ^ 2 * (S + (η + lam)))
      ≤ (S + 2 * F0) * x * (2 * x) / (S ^ 2 * (S / 2)) :=
        div_le_div₀ (by positivity) hnum2 (by positivity) hden2
    _ = 4 * (S + 2 * F0) / S ^ 3 * x ^ 2 := by field_simp; ring

/-- What the equations add to the linear part. -/
noncomputable def compRem (a bH m Rs F0 F' : ℝ) (F : ℝ → ℝ) (X : EuclideanSpace ℝ (Fin 3)) :
    EuclideanSpace ℝ (Fin 3) :=
  toLp 2 ![a * ((F0 + X 1) / ((F0 + X 1) + (m * Rs + X 2)) - F0 / (F0 + m * Rs)
      - m * Rs / (F0 + m * Rs) ^ 2 * X 1 - -F0 / (F0 + m * Rs) ^ 2 * X 2),
    bH * (F (Rs + X 0) - F0 - F' * X 0), 0]

theorem compRem_bound {a bH m Rs F0 F' CF r0 : ℝ} {F : ℝ → ℝ} (hS : 0 < F0 + m * Rs) (hF0 : 0 ≤ F0)
    (hCF : 0 ≤ CF) (hF2 : ∀ s, |s| ≤ r0 → |F (Rs + s) - F0 - F' * s| ≤ CF * s ^ 2)
    (X : EuclideanSpace ℝ (Fin 3)) (hX : ‖X‖ ≤ min r0 ((F0 + m * Rs) / 4)) :
    ‖compRem a bH m Rs F0 F' F X‖
      ≤ (|a| * (4 * (F0 + m * Rs + 2 * F0) / (F0 + m * Rs) ^ 3) + |bH| * CF) * ‖X‖ ^ 2 := by
  have hX1 : ‖X‖ ≤ r0 := le_trans hX (min_le_left _ _)
  have hX2 : ‖X‖ ≤ (F0 + m * Rs) / 4 := le_trans hX (min_le_right _ _)
  have h := norm_le_sum (compRem a bH m Rs F0 F' F X)
  have e0 : compRem a bH m Rs F0 F' F X 0 = a * ((F0 + X 1) / ((F0 + X 1) + (m * Rs + X 2))
      - F0 / (F0 + m * Rs) - m * Rs / (F0 + m * Rs) ^ 2 * X 1 - -F0 / (F0 + m * Rs) ^ 2 * X 2) := by
    simp [compRem]
  have e1 : compRem a bH m Rs F0 F' F X 1 = bH * (F (Rs + X 0) - F0 - F' * X 0) := by simp [compRem]
  have e2 : compRem a bH m Rs F0 F' F X 2 = 0 := by simp [compRem]
  rw [e0, e1, e2, abs_zero, abs_mul, abs_mul] at h
  have q := quotient_remainder (F0 := F0) (Ls := m * Rs) hS hF0 (abs_apply_le X 1) (abs_apply_le X 2) hX2
  have f := hF2 (X 0) (le_trans (abs_apply_le X 0) hX1)
  have a0 : X 0 ^ 2 ≤ ‖X‖ ^ 2 := by
    have := abs_apply_le X 0
    rw [← sq_abs (X 0)]; exact pow_le_pow_left₀ (abs_nonneg _) this 2
  have f' : |F (Rs + X 0) - F0 - F' * X 0| ≤ CF * ‖X‖ ^ 2 := le_trans f (mul_le_mul_of_nonneg_left a0 hCF)
  have c0 := mul_le_mul_of_nonneg_left q (abs_nonneg a)
  have c1 := mul_le_mul_of_nonneg_left f' (abs_nonneg bH)
  linarith

/-- A solution of the equations in deviations, as a curve in space. -/
theorem hasDerivAt_comp {a bH bL m Rs F0 F' t : ℝ} {F ρ η lam : ℝ → ℝ} (hQ : F0 / (F0 + m * Rs) = Rs)
    (h1 : HasDerivAt ρ (a * ((F0 + η t) / ((F0 + η t) + (m * Rs + lam t)) - (Rs + ρ t))) t)
    (h2 : HasDerivAt η (bH * (F (Rs + ρ t) - (F0 + η t))) t)
    (h3 : HasDerivAt lam (bL * (m * (Rs + ρ t) - (m * Rs + lam t))) t) :
    HasDerivAt (fun t => Instability.vec (ρ t) (η t) (lam t))
      (Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (compJac a bH bL m Rs F0 F')
          (Instability.vec (ρ t) (η t) (lam t))
        + compRem a bH m Rs F0 F' F (Instability.vec (ρ t) (η t) (lam t))) t := by
  have hpi : HasDerivAt (fun s => ![ρ s, η s, lam s])
      ![a * ((F0 + η t) / ((F0 + η t) + (m * Rs + lam t)) - (Rs + ρ t)),
        bH * (F (Rs + ρ t) - (F0 + η t)), bL * (m * (Rs + ρ t) - (m * Rs + lam t))] t := by
    rw [hasDerivAt_pi]
    intro i
    fin_cases i
    · simpa using h1
    · simpa using h2
    · simpa using h3
  have hcomp := (PiLp.continuousLinearEquiv 2 ℝ (fun _ : Fin 3 => ℝ)).symm.hasFDerivAt.comp_hasDerivAt
    t hpi
  have hcomp' : HasDerivAt (fun t => Instability.vec (ρ t) (η t) (lam t))
      (toLp 2 ![a * ((F0 + η t) / ((F0 + η t) + (m * Rs + lam t)) - (Rs + ρ t)),
        bH * (F (Rs + ρ t) - (F0 + η t)), bL * (m * (Rs + ρ t) - (m * Rs + lam t))]) t := hcomp
  refine hcomp'.congr_deriv (Eq.symm ?_)
  have ev0 : Instability.vec (ρ t) (η t) (lam t) 0 = ρ t := by simp [Instability.vec]
  have ev1 : Instability.vec (ρ t) (η t) (lam t) 1 = η t := by simp [Instability.vec]
  have ev2 : Instability.vec (ρ t) (η t) (lam t) 2 = lam t := by simp [Instability.vec]
  have eJ : Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (compJac a bH bL m Rs F0 F')
      (Instability.vec (ρ t) (η t) (lam t))
      = toLp 2 (compJac a bH bL m Rs F0 F' *ᵥ ![ρ t, η t, lam t]) := Matrix.toEuclideanCLM_toLp _ _
  have k0 : a * ((F0 + η t) / ((F0 + η t) + (m * Rs + lam t)) - (Rs + ρ t))
      = -a * ρ t + a * (m * Rs / (F0 + m * Rs) ^ 2) * η t + a * (-F0 / (F0 + m * Rs) ^ 2) * lam t
        + a * ((F0 + η t) / ((F0 + η t) + (m * Rs + lam t)) - F0 / (F0 + m * Rs)
          - m * Rs / (F0 + m * Rs) ^ 2 * η t - -F0 / (F0 + m * Rs) ^ 2 * lam t) := by
    rw [hQ]; ring
  rw [eJ]
  unfold compRem
  rw [ev0, ev1, ev2, ← toLp_add]
  congr 1
  funext i
  fin_cases i
  · simp [compJac]
    linarith [k0]
  · simp [compJac]
    ring
  · simp [compJac]
    ring

/-- The relations at a resting point: with `S = F0 + m R*` and `R* = F0 / S`, the two partial derivatives of
the quotient give `P = (1 - R*) R* F' / F0` and `1 - R*`. -/
theorem rest_relations {m Rs F0 F' : ℝ} (hRs : 0 < Rs) (hF0 : 0 < F0) (hS : 0 < F0 + m * Rs)
    (hQ : F0 / (F0 + m * Rs) = Rs) :
    m * Rs / (F0 + m * Rs) ^ 2 * F' = (1 - Rs) * Rs * F' / F0 ∧
      -F0 / (F0 + m * Rs) ^ 2 * m = -(1 - Rs) := by
  have h1 : F0 = Rs * (F0 + m * Rs) := by rwa [div_eq_iff hS.ne'] at hQ
  have hSeq : F0 + m * Rs = F0 / Rs := by rw [eq_div_iff hRs.ne']; linarith
  have hrest : m * Rs ^ 2 = F0 * (1 - Rs) := by linarith
  rw [hSeq]
  constructor
  · field_simp
    linear_combination (F') * hrest
  · field_simp
    linear_combination (-1 : ℝ) * hrest

/-! ### From curves in space back to coordinates -/

theorem coords_stable {J : EuclideanSpace ℝ (Fin 3) →L[ℝ] EuclideanSpace ℝ (Fin 3)}
    {g : EuclideanSpace ℝ (Fin 3) → EuclideanSpace ℝ (Fin 3)}
    {Sol : (ℝ → ℝ) → (ℝ → ℝ) → (ℝ → ℝ) → Prop}
    (hSol : ∀ ρ η lam, Sol ρ η lam → ∀ t, 0 ≤ t →
      HasDerivAt (fun t => Instability.vec (ρ t) (η t) (lam t))
        (J (Instability.vec (ρ t) (η t) (lam t)) + g (Instability.vec (ρ t) (η t) (lam t))) t)
    (H : ∃ δ0 A μ : ℝ, 0 < δ0 ∧ 0 ≤ A ∧ 0 < μ ∧
      ∀ X : ℝ → EuclideanSpace ℝ (Fin 3), ‖X 0‖ < δ0 →
        (∀ t, 0 ≤ t → HasDerivAt X (J (X t) + g (X t)) t) →
        ∀ t, 0 ≤ t → ‖X t‖ ^ 2 ≤ A * ‖X 0‖ ^ 2 * Real.exp (-(μ * t))) :
    ∃ δ0 A μ : ℝ, 0 < δ0 ∧ 0 ≤ A ∧ 0 < μ ∧
      ∀ ρ η lam : ℝ → ℝ, |ρ 0| < δ0 → |η 0| < δ0 → |lam 0| < δ0 → Sol ρ η lam →
        ∀ t, 0 ≤ t → ρ t ^ 2 + η t ^ 2 + lam t ^ 2
          ≤ A * (ρ 0 ^ 2 + η 0 ^ 2 + lam 0 ^ 2) * Real.exp (-(μ * t)) := by
  obtain ⟨δ0, A, μ, hδ0, hA, hμ, H⟩ := H
  refine ⟨δ0 / 3, A, μ, by positivity, hA, hμ, fun ρ η lam h1 h2 h3 hs t ht => ?_⟩
  have hstart : ‖(fun t => Instability.vec (ρ t) (η t) (lam t)) 0‖ < δ0 := by
    have hn := norm_le_sum (Instability.vec (ρ 0) (η 0) (lam 0))
    have e0 : Instability.vec (ρ 0) (η 0) (lam 0) 0 = ρ 0 := by simp [Instability.vec]
    have e1 : Instability.vec (ρ 0) (η 0) (lam 0) 1 = η 0 := by simp [Instability.vec]
    have e2 : Instability.vec (ρ 0) (η 0) (lam 0) 2 = lam 0 := by simp [Instability.vec]
    rw [e0, e1, e2] at hn
    show ‖Instability.vec (ρ 0) (η 0) (lam 0)‖ < δ0
    linarith
  have := H (fun t => Instability.vec (ρ t) (η t) (lam t)) hstart (hSol ρ η lam hs) t ht
  simpa [norm_sq_vec] using this

theorem coords_unstable {J : EuclideanSpace ℝ (Fin 3) →L[ℝ] EuclideanSpace ℝ (Fin 3)}
    {g : EuclideanSpace ℝ (Fin 3) → EuclideanSpace ℝ (Fin 3)}
    {Sol : (ℝ → ℝ) → (ℝ → ℝ) → (ℝ → ℝ) → Prop}
    (hSol : ∀ ρ η lam, Sol ρ η lam → ∀ t, 0 ≤ t →
      HasDerivAt (fun t => Instability.vec (ρ t) (η t) (lam t))
        (J (Instability.vec (ρ t) (η t) (lam t)) + g (Instability.vec (ρ t) (η t) (lam t))) t)
    (H : ∃ ε : ℝ, 0 < ε ∧ ∀ δ : ℝ, 0 < δ → ∃ X0 : EuclideanSpace ℝ (Fin 3), ‖X0‖ < δ ∧
      ∀ X : ℝ → EuclideanSpace ℝ (Fin 3), X 0 = X0 →
        (∀ t, 0 ≤ t → HasDerivAt X (J (X t) + g (X t)) t) → ∃ t, 0 ≤ t ∧ ε ≤ ‖X t‖) :
    ∃ ε : ℝ, 0 < ε ∧ ∀ δ : ℝ, 0 < δ → ∃ x0 y0 z0 : ℝ, |x0| < δ ∧ |y0| < δ ∧ |z0| < δ ∧
      ∀ ρ η lam : ℝ → ℝ, ρ 0 = x0 → η 0 = y0 → lam 0 = z0 → Sol ρ η lam →
        ∃ t, 0 ≤ t ∧ (ε ≤ |ρ t| ∨ ε ≤ |η t| ∨ ε ≤ |lam t|) := by
  obtain ⟨ε, hε, H⟩ := H
  refine ⟨ε / 3, by positivity, fun δ hδ => ?_⟩
  obtain ⟨X0, hX0, HX⟩ := H δ hδ
  refine ⟨X0 0, X0 1, X0 2, lt_of_le_of_lt (abs_apply_le X0 0) hX0,
    lt_of_le_of_lt (abs_apply_le X0 1) hX0, lt_of_le_of_lt (abs_apply_le X0 2) hX0,
    fun ρ η lam h1 h2 h3 hs => ?_⟩
  have hinit : (fun t => Instability.vec (ρ t) (η t) (lam t)) 0 = X0 := by
    show Instability.vec (ρ 0) (η 0) (lam 0) = X0
    rw [h1, h2, h3]
    ext i
    fin_cases i <;> simp [Instability.vec]
  obtain ⟨t, ht, hbig⟩ := HX _ hinit (hSol ρ η lam hs)
  refine ⟨t, ht, ?_⟩
  have hn := norm_le_sum (Instability.vec (ρ t) (η t) (lam t))
  have e0 : Instability.vec (ρ t) (η t) (lam t) 0 = ρ t := by simp [Instability.vec]
  have e1' : Instability.vec (ρ t) (η t) (lam t) 1 = η t := by simp [Instability.vec]
  have e2 : Instability.vec (ρ t) (η t) (lam t) 2 = lam t := by simp [Instability.vec]
  rw [e0, e1', e2] at hn
  by_contra hcon
  simp only [not_or, not_le] at hcon
  obtain ⟨g1, g2, g3⟩ := hcon
  have h5 : ε ≤ ‖Instability.vec (ρ t) (η t) (lam t)‖ := hbig
  linarith

/-! ### Proposition 9 for the equations -/

/-- A solution of the composition equations in deviations from a resting point, from time zero on. -/
def IsDevSolution (a bH bL m Rs F0 : ℝ) (F ρ η lam : ℝ → ℝ) : Prop :=
  (∀ t, 0 ≤ t → HasDerivAt ρ (a * ((F0 + η t) / ((F0 + η t) + (m * Rs + lam t)) - (Rs + ρ t))) t) ∧
  (∀ t, 0 ≤ t → HasDerivAt η (bH * (F (Rs + ρ t) - (F0 + η t))) t) ∧
  (∀ t, 0 ≤ t → HasDerivAt lam (bL * (m * (Rs + ρ t) - (m * Rs + lam t))) t)

section Rest

variable {a bH bL m Rs F0 F' P CF r0 : ℝ} {F : ℝ → ℝ}

theorem comp_cubic_apply (hRs : 0 < Rs) (hF0 : 0 < F0) (hS : 0 < F0 + m * Rs)
    (hQ : F0 / (F0 + m * Rs) = Rs) (hP : P = (1 - Rs) * Rs * F' / F0) (X : EuclideanSpace ℝ (Fin 3)) :
    Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (compJac a bH bL m Rs F0 F')
        (Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (compJac a bH bL m Rs F0 F')
          (Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (compJac a bH bL m Rs F0 F') X))
      = -((a + bH + bL) • Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (compJac a bH bL m Rs F0 F')
            (Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (compJac a bH bL m Rs F0 F') X))
        - (a * bH * (1 - P) + a * bL * (2 - Rs) + bH * bL)
            • Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (compJac a bH bL m Rs F0 F') X
        - (a * bH * bL * (2 - Rs - P)) • X := by
  obtain ⟨e1, e2⟩ := rest_relations (F' := F') hRs hF0 hS hQ
  rw [← hP] at e1
  set J := Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (compJac a bH bL m Rs F0 F') with hJ
  have hJ3 : J * J * J = -(a + bH + bL) • (J * J)
      - (a * bH + a * bL + bH * bL - a * bH * (m * Rs / (F0 + m * Rs) ^ 2 * F')
          - a * bL * (-F0 / (F0 + m * Rs) ^ 2 * m)) • J
      - (a * bH * bL * (1 - m * Rs / (F0 + m * Rs) ^ 2 * F' - -F0 / (F0 + m * Rs) ^ 2 * m)) • 1 := by
    rw [hJ, ← map_mul, ← map_mul, compJac_cubic]
    simp only [map_sub, map_smul, map_mul, map_one]
  rw [e1, e2] at hJ3
  have := congrArg (fun L : EuclideanSpace ℝ (Fin 3) →L[ℝ] EuclideanSpace ℝ (Fin 3) => L X) hJ3
  have h' : J (J (J X)) = (-(a + bH + bL)) • J (J X)
      - (a * bH + a * bL + bH * bL - a * bH * P - a * bL * -(1 - Rs)) • J X
      - (a * bH * bL * (1 - P - -(1 - Rs))) • X := this
  rw [h']; module

/-- **Proposition 9 for the equations, stable side.** If the Routh-Hurwitz test holds for the cubic of
Proposition 9, every solution that starts near the resting point tends to it at an exponential rate. -/
theorem composition_rest_stable (ha : 0 < a) (hbH : 0 < bH) (hbL : 0 < bL) (hRs : 0 < Rs) (hF0 : 0 < F0)
    (hS : 0 < F0 + m * Rs) (hQ : F0 / (F0 + m * Rs) = Rs) (hP : P = (1 - Rs) * Rs * F' / F0)
    (hCF : 0 ≤ CF) (hr0 : 0 < r0) (hF2 : ∀ s, |s| ≤ r0 → |F (Rs + s) - F0 - F' * s| ≤ CF * s ^ 2)
    (h0 : 0 < a * bH * bL * (2 - Rs - P))
    (hRH : a * bH * bL * (2 - Rs - P)
      < (a + bH + bL) * (a * bH * (1 - P) + a * bL * (2 - Rs) + bH * bL)) :
    ∃ δ0 A μ : ℝ, 0 < δ0 ∧ 0 ≤ A ∧ 0 < μ ∧
      ∀ ρ η lam : ℝ → ℝ, |ρ 0| < δ0 → |η 0| < δ0 → |lam 0| < δ0 →
        IsDevSolution a bH bL m Rs F0 F ρ η lam →
        ∀ t, 0 ≤ t → ρ t ^ 2 + η t ^ 2 + lam t ^ 2
          ≤ A * (ρ 0 ^ 2 + η 0 ^ 2 + lam 0 ^ 2) * Real.exp (-(μ * t)) := by
  apply coords_stable (J := Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (compJac a bH bL m Rs F0 F'))
    (g := compRem a bH m Rs F0 F' F)
    (fun ρ η lam hs t ht => hasDerivAt_comp hQ (hs.1 t ht) (hs.2.1 t ht) (hs.2.2 t ht))
  exact stable_of_cubic _ (comp_cubic_apply hRs hF0 hS hQ hP) (by positivity) h0 hRH
    (compRem a bH m Rs F0 F' F) (by positivity) (lt_min hr0 (by positivity))
    (fun X hX => compRem_bound hS hF0.le hCF hF2 X hX)

theorem comp_cyclic (ha : 0 < a) (hbH : 0 < bH) (hF0 : 0 < F0) (hS : 0 < F0 + m * Rs) (hF' : F' ≠ 0)
    (τ Δ : ℝ) :
    Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (compJac a bH bL m Rs F0 F')
        (Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (compJac a bH bL m Rs F0 F') (Instability.vec 0 0 1))
      - τ • Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (compJac a bH bL m Rs F0 F') (Instability.vec 0 0 1)
      + Δ • Instability.vec 0 0 1 ≠ 0 := by
  intro hzero
  have h1 := congrArg (fun v : EuclideanSpace ℝ (Fin 3) => v 1) hzero
  simp [Instability.vec, Matrix.toEuclideanCLM_toLp, compJac, dotProduct, Fin.sum_univ_three] at h1
  have hne : F0 + m * Rs ≠ 0 := hS.ne'
  rcases h1 with h | h
  · rcases h with h | h
    · linarith
    · exact hF' h
  · rcases h with h | h
    · linarith
    · rcases h with h | h
      · linarith
      · exact hne h

/-- **Proposition 9 for the equations, unstable side with `c₀ > 0`.** If `c₀ > 0` and `c₂ c₁ < c₀`, there are
solutions that start arbitrarily near the resting point and move a fixed distance away. -/
theorem composition_unstable (ha : 0 < a) (hbH : 0 < bH) (hbL : 0 < bL) (hRs : 0 < Rs) (hF0 : 0 < F0)
    (hS : 0 < F0 + m * Rs) (hQ : F0 / (F0 + m * Rs) = Rs) (hP : P = (1 - Rs) * Rs * F' / F0)
    (hCF : 0 ≤ CF) (hr0 : 0 < r0) (hF2 : ∀ s, |s| ≤ r0 → |F (Rs + s) - F0 - F' * s| ≤ CF * s ^ 2)
    (hF' : F' ≠ 0) (h0 : 0 < a * bH * bL * (2 - Rs - P))
    (hRH : (a + bH + bL) * (a * bH * (1 - P) + a * bL * (2 - Rs) + bH * bL)
      < a * bH * bL * (2 - Rs - P)) :
    ∃ ε : ℝ, 0 < ε ∧ ∀ δ : ℝ, 0 < δ → ∃ x0 y0 z0 : ℝ, |x0| < δ ∧ |y0| < δ ∧ |z0| < δ ∧
      ∀ ρ η lam : ℝ → ℝ, ρ 0 = x0 → η 0 = y0 → lam 0 = z0 →
        IsDevSolution a bH bL m Rs F0 F ρ η lam →
        ∃ t, 0 ≤ t ∧ (ε ≤ |ρ t| ∨ ε ≤ |η t| ∨ ε ≤ |lam t|) := by
  apply coords_unstable (J := Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (compJac a bH bL m Rs F0 F'))
    (g := compRem a bH m Rs F0 F' F)
    (fun ρ η lam hs t ht => hasDerivAt_comp hQ (hs.1 t ht) (hs.2.1 t ht) (hs.2.2 t ht))
  obtain ⟨ε, hε, H⟩ := unstable_of_cubic _ (comp_cubic_apply hRs hF0 hS hQ hP) h0 (Or.inr hRH)
    (compRem a bH m Rs F0 F' F) (by positivity) (lt_min hr0 (by positivity))
    (fun X hX => compRem_bound hS hF0.le hCF hF2 X hX) (Instability.vec 0 0 1)
    (comp_cyclic ha hbH hF0 hS hF')
  refine ⟨ε, hε, fun δ hδ => ?_⟩
  obtain ⟨X0, hX0, HX⟩ := H δ hδ
  refine ⟨X0, hX0, fun X h1 h2 => ?_⟩
  obtain ⟨t, ht, hbig⟩ := HX X h1 h2
  exact ⟨t, ht, hbig.le⟩

/-- **Proposition 9 (iii) for the equations.** Beyond the tipping point (`P > 2 - R*`) the resting point is
unstable at all speeds. -/
theorem composition_tipped_unstable (ha : 0 < a) (hbH : 0 < bH) (hbL : 0 < bL) (hRs : 0 < Rs)
    (hRs1 : Rs < 1) (hF0 : 0 < F0) (hS : 0 < F0 + m * Rs) (hQ : F0 / (F0 + m * Rs) = Rs)
    (hP : P = (1 - Rs) * Rs * F' / F0)
    (hCF : 0 ≤ CF) (hr0 : 0 < r0) (hF2 : ∀ s, |s| ≤ r0 → |F (Rs + s) - F0 - F' * s| ≤ CF * s ^ 2)
    (hPbig : 2 - Rs < P) :
    ∃ ε : ℝ, 0 < ε ∧ ∀ δ : ℝ, 0 < δ → ∃ x0 y0 z0 : ℝ, |x0| < δ ∧ |y0| < δ ∧ |z0| < δ ∧
      ∀ ρ η lam : ℝ → ℝ, ρ 0 = x0 → η 0 = y0 → lam 0 = z0 →
        IsDevSolution a bH bL m Rs F0 F ρ η lam →
        ∃ t, 0 ≤ t ∧ (ε ≤ |ρ t| ∨ ε ≤ |η t| ∨ ε ≤ |lam t|) := by
  have hF' : F' ≠ 0 := by
    intro h
    rw [h] at hP
    have : P = 0 := by rw [hP]; simp
    linarith
  have h0 : a * bH * bL * (2 - Rs - P) < 0 := by
    have h1 : 2 - Rs - P < 0 := by linarith
    have h2 : 0 < a * bH * bL := by positivity
    nlinarith
  apply coords_unstable (J := Matrix.toEuclideanCLM (n := Fin 3) (𝕜 := ℝ) (compJac a bH bL m Rs F0 F'))
    (g := compRem a bH m Rs F0 F' F)
    (fun ρ η lam hs t ht => hasDerivAt_comp hQ (hs.1 t ht) (hs.2.1 t ht) (hs.2.2 t ht))
  exact unstable_of_cubic_neg _ (comp_cubic_apply hRs hF0 hS hQ hP) h0
    (compRem a bH m Rs F0 F' F) (by positivity) (lt_min hr0 (by positivity))
    (fun X hX => compRem_bound hS hF0.le hCF hF2 X hX) (Instability.vec 0 0 1)
    (comp_cyclic ha hbH hF0 hS hF')

/-- **Proposition 9 (i) for the equations.** If `P ≤ 1` the working channel is stable at all speeds. -/
theorem composition_stable_all_speeds (ha : 0 < a) (hbH : 0 < bH) (hbL : 0 < bL) (hRs : 0 < Rs)
    (hRs1 : Rs < 1) (hF0 : 0 < F0) (hS : 0 < F0 + m * Rs) (hQ : F0 / (F0 + m * Rs) = Rs)
    (hP : P = (1 - Rs) * Rs * F' / F0)
    (hCF : 0 ≤ CF) (hr0 : 0 < r0) (hF2 : ∀ s, |s| ≤ r0 → |F (Rs + s) - F0 - F' * s| ≤ CF * s ^ 2)
    (hP1 : P ≤ 1) :
    ∃ δ0 A μ : ℝ, 0 < δ0 ∧ 0 ≤ A ∧ 0 < μ ∧
      ∀ ρ η lam : ℝ → ℝ, |ρ 0| < δ0 → |η 0| < δ0 → |lam 0| < δ0 →
        IsDevSolution a bH bL m Rs F0 F ρ η lam →
        ∀ t, 0 ≤ t → ρ t ^ 2 + η t ^ 2 + lam t ^ 2
          ≤ A * (ρ 0 ^ 2 + η 0 ^ 2 + lam 0 ^ 2) * Real.exp (-(μ * t)) := by
  have hu : 0 ≤ 1 - P := by linarith
  have hv : 0 < 2 - Rs := by linarith
  refine composition_rest_stable ha hbH hbL hRs hF0 hS hQ hP hCF hr0 hF2 ?_ ?_
  · have : 0 < 2 - Rs - P := by linarith
    positivity
  · have key : (a + bH + bL) * (a * bH * (1 - P) + a * bL * (2 - Rs) + bH * bL)
        - a * bH * bL * (2 - Rs - P)
        = a ^ 2 * bH * (1 - P) + a ^ 2 * bL * (2 - Rs) + 2 * (a * bH * bL) + a * bH ^ 2 * (1 - P)
          + bH ^ 2 * bL + a * bL ^ 2 * (2 - Rs) + bH * bL ^ 2 := by ring
    have pos : 0 < a ^ 2 * bH * (1 - P) + a ^ 2 * bL * (2 - Rs) + 2 * (a * bH * bL)
        + a * bH ^ 2 * (1 - P) + bH ^ 2 * bL + a * bL ^ 2 * (2 - Rs) + bH * bL ^ 2 := by positivity
    linarith

/-- **Proposition 9 (ii) for the equations: slow unwanted users tip the channel early.** If
`1 < P < 2 - R*` and the unwanted users are slow, `bL (a (2 - R*) + bH) ≤ a bH (P - 1)`, the resting point is
unstable although the tipping point has not been reached. -/
theorem composition_slow_unwanted_unstable (ha : 0 < a) (hbH : 0 < bH) (hbL : 0 < bL) (hRs : 0 < Rs)
    (hF0 : 0 < F0) (hS : 0 < F0 + m * Rs) (hQ : F0 / (F0 + m * Rs) = Rs)
    (hP : P = (1 - Rs) * Rs * F' / F0)
    (hCF : 0 ≤ CF) (hr0 : 0 < r0) (hF2 : ∀ s, |s| ≤ r0 → |F (Rs + s) - F0 - F' * s| ≤ CF * s ^ 2)
    (hP1 : 1 < P) (hP2 : P < 2 - Rs) (hslow : bL * (a * (2 - Rs) + bH) ≤ a * bH * (P - 1)) :
    ∃ ε : ℝ, 0 < ε ∧ ∀ δ : ℝ, 0 < δ → ∃ x0 y0 z0 : ℝ, |x0| < δ ∧ |y0| < δ ∧ |z0| < δ ∧
      ∀ ρ η lam : ℝ → ℝ, ρ 0 = x0 → η 0 = y0 → lam 0 = z0 →
        IsDevSolution a bH bL m Rs F0 F ρ η lam →
        ∃ t, 0 ≤ t ∧ (ε ≤ |ρ t| ∨ ε ≤ |η t| ∨ ε ≤ |lam t|) := by
  have hF' : F' ≠ 0 := by
    intro h
    rw [h] at hP
    have : P = 0 := by rw [hP]; simp
    linarith
  have h0 : 0 < a * bH * bL * (2 - Rs - P) := by
    have : 0 < 2 - Rs - P := by linarith
    positivity
  refine composition_unstable ha hbH hbL hRs hF0 hS hQ hP hCF hr0 hF2 hF' h0 ?_
  have hc1 : a * bH * (1 - P) + a * bL * (2 - Rs) + bH * bL ≤ 0 := by nlinarith
  have hc2 : 0 < a + bH + bL := by positivity
  have := mul_nonpos_of_nonneg_of_nonpos hc2.le hc1
  linarith

/-- **Proposition 9 (ii) for the equations: fast unwanted users keep the channel stable.** If `P < 2 - R*`
(the tipping point has not been reached) and the unwanted users are fast, `bL (a + bH) ≥ a bH`, the working
channel is stable. -/
theorem composition_fast_unwanted_stable (ha : 0 < a) (hbH : 0 < bH) (hbL : 0 < bL) (hRs : 0 < Rs)
    (hRs1 : Rs < 1) (hF0 : 0 < F0) (hS : 0 < F0 + m * Rs) (hQ : F0 / (F0 + m * Rs) = Rs)
    (hP : P = (1 - Rs) * Rs * F' / F0)
    (hCF : 0 ≤ CF) (hr0 : 0 < r0) (hF2 : ∀ s, |s| ≤ r0 → |F (Rs + s) - F0 - F' * s| ≤ CF * s ^ 2)
    (hP2 : P < 2 - Rs) (hfast : a * bH ≤ bL * (a + bH)) :
    ∃ δ0 A μ : ℝ, 0 < δ0 ∧ 0 ≤ A ∧ 0 < μ ∧
      ∀ ρ η lam : ℝ → ℝ, |ρ 0| < δ0 → |η 0| < δ0 → |lam 0| < δ0 →
        IsDevSolution a bH bL m Rs F0 F ρ η lam →
        ∀ t, 0 ≤ t → ρ t ^ 2 + η t ^ 2 + lam t ^ 2
          ≤ A * (ρ 0 ^ 2 + η 0 ^ 2 + lam 0 ^ 2) * Real.exp (-(μ * t)) := by
  refine composition_rest_stable ha hbH hbL hRs hF0 hS hQ hP hCF hr0 hF2 ?_ ?_
  · have : 0 < 2 - Rs - P := by linarith
    positivity
  · have key : (a + bH + bL) * (a * bH * (1 - P) + a * bL * (2 - Rs) + bH * bL)
        - a * bH * bL * (2 - Rs - P)
        = bL ^ 2 * (a * (2 - Rs) + bH) + bL * (a ^ 2 * (2 - Rs) + 2 * (a * bH) + bH ^ 2)
          - a * bH * (a + bH) * (P - 1) := by ring
    have h1 : P - 1 < 1 := by linarith
    have h2 : 0 < a * bH * (a + bH) := by positivity
    have h3 : a * bH * (a + bH) * (P - 1) < a * bH * (a + bH) := by nlinarith
    have h4 : a * bH * (a + bH) ≤ bL * (a + bH) * (a + bH) :=
      mul_le_mul_of_nonneg_right hfast (by positivity)
    have h5 : bL * (a + bH) * (a + bH) ≤ bL * (a ^ 2 * (2 - Rs) + 2 * (a * bH) + bH ^ 2) := by
      have : (a + bH) * (a + bH) ≤ a ^ 2 * (2 - Rs) + 2 * (a * bH) + bH ^ 2 := by nlinarith [sq_nonneg a]
      nlinarith
    have h6 : 0 < bL ^ 2 * (a * (2 - Rs) + bH) := by
      have : 0 < 2 - Rs := by linarith
      positivity
    linarith

end Rest

end Crowding.Composition
