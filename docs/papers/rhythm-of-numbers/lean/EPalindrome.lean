/-
The Rhythm of Numbers: palindromes, forced divisors, and coprimality of e's convergents
(Chapter 17, "A Third Look", Propositions `prop:th-palindrome` and `prop:th-num-palindrome`).

Imports `EConvergents.lean` and proves from the continued fraction recurrence alone:

- `q_three_step`, `p_three_step`: the 3-step recurrence X_{k+2} = (4k + 10) X_{k+1} + X_k for
  q_{3k+1} and p_{3k+1}.
- `q_palindrome`: for every odd M ≥ 3 and 0 ≤ k ≤ M - 3, q_{3(M-3-k)+1} ≡ q_{3k+1} (mod M),
  together with the boundary values q_{3(M-2)+1} ≡ 1 (mod M) and q_{3(M-1)+1} ≡ -1 (mod M).
- `q_zero_pair`: for every odd prime ℓ and 0 ≤ k ≤ ℓ - 3, ℓ ∣ q_{3k+1} ↔ ℓ ∣ q_{3(ℓ-3-k)+1}.
- `q_coprime_30`: gcd(q_{3k+1}, 30) = 1 for all k ≥ 0.
- `p_zero_palindrome`, `p_one_palindrome`: for every M ≥ 2 (even or odd) and 0 ≤ k ≤ M - 2,
  p_{3(M-2-k)} ≡ p_{3k} (mod M); and for every M ≥ 3 and 0 ≤ k ≤ M - 3,
  p_{3(M-3-k)+1} ≡ p_{3k+1} (mod M).
- `p_dvd_two`, `p_dvd_three`: 2 ∣ p_{6j} and 3 ∣ p_{9j+1} for all j ≥ 0.
- `p_one_coprime_770`, `p_zero_coprime_105`: gcd(p_{3k+1}, 770) = 1 and gcd(p_{3k}, 105) = 1
  for all k ≥ 0.
- `p_prime_mod_18`: every prime numerator p_n with n ≥ 10 has n mod 18 ∈ {3, 4, 7, 13, 16}.
-/
import EConvergents

namespace Rhythm.E

/-! ### Three-step recurrences -/

/-- Three-step recurrence for q_{3k+1}: q_{3(k+2)+1} = (4k + 10) q_{3(k+1)+1} + q_{3k+1}. -/
theorem q_three_step (k : ℕ) :
    q (3 * (k + 2) + 1) = (4 * k + 10) * q (3 * (k + 1) + 1) + q (3 * k + 1) := by
  have h1 := q_three k
  have h2 := q_four k
  have h3 := q_two (k + 1)
  have h4 := q_three (k + 1)
  have h5 := q_four (k + 1)
  have e1 : 3 * (k + 1) = 3 * k + 3 := by ring
  have e2 : 3 * (k + 1) + 1 = 3 * k + 4 := by ring
  have e3 : 3 * (k + 2) + 1 = 3 * (k + 1) + 4 := by ring
  rw [e3, h5, h4, h3, e2, e1]
  linarith

/-- Three-step recurrence for p_{3k+1}: p_{3(k+2)+1} = (4k + 10) p_{3(k+1)+1} + p_{3k+1}. -/
theorem p_three_step (k : ℕ) :
    p (3 * (k + 2) + 1) = (4 * k + 10) * p (3 * (k + 1) + 1) + p (3 * k + 1) := by
  have h1 := p_three k
  have h2 := p_four k
  have h3 := p_two (k + 1)
  have h4 := p_three (k + 1)
  have h5 := p_four (k + 1)
  have e1 : 3 * (k + 1) = 3 * k + 3 := by ring
  have e2 : 3 * (k + 1) + 1 = 3 * k + 4 := by ring
  have e3 : 3 * (k + 2) + 1 = 3 * (k + 1) + 4 := by ring
  rw [e3, h5, h4, h3, e2, e1]
  linarith

/-! ### Palindrome of the prime-eligible denominators q_{3k+1} -/

/-- Boundary values at the top of a half-period: for odd M ≥ 3,
q_{3(M-1)+1} ≡ -1 (mod M) and q_{3(M-2)+1} ≡ 1 (mod M). -/
theorem q_palindrome_boundary {M : ℕ} (hM : Odd M) (h3 : 3 ≤ M) :
    (M : ℤ) ∣ (q (3 * (M - 1) + 1) : ℤ) + 1
      ∧ (M : ℤ) ∣ (q (3 * (M - 2) + 1) : ℤ) - 1 := by
  have hf0 := q_flip_odd hM 0
  have hf1 := q_flip_odd hM 1
  rw [zero_add] at hf0
  rw [show 1 + 3 * M = 3 * M + 1 by ring] at hf1
  simp only [q] at hf0 hf1
  have h_step1 : q (3 * M + 1) = q (3 * M) + q (3 * M - 1) := by
    have := q_four (M - 1)
    rw [show 3 * (M - 1) + 4 = 3 * M + 1 by omega,
        show 3 * (M - 1) + 3 = 3 * M by omega,
        show 3 * (M - 1) + 2 = 3 * M - 1 by omega] at this
    exact this
  have h_step2 : q (3 * M) = q (3 * M - 1) + q (3 * (M - 1) + 1) := by
    have := q_three (M - 1)
    rw [show 3 * (M - 1) + 3 = 3 * M by omega,
        show 3 * (M - 1) + 2 = 3 * M - 1 by omega] at this
    exact this
  have h_step3 : q (3 * M - 1) = 2 * M * q (3 * (M - 1) + 1) + q (3 * (M - 1)) := by
    have := q_two (M - 1)
    rw [show 3 * (M - 1) + 2 = 3 * M - 1 by omega,
        show M - 1 + 1 = M by omega] at this
    exact this
  have h_step4 : q (3 * (M - 1) + 1) = q (3 * (M - 1)) + q (3 * (M - 2) + 2) := by
    have := q_four (M - 2)
    rw [show 3 * (M - 2) + 4 = 3 * (M - 1) + 1 by omega,
        show 3 * (M - 2) + 3 = 3 * (M - 1) by omega] at this
    exact this
  have h_step5 : q (3 * (M - 1)) = q (3 * (M - 2) + 2) + q (3 * (M - 2) + 1) := by
    have := q_three (M - 2)
    rw [show 3 * (M - 2) + 3 = 3 * (M - 1) by omega] at this
    exact this
  obtain ⟨u, hu⟩ := hf0
  obtain ⟨v, hv⟩ := hf1
  have h_m1 : (M : ℤ) ∣ (q (3 * M - 1) : ℤ) :=
    ⟨v - u, by push_cast at hu hv ⊢; have : (q (3 * M + 1) : ℤ) = q (3 * M) + q (3 * M - 1) := by exact_mod_cast h_step1
               linarith⟩
  obtain ⟨w, hw⟩ := h_m1
  have h_top : (M : ℤ) ∣ (q (3 * (M - 1) + 1) : ℤ) + 1 :=
    ⟨u - w, by push_cast at hu hw ⊢; have : (q (3 * M) : ℤ) = q (3 * M - 1) + q (3 * (M - 1) + 1) := by exact_mod_cast h_step2
               linarith⟩
  have h_m3 : (M : ℤ) ∣ (q (3 * (M - 1)) : ℤ) :=
    ⟨w - 2 * q (3 * (M - 1) + 1), by
      have : (q (3 * M - 1) : ℤ) = 2 * M * q (3 * (M - 1) + 1) + q (3 * (M - 1)) := by exact_mod_cast h_step3
      linarith⟩
  have ⟨s, hs⟩ := h_top
  have ⟨t, ht⟩ := h_m3
  refine ⟨h_top, ⟨2 * t - s, ?_⟩⟩
  have e4 : (q (3 * (M - 1) + 1) : ℤ) = q (3 * (M - 1)) + q (3 * (M - 2) + 2) := by exact_mod_cast h_step4
  have e5 : (q (3 * (M - 1)) : ℤ) = q (3 * (M - 2) + 2) + q (3 * (M - 2) + 1) := by exact_mod_cast h_step5
  linarith

/-- Proposition (Palindrome of q_{3k+1}): for every odd M ≥ 3 and 0 ≤ k ≤ M - 3,
q_{3(M-3-k)+1} ≡ q_{3k+1} (mod M). -/
theorem q_palindrome {M : ℕ} (hM : Odd M) (h3 : 3 ≤ M) :
    ∀ k ≤ M - 3, q (3 * (M - 3 - k) + 1) ≡ q (3 * k + 1) [MOD M] := by
  obtain ⟨h_top, h_sec⟩ := q_palindrome_boundary hM h3
  have key : ∀ k, k ≤ M - 3 →
      ((M : ℤ) ∣ (q (3 * (M - 3 - k) + 1) : ℤ) - q (3 * k + 1)) ∧
      (k + 1 ≤ M - 3 → (M : ℤ) ∣ (q (3 * (M - 3 - (k + 1)) + 1) : ℤ) - q (3 * (k + 1) + 1)) := by
    intro k
    induction k with
    | zero =>
      intro _
      have h0 : (M : ℤ) ∣ (q (3 * (M - 3) + 1) : ℤ) - q 1 := by
        have hr := q_three_step (M - 3)
        rw [show M - 3 + 2 = M - 1 by omega, show M - 3 + 1 = M - 2 by omega] at hr
        have hrz : (q (3 * (M - 1) + 1) : ℤ) = (4 * (M - 3 : ℕ) + 10) * q (3 * (M - 2) + 1) + q (3 * (M - 3) + 1) := by
          exact_mod_cast hr
        have hM3 : ((M - 3 : ℕ) : ℤ) = (M : ℤ) - 3 := by omega
        rw [hM3] at hrz
        obtain ⟨s, hs⟩ := h_top
        obtain ⟨t, ht⟩ := h_sec
        refine ⟨s + 2 * t - 4 * q (3 * (M - 2) + 1), ?_⟩
        simp only [q]; push_cast; linarith
      refine ⟨by simpa using h0, fun h4 => ?_⟩
      have hr := q_three_step (M - 4)
      rw [show M - 4 + 2 = M - 2 by omega, show M - 4 + 1 = M - 3 by omega] at hr
      have hrz : (q (3 * (M - 2) + 1) : ℤ) = (4 * (M - 4 : ℕ) + 10) * q (3 * (M - 3) + 1) + q (3 * (M - 4) + 1) := by
        exact_mod_cast hr
      have hM4 : ((M - 4 : ℕ) : ℤ) = (M : ℤ) - 4 := by omega
      rw [hM4] at hrz
      obtain ⟨t, ht⟩ := h_sec
      obtain ⟨r, hr0⟩ := h0
      have hq1 : (q 1 : ℤ) = 1 := by decide
      have hq4 : (q 4 : ℤ) = 7 := by decide
      rw [show M - 3 - 1 = M - 4 by omega, show 3 * 1 + 1 = 4 by norm_num, hq4]
      rw [hq1] at hr0
      refine ⟨t + 6 * r - 4 * q (3 * (M - 3) + 1), ?_⟩
      linarith
    | succ k ih =>
      intro hk1
      have ⟨ih0, ih1⟩ := ih (by omega)
      refine ⟨ih1 hk1, fun hk2 => ?_⟩
      have ih1' := ih1 hk1
      set j := M - 3 - (k + 2)
      have hj1 : j + 1 = M - 3 - (k + 1) := by omega
      have hj2 : j + 2 = M - 3 - k := by omega
      have hr_j := q_three_step j
      rw [hj1, hj2] at hr_j
      have hr_k := q_three_step k
      have hr_jz : (q (3 * (M - 3 - k) + 1) : ℤ)
          = (4 * (j : ℤ) + 10) * q (3 * (M - 3 - (k + 1)) + 1) + q (3 * j + 1) := by
        exact_mod_cast hr_j
      have hr_kz : (q (3 * (k + 2) + 1) : ℤ)
          = (4 * (k : ℤ) + 10) * q (3 * (k + 1) + 1) + q (3 * k + 1) := by
        exact_mod_cast hr_k
      have hjz : (j : ℤ) = (M : ℤ) - 3 - (k + 2) := by omega
      obtain ⟨u, hu⟩ := ih0
      obtain ⟨v, hv⟩ := ih1'
      refine ⟨u + (4 * (k : ℤ) + 10) * v - 4 * q (3 * (M - 3 - (k + 1)) + 1), ?_⟩
      rw [hjz] at hr_jz
      linear_combination hu + (4 * (k : ℤ) + 10) * hv - hr_jz - hr_kz
  intro k hk
  rw [← Int.natCast_modEq_iff, Int.modEq_iff_dvd]
  obtain ⟨u, hu⟩ := (key k hk).1
  exact ⟨-u, by linarith⟩

/-- Pairing of zeros modulo an odd prime ℓ: ℓ ∣ q_{3k+1} ↔ ℓ ∣ q_{3(ℓ-3-k)+1}. -/
theorem q_zero_pair {l : ℕ} (hl : l.Prime) (hodd : l ≠ 2) {k : ℕ} (hk : k ≤ l - 3) :
    l ∣ q (3 * k + 1) ↔ l ∣ q (3 * (l - 3 - k) + 1) := by
  have hl3 : 3 ≤ l := by have := hl.two_le; omega
  have hlo : Odd l := hl.odd_of_ne_two hodd
  have hp := q_palindrome hlo hl3 k hk
  rw [← Nat.modEq_zero_iff_dvd, ← Nat.modEq_zero_iff_dvd]
  exact ⟨fun h => hp.trans h, fun h => hp.symm.trans h⟩

/-! ### Coprimality of q_{3k+1} with 30 -/

theorem q_not_dvd_two (k : ℕ) : ¬ 2 ∣ q (3 * k + 1) := by
  have hper : q (3 * k + 1) ≡ q (3 * (k % 2) + 1) [MOD 2] := by
    have := (q_period_two.mul (k / 2)) (3 * (k % 2) + 1)
    rwa [show 3 * (k % 2) + 1 + k / 2 * 6 = 3 * k + 1 by omega] at this
  rw [← Nat.modEq_zero_iff_dvd]
  intro h
  have h0 := hper.symm.trans h
  have hk : k % 2 < 2 := Nat.mod_lt _ (by norm_num)
  interval_cases (k % 2) <;> exact absurd h0 (by decide)

theorem q_not_dvd_three (k : ℕ) : ¬ 3 ∣ q (3 * k + 1) := by
  have hper : q (3 * k + 1) ≡ q (3 * (k % 6) + 1) [MOD 3] := by
    have := ((q_period_all 3).mul (k / 6)) (3 * (k % 6) + 1)
    rwa [show 3 * (k % 6) + 1 + k / 6 * (6 * 3) = 3 * k + 1 by omega] at this
  rw [← Nat.modEq_zero_iff_dvd]
  intro h
  have h0 := hper.symm.trans h
  have hk : k % 6 < 6 := Nat.mod_lt _ (by norm_num)
  interval_cases (k % 6) <;> exact absurd h0 (by decide)

theorem q_not_dvd_five (k : ℕ) : ¬ 5 ∣ q (3 * k + 1) := by
  have hper : q (3 * k + 1) ≡ q (3 * (k % 10) + 1) [MOD 5] := by
    have := ((q_period_all 5).mul (k / 10)) (3 * (k % 10) + 1)
    rwa [show 3 * (k % 10) + 1 + k / 10 * (6 * 5) = 3 * k + 1 by omega] at this
  rw [← Nat.modEq_zero_iff_dvd]
  intro h
  have h0 := hper.symm.trans h
  have hk : k % 10 < 10 := Nat.mod_lt _ (by norm_num)
  interval_cases (k % 10) <;> exact absurd h0 (by decide)

/-- Every prime-eligible denominator q_{3k+1} is coprime to 30 = 2 · 3 · 5. -/
theorem q_coprime_30 (k : ℕ) : Nat.Coprime (q (3 * k + 1)) 30 := by
  have h2 : Nat.Coprime (q (3 * k + 1)) 2 :=
    (Nat.Prime.coprime_iff_not_dvd Nat.prime_two).mpr (q_not_dvd_two k) |>.symm
  have h3 : Nat.Coprime (q (3 * k + 1)) 3 :=
    (Nat.Prime.coprime_iff_not_dvd Nat.prime_three).mpr (q_not_dvd_three k) |>.symm
  have h5 : Nat.Coprime (q (3 * k + 1)) 5 :=
    (Nat.Prime.coprime_iff_not_dvd Nat.prime_five).mpr (q_not_dvd_five k) |>.symm
  rw [show (30 : ℕ) = 2 * 3 * 5 by norm_num]
  exact (h2.mul_right h3).mul_right h5

/-! ### Palindromes of the numerators p_{3k} and p_{3k+1} (for every M, even or odd) -/

/-- Forward identities linking (p_{3k}, p_{3k+1}) to (p_{3(k+1)}, p_{3(k+1)+1}). -/
theorem p_block_step (k : ℕ) :
    p (3 * (k + 1)) = (2 * k + 3) * p (3 * k + 1) + p (3 * k)
      ∧ p (3 * (k + 1) + 1) + p (3 * k + 1) = 2 * p (3 * (k + 1)) := by
  have h2 := p_two k
  have h3 := p_three k
  have h4 := p_four k
  have e1 : 3 * (k + 1) = 3 * k + 3 := by ring
  have e2 : 3 * (k + 1) + 1 = 3 * k + 4 := by ring
  rw [e2, e1]
  constructor <;> linarith

/-- Joint palindrome induction for both p_{3k} and p_{3k+1} modulo any M ≥ 2. -/
theorem p_palindrome_pair {M : ℕ} (h2 : 2 ≤ M) :
    ∀ k ≤ M - 2,
      ((M : ℤ) ∣ (p (3 * (M - 2 - k)) : ℤ) - p (3 * k))
      ∧ ((M : ℤ) ∣ (p (3 * (M - 2 - k) + 1) : ℤ) - (2 * (p (3 * k) : ℤ) - p (3 * k + 1))) := by
  intro k
  induction k with
  | zero =>
    intro _
    have hs0 := p_shift M 0
    have hs1 := p_shift M 1
    rw [zero_add] at hs0
    rw [show 1 + 3 * M = 3 * M + 1 by ring] at hs1
    simp only [p] at hs0 hs1
    have h_step1 : p (3 * M + 1) = p (3 * M) + p (3 * M - 1) := by
      have := p_four (M - 1)
      rw [show 3 * (M - 1) + 4 = 3 * M + 1 by omega,
          show 3 * (M - 1) + 3 = 3 * M by omega,
          show 3 * (M - 1) + 2 = 3 * M - 1 by omega] at this
      exact this
    have h_step2 : p (3 * M) = p (3 * M - 1) + p (3 * (M - 1) + 1) := by
      have := p_three (M - 1)
      rw [show 3 * (M - 1) + 3 = 3 * M by omega,
          show 3 * (M - 1) + 2 = 3 * M - 1 by omega] at this
      exact this
    have h_step3 : p (3 * M - 1) = 2 * M * p (3 * (M - 1) + 1) + p (3 * (M - 1)) := by
      have := p_two (M - 1)
      rw [show 3 * (M - 1) + 2 = 3 * M - 1 by omega,
          show M - 1 + 1 = M by omega] at this
      exact this
    have h_step4 : p (3 * (M - 1) + 1) = p (3 * (M - 1)) + p (3 * (M - 2) + 2) := by
      have := p_four (M - 2)
      rw [show 3 * (M - 2) + 4 = 3 * (M - 1) + 1 by omega,
          show 3 * (M - 2) + 3 = 3 * (M - 1) by omega] at this
      exact this
    have h_step5 : p (3 * (M - 1)) = p (3 * (M - 2) + 2) + p (3 * (M - 2) + 1) := by
      have := p_three (M - 2)
      rw [show 3 * (M - 2) + 3 = 3 * (M - 1) by omega] at this
      exact this
    have h_step6 : p (3 * (M - 2) + 2) = 2 * (M - 1) * p (3 * (M - 2) + 1) + p (3 * (M - 2)) := by
      have := p_two (M - 2)
      rw [show M - 2 + 1 = M - 1 by omega] at this
      exact this
    obtain ⟨u, hu⟩ := hs0
    obtain ⟨v, hv⟩ := hs1
    have e1 : (p (3 * M + 1) : ℤ) = p (3 * M) + p (3 * M - 1) := by exact_mod_cast h_step1
    have e2 : (p (3 * M) : ℤ) = p (3 * M - 1) + p (3 * (M - 1) + 1) := by exact_mod_cast h_step2
    have e3 : (p (3 * M - 1) : ℤ) = 2 * M * p (3 * (M - 1) + 1) + p (3 * (M - 1)) := by exact_mod_cast h_step3
    have e4 : (p (3 * (M - 1) + 1) : ℤ) = p (3 * (M - 1)) + p (3 * (M - 2) + 2) := by exact_mod_cast h_step4
    have e5 : (p (3 * (M - 1)) : ℤ) = p (3 * (M - 2) + 2) + p (3 * (M - 2) + 1) := by exact_mod_cast h_step5
    have e6 : (p (3 * (M - 2) + 2) : ℤ) = 2 * ((M - 1 : ℕ) : ℤ) * p (3 * (M - 2) + 1) + p (3 * (M - 2)) := by
      exact_mod_cast h_step6
    have hM1 : ((M - 1 : ℕ) : ℤ) = (M : ℤ) - 1 := by omega
    rw [hM1] at e6
    push_cast at hu hv
    have h_p5 : (M : ℤ) ∣ (p (3 * (M - 2) + 1) : ℤ) - 1 :=
      ⟨3 * v - 4 * u - 4 * p (3 * (M - 1) + 1), by linarith⟩
    have ⟨w, hw⟩ := h_p5
    have h_p6 : (M : ℤ) ∣ (p (3 * (M - 2)) : ℤ) - 2 :=
      ⟨3 * u - 2 * v + 2 * p (3 * (M - 1) + 1) + 2 * w - 2 * p (3 * (M - 2) + 1), by linarith⟩
    simpa [p] using And.intro h_p6 h_p5
  | succ k ih =>
    intro hk1
    obtain ⟨ih0, ih1⟩ := ih (by omega)
    set j := M - 2 - (k + 1)
    have hj1 : j + 1 = M - 2 - k := by omega
    have hb_j := p_block_step j
    rw [hj1] at hb_j
    have hb_k := p_block_step k
    have e_j1 : (p (3 * (M - 2 - k)) : ℤ) = (2 * (j : ℤ) + 3) * p (3 * j + 1) + p (3 * j) := by
      exact_mod_cast hb_j.1
    have e_j2 : (p (3 * (M - 2 - k) + 1) : ℤ) + p (3 * j + 1) = 2 * p (3 * (M - 2 - k)) := by
      exact_mod_cast hb_j.2
    have e_k1 : (p (3 * (k + 1)) : ℤ) = (2 * (k : ℤ) + 3) * p (3 * k + 1) + p (3 * k) := by
      exact_mod_cast hb_k.1
    have e_k2 : (p (3 * (k + 1) + 1) : ℤ) + p (3 * k + 1) = 2 * p (3 * (k + 1)) := by
      exact_mod_cast hb_k.2
    have hjz : (j : ℤ) = (M : ℤ) - 2 - (k + 1) := by omega
    obtain ⟨u, hu⟩ := ih0
    obtain ⟨v, hv⟩ := ih1
    have h_one : (M : ℤ) ∣ (p (3 * j + 1) : ℤ) - p (3 * k + 1) :=
      ⟨2 * u - v, by linarith⟩
    obtain ⟨w, hw⟩ := h_one
    have h_zero : (M : ℤ) ∣ (p (3 * j) : ℤ) - p (3 * (k + 1)) :=
      ⟨u + (2 * (k : ℤ) + 3) * w - 2 * p (3 * j + 1), by
        rw [hjz] at e_j1
        linear_combination hu + (2 * (k : ℤ) + 3) * hw - e_j1 - e_k1⟩
    refine ⟨h_zero, ?_⟩
    exact ⟨w, by linarith⟩

/-- Palindrome of p_{3k}: for every M ≥ 2 (even or odd) and 0 ≤ k ≤ M - 2,
p_{3(M-2-k)} ≡ p_{3k} (mod M). -/
theorem p_zero_palindrome {M : ℕ} (h2 : 2 ≤ M) :
    ∀ k ≤ M - 2, p (3 * (M - 2 - k)) ≡ p (3 * k) [MOD M] := by
  intro k hk
  rw [← Int.natCast_modEq_iff, Int.modEq_iff_dvd]
  obtain ⟨u, hu⟩ := (p_palindrome_pair h2 k hk).1
  exact ⟨-u, by linarith⟩

/-- Palindrome of p_{3k+1}: for every M ≥ 3 (even or odd) and 0 ≤ k ≤ M - 3,
p_{3(M-3-k)+1} ≡ p_{3k+1} (mod M). -/
theorem p_one_palindrome {M : ℕ} (h3 : 3 ≤ M) :
    ∀ k ≤ M - 3, p (3 * (M - 3 - k) + 1) ≡ p (3 * k + 1) [MOD M] := by
  intro k hk
  have hp := (p_palindrome_pair (by omega : 2 ≤ M) (k + 1) (by omega)).2
  have hb := (p_block_step k).2
  have e_b : (p (3 * (k + 1) + 1) : ℤ) + p (3 * k + 1) = 2 * p (3 * (k + 1)) := by
    exact_mod_cast hb
  rw [show M - 2 - (k + 1) = M - 3 - k by omega] at hp
  rw [← Int.natCast_modEq_iff, Int.modEq_iff_dvd]
  obtain ⟨u, hu⟩ := hp
  exact ⟨-u, by linarith⟩

/-! ### Forced divisors and coprimality of e's numerators -/

/-- 2 divides p_{6j} for all j ≥ 0. -/
theorem p_dvd_two (j : ℕ) : 2 ∣ p (6 * j) := by
  have h := ((p_period_all 2).mul j) 0
  rw [zero_add, show j * (3 * 2) = 6 * j by ring] at h
  exact Nat.modEq_zero_iff_dvd.mp (h.trans (by decide : p 0 ≡ 0 [MOD 2]))

/-- 3 divides p_{9j+1} for all j ≥ 0. -/
theorem p_dvd_three (j : ℕ) : 3 ∣ p (9 * j + 1) := by
  have h := ((p_period_all 3).mul j) 1
  rw [show 1 + j * (3 * 3) = 9 * j + 1 by ring] at h
  exact Nat.modEq_zero_iff_dvd.mp (h.trans (by decide : p 1 ≡ 0 [MOD 3]))

theorem p_one_not_dvd_two (k : ℕ) : ¬ 2 ∣ p (3 * k + 1) := by
  have hper : p (3 * k + 1) ≡ p (3 * (k % 2) + 1) [MOD 2] := by
    have := ((p_period_all 2).mul (k / 2)) (3 * (k % 2) + 1)
    rwa [show 3 * (k % 2) + 1 + k / 2 * (3 * 2) = 3 * k + 1 by omega] at this
  rw [← Nat.modEq_zero_iff_dvd]
  intro h
  have h0 := hper.symm.trans h
  have hk : k % 2 < 2 := Nat.mod_lt _ (by norm_num)
  interval_cases (k % 2) <;> exact absurd h0 (by decide)

theorem p_one_not_dvd_five (k : ℕ) : ¬ 5 ∣ p (3 * k + 1) := by
  have hper : p (3 * k + 1) ≡ p (3 * (k % 5) + 1) [MOD 5] := by
    have := ((p_period_all 5).mul (k / 5)) (3 * (k % 5) + 1)
    rwa [show 3 * (k % 5) + 1 + k / 5 * (3 * 5) = 3 * k + 1 by omega] at this
  rw [← Nat.modEq_zero_iff_dvd]
  intro h
  have h0 := hper.symm.trans h
  have hk : k % 5 < 5 := Nat.mod_lt _ (by norm_num)
  interval_cases (k % 5) <;> exact absurd h0 (by decide)

theorem p_one_not_dvd_seven (k : ℕ) : ¬ 7 ∣ p (3 * k + 1) := by
  have hper : p (3 * k + 1) ≡ p (3 * (k % 7) + 1) [MOD 7] := by
    have := ((p_period_all 7).mul (k / 7)) (3 * (k % 7) + 1)
    rwa [show 3 * (k % 7) + 1 + k / 7 * (3 * 7) = 3 * k + 1 by omega] at this
  rw [← Nat.modEq_zero_iff_dvd]
  intro h
  have h0 := hper.symm.trans h
  have hk : k % 7 < 7 := Nat.mod_lt _ (by norm_num)
  interval_cases (k % 7) <;> exact absurd h0 (by decide)

theorem p_one_not_dvd_eleven (k : ℕ) : ¬ 11 ∣ p (3 * k + 1) := by
  have hper : p (3 * k + 1) ≡ p (3 * (k % 11) + 1) [MOD 11] := by
    have := ((p_period_all 11).mul (k / 11)) (3 * (k % 11) + 1)
    rwa [show 3 * (k % 11) + 1 + k / 11 * (3 * 11) = 3 * k + 1 by omega] at this
  rw [← Nat.modEq_zero_iff_dvd]
  intro h
  have h0 := hper.symm.trans h
  have hk : k % 11 < 11 := Nat.mod_lt _ (by norm_num)
  interval_cases (k % 11) <;> exact absurd h0 (by decide)

/-- Every numerator p_{3k+1} is coprime to 770 = 2 · 5 · 7 · 11. -/
theorem p_one_coprime_770 (k : ℕ) : Nat.Coprime (p (3 * k + 1)) 770 := by
  have h2 : Nat.Coprime (p (3 * k + 1)) 2 :=
    (Nat.Prime.coprime_iff_not_dvd Nat.prime_two).mpr (p_one_not_dvd_two k) |>.symm
  have h5 : Nat.Coprime (p (3 * k + 1)) 5 :=
    (Nat.Prime.coprime_iff_not_dvd Nat.prime_five).mpr (p_one_not_dvd_five k) |>.symm
  have h7 : Nat.Coprime (p (3 * k + 1)) 7 :=
    (Nat.Prime.coprime_iff_not_dvd (by decide : Nat.Prime 7)).mpr (p_one_not_dvd_seven k) |>.symm
  have h11 : Nat.Coprime (p (3 * k + 1)) 11 :=
    (Nat.Prime.coprime_iff_not_dvd (by decide : Nat.Prime 11)).mpr (p_one_not_dvd_eleven k) |>.symm
  rw [show (770 : ℕ) = 2 * 5 * 7 * 11 by norm_num]
  exact ((h2.mul_right h5).mul_right h7).mul_right h11

theorem p_zero_not_dvd_three (k : ℕ) : ¬ 3 ∣ p (3 * k) := by
  have hper : p (3 * k) ≡ p (3 * (k % 3)) [MOD 3] := by
    have := ((p_period_all 3).mul (k / 3)) (3 * (k % 3))
    rwa [show 3 * (k % 3) + k / 3 * (3 * 3) = 3 * k by omega] at this
  rw [← Nat.modEq_zero_iff_dvd]
  intro h
  have h0 := hper.symm.trans h
  have hk : k % 3 < 3 := Nat.mod_lt _ (by norm_num)
  interval_cases (k % 3) <;> exact absurd h0 (by decide)

theorem p_zero_not_dvd_five (k : ℕ) : ¬ 5 ∣ p (3 * k) := by
  have hper : p (3 * k) ≡ p (3 * (k % 5)) [MOD 5] := by
    have := ((p_period_all 5).mul (k / 5)) (3 * (k % 5))
    rwa [show 3 * (k % 5) + k / 5 * (3 * 5) = 3 * k by omega] at this
  rw [← Nat.modEq_zero_iff_dvd]
  intro h
  have h0 := hper.symm.trans h
  have hk : k % 5 < 5 := Nat.mod_lt _ (by norm_num)
  interval_cases (k % 5) <;> exact absurd h0 (by decide)

theorem p_zero_not_dvd_seven (k : ℕ) : ¬ 7 ∣ p (3 * k) := by
  have hper : p (3 * k) ≡ p (3 * (k % 7)) [MOD 7] := by
    have := ((p_period_all 7).mul (k / 7)) (3 * (k % 7))
    rwa [show 3 * (k % 7) + k / 7 * (3 * 7) = 3 * k by omega] at this
  rw [← Nat.modEq_zero_iff_dvd]
  intro h
  have h0 := hper.symm.trans h
  have hk : k % 7 < 7 := Nat.mod_lt _ (by norm_num)
  interval_cases (k % 7) <;> exact absurd h0 (by decide)

/-- Every numerator p_{3k} is coprime to 105 = 3 · 5 · 7. -/
theorem p_zero_coprime_105 (k : ℕ) : Nat.Coprime (p (3 * k)) 105 := by
  have h3 : Nat.Coprime (p (3 * k)) 3 :=
    (Nat.Prime.coprime_iff_not_dvd Nat.prime_three).mpr (p_zero_not_dvd_three k) |>.symm
  have h5 : Nat.Coprime (p (3 * k)) 5 :=
    (Nat.Prime.coprime_iff_not_dvd Nat.prime_five).mpr (p_zero_not_dvd_five k) |>.symm
  have h7 : Nat.Coprime (p (3 * k)) 7 :=
    (Nat.Prime.coprime_iff_not_dvd (by decide : Nat.Prime 7)).mpr (p_zero_not_dvd_seven k) |>.symm
  rw [show (105 : ℕ) = 3 * 5 * 7 by norm_num]
  exact (h3.mul_right h5).mul_right h7

/-- Prime-numerator residue class theorem: for every n ≥ 10, if p_n is prime then
n mod 18 ∈ {3, 4, 7, 9, 13, 15, 16}, eliminating 11 of the 18 residue classes modulo 18. -/
theorem p_prime_mod_18 (n : ℕ) (hn : 10 ≤ n) (hp : (p n).Prime) :
    n % 18 = 3 ∨ n % 18 = 4 ∨ n % 18 = 7 ∨ n % 18 = 9 ∨ n % 18 = 13 ∨ n % 18 = 15 ∨ n % 18 = 16 := by
  have hlt := (lt_p n).1
  have hmod3 : n % 3 ≠ 2 := by
    intro h2
    have := p_prime_only n hp h2
    omega
  have hmod6 : n % 6 ≠ 0 := by
    intro h0
    have hd : 2 ∣ p n := by
      have := p_dvd_two (n / 6)
      rwa [show 6 * (n / 6) = n by omega] at this
    exact Nat.not_prime_of_dvd_of_lt hd (by norm_num) (by omega) hp
  have hmod9 : n % 9 ≠ 1 := by
    intro h1
    have hd : 3 ∣ p n := by
      have := p_dvd_three (n / 9)
      rwa [show 9 * (n / 9) + 1 = n by omega] at this
    exact Nat.not_prime_of_dvd_of_lt hd (by norm_num) (by omega) hp
  omega

end Rhythm.E
