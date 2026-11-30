/-
The Rhythm of Numbers: the fractions of e, checked in Lean (Chapter 17 of the paper, "Question 1: the number e,
completed"; Chapter 16, "e modulo a prime").

The terms are those of Euler's expansion e = [2; 1, 2, 1, 1, 4, 1, 1, 6, …] (`a`), and `p n / q n` are the
fractions built from them by the usual rule. Everything below is proved from that rule alone.

- `q_closed_paper`, `p_closed_paper`: the closed forms of the paper, as sums of binomial coefficients times
  (n+j)!/n!. The paper takes them from Hermite and Cohn; here they are proved from the rule.
- `dvd_q_a`, `dvd_q_b`, `dvd_q_c`, `dvd_p`: the forced divisors. Every m divides q_{3m-3} and q_{3m-1}, every
  m ≥ 3 divides q_{3m-7}, and every m ≥ 2 divides p_{3m-4}.
- `q_prime_only`, `p_prime_only`: a bottom number can be prime only at step 2 or at steps one more than a
  multiple of 3; a top number at a step two more than a multiple of 3 is prime only at step 2.
- `q_flip`, `p_flip`: modulo a prime ℓ, 3ℓ steps on, the bottom numbers change sign and the top numbers come
  back. So 6ℓ is a period of the bottom numbers (`q_period`), which is the proposition of Chapter 16.
- `q_period_iff`, `p_period_iff`: for an odd prime ℓ the periods are exactly 6ℓ and 3ℓ (T is a period if and
  only if it is a multiple). `q_period_two_iff`, `p_period_two_iff`: for ℓ = 2 both are exactly 6.
- `schalm_period_odd`, `schalm_period_even`: the Period Conjecture of K. Schalm (appendix to J. Sondow, "Which
  partial sums of the Taylor series for e are convergents to e?", 2010), in full. For every odd M > 1 the bottom
  numbers modulo M have period exactly 6M, and for every even M the period divides 3M. They rest on `q_shift`:
  for every M, 3M steps on, the bottom numbers are multiplied by (-1)^M modulo M.

Earlier work: C. Elsner, "On arithmetic properties of the convergents of Euler's number", Colloq. Math. 79 (1999),
proved congruences for every third convergent from which the forced divisors follow for odd m, and that those
convergents repeat modulo an odd s after 2s of his steps (6s of ours).

That these terms are the continued fraction of e (Euler's theorem) is proved in `EulerE.lean`.
-/
import Mathlib.Tactic
import Mathlib.Data.Nat.Choose.Sum
import Mathlib.Data.Nat.Choose.Dvd
import Mathlib.Data.Int.ModEq
import Mathlib.Data.Nat.Prime.Basic

namespace Rhythm.E

open Finset

/-- The terms of e = [2; 1, 2, 1, 1, 4, 1, 1, 6, …]: a₀ = 2, a_{3k+2} = 2(k+1), and every other term is 1. -/
def a (n : ℕ) : ℕ := if n = 0 then 2 else if n % 3 = 2 then 2 * (n / 3 + 1) else 1

/-- The bottom numbers (denominators) of the fractions built from those terms. -/
def q : ℕ → ℕ
  | 0 => 1
  | 1 => 1
  | n + 2 => a (n + 2) * q (n + 1) + q n

/-- The top numbers (numerators). -/
def p : ℕ → ℕ
  | 0 => 2
  | 1 => 3
  | n + 2 => a (n + 2) * p (n + 1) + p n

theorem q_step (n : ℕ) : q (n + 2) = a (n + 2) * q (n + 1) + q n := by rw [q]
theorem p_step (n : ℕ) : p (n + 2) = a (n + 2) * p (n + 1) + p n := by rw [p]

theorem a_one (n : ℕ) : a (3 * n + 1) = 1 := by
  unfold a; simp only [show ¬ (3 * n + 1 = 0) by omega, show ¬ ((3 * n + 1) % 3 = 2) by omega, ↓reduceIte]
theorem a_two (n : ℕ) : a (3 * n + 2) = 2 * (n + 1) := by
  unfold a; simp only [show ¬ (3 * n + 2 = 0) by omega, show (3 * n + 2) % 3 = 2 by omega, ↓reduceIte]
  have : (3 * n + 2) / 3 = n := by omega
  rw [this]
theorem a_three (n : ℕ) : a (3 * n + 3) = 1 := by
  unfold a; simp only [show ¬ (3 * n + 3 = 0) by omega, show ¬ ((3 * n + 3) % 3 = 2) by omega, ↓reduceIte]

example : (List.range 8).map q = [1, 1, 3, 4, 7, 32, 39, 71] := by decide
example : (List.range 8).map p = [2, 3, 8, 11, 19, 87, 106, 193] := by decide

/-- R n j = (n+1)(n+2)⋯(n+j) = (n+j)!/n!. -/
def R (n : ℕ) : ℕ → ℤ
  | 0 => 1
  | j + 1 => (n + j + 1) * R n j

theorem R_zero (n : ℕ) : R n 0 = 1 := rfl
theorem R_succ (n j : ℕ) : R n (j + 1) = (n + j + 1) * R n j := rfl

theorem R_shift (n j : ℕ) : R n (j + 1) = (n + 1) * R (n + 1) j := by
  induction j with
  | zero => simp [R]
  | succ j ih => rw [R_succ, ih, R_succ]; push_cast; ring

/-- The two sums in the closed forms. -/
def A (s : ℤ) (n : ℕ) : ℤ := ∑ j ∈ range (n + 1), s ^ j * (n.choose j) * R n j
def B (s : ℤ) (n : ℕ) : ℤ := ∑ j ∈ range (n + 1), s ^ j * (n.choose j) * R n (j + 1)

theorem choose_step (n j : ℕ) : ((j : ℤ) + 1) * (n.choose (j + 1)) = (n - j) * (n.choose j) := by
  rcases le_or_gt j n with h | h
  · have := Nat.choose_succ_right_eq n j
    have h2 : ((n - j : ℕ) : ℤ) = (n : ℤ) - j := by push_cast [h]; ring
    rw [← h2]; exact_mod_cast (by rw [mul_comm, this, mul_comm] : (j + 1) * n.choose (j + 1) = (n - j) * n.choose j)
  · rw [Nat.choose_eq_zero_of_lt h, Nat.choose_eq_zero_of_lt (by omega)]; simp

theorem choose_down (n j : ℕ) : ((n : ℤ) + 1 - j) * ((n + 1).choose j) = (n + 1) * (n.choose j) := by
  rcases le_or_gt j (n + 1) with h | h
  · have := Nat.choose_mul_succ_eq n j
    have h2 : ((n + 1 - j : ℕ) : ℤ) = (n : ℤ) + 1 - j := by push_cast [h]; ring
    rw [← h2]; exact_mod_cast (by rw [mul_comm, ← this, mul_comm])
  · rw [Nat.choose_eq_zero_of_lt h, Nat.choose_eq_zero_of_lt (by omega)]; simp

theorem pascal_sum (s : ℤ) (n : ℕ) (g : ℕ → ℤ) :
    ∑ j ∈ range (n + 2), s ^ j * ((n + 1).choose j) * g j
      = ∑ j ∈ range (n + 1), s ^ j * (n.choose j) * g j
        + s * ∑ j ∈ range (n + 1), s ^ j * (n.choose j) * g (j + 1) := by
  rw [sum_range_succ' (fun j => s ^ j * ((n + 1).choose j : ℤ) * g j)]
  have h1 : ∀ j, s ^ (j + 1) * ((n + 1).choose (j + 1) : ℤ) * g (j + 1)
      = s * (s ^ j * (n.choose j) * g (j + 1)) + s ^ (j + 1) * (n.choose (j + 1)) * g (j + 1) := by
    intro j; rw [Nat.choose_succ_succ]; push_cast; ring
  simp only [h1, sum_add_distrib, ← mul_sum]
  have h2 := sum_range_succ' (fun j => s ^ j * (n.choose j : ℤ) * g j) (n + 1)
  have h3 := sum_range_succ (fun j => s ^ j * (n.choose j : ℤ) * g j) (n + 1)
  rw [h2] at h3
  simp only [Nat.choose_succ_self, Nat.cast_zero, mul_zero, zero_mul, add_zero] at h3
  simp only [Nat.choose_zero_right, Nat.cast_one, pow_zero, mul_one, one_mul] at h3 ⊢
  linarith

theorem tele (s : ℤ) (n N : ℕ) :
    ∑ j ∈ range N, s ^ j * (n.choose j) * R n j * (j + s * ((j : ℤ) ^ 2 + j - n ^ 2 - n))
      = -(s ^ N * N * (n.choose N) * R n N) := by
  induction N with
  | zero => simp
  | succ N ih =>
    rw [sum_range_succ, ih, R_succ]
    have hc := choose_step n N
    push_cast
    linear_combination (s ^ (N + 1) * R n N * (n + N + 1)) * hc

/-- A(n+1) = A(n) + 2 s B(n). -/
theorem A_succ (s : ℤ) (n : ℕ) : A s (n + 1) = A s n + 2 * s * B s n := by
  have h1 : ((n : ℤ) + 1) * A s (n + 1)
      = ∑ j ∈ range (n + 2), s ^ j * ((n + 1).choose j) * R n (j + 1) := by
    unfold A; rw [mul_sum]
    refine sum_congr rfl fun j _ => ?_
    rw [R_shift]; ring
  rw [pascal_sum s n (fun j => R n (j + 1))] at h1
  have h2 := tele s n (n + 1)
  rw [Nat.choose_succ_self] at h2
  simp only [Nat.cast_zero, mul_zero, zero_mul, neg_zero] at h2
  have h3 : ((n : ℤ) + 1) * A s (n + 1) = (n + 1) * (A s n + 2 * s * B s n) := by
    rw [h1]; unfold A B
    have h4 : (∑ j ∈ range (n + 1), s ^ j * (n.choose j) * R n (j + 1)
          + s * ∑ j ∈ range (n + 1), s ^ j * (n.choose j) * R n (j + 1 + 1))
        - ((n : ℤ) + 1) * (∑ j ∈ range (n + 1), s ^ j * (n.choose j) * R n j
          + 2 * s * ∑ j ∈ range (n + 1), s ^ j * (n.choose j) * R n (j + 1))
        = ∑ j ∈ range (n + 1), s ^ j * (n.choose j) * R n j
            * (j + s * ((j : ℤ) ^ 2 + j - n ^ 2 - n)) := by
      simp only [mul_add, mul_sum, ← sum_add_distrib, ← sum_sub_distrib]
      refine sum_congr rfl fun j _ => ?_
      rw [R_succ n (j + 1), R_succ n j]; push_cast; ring
    linarith
  exact mul_left_cancel₀ (by positivity) h3

/-- B(n+1) = (2n+3) A(n+1) − B(n). -/
theorem B_succ (s : ℤ) (n : ℕ) : B s (n + 1) = (2 * n + 3) * A s (n + 1) - B s n := by
  have h1 : B s (n + 1) - (2 * n + 3) * A s (n + 1)
      = ∑ j ∈ range (n + 2), -(s ^ j * (n.choose j) * R n (j + 1)) := by
    unfold A B; rw [mul_sum, ← sum_sub_distrib]
    refine sum_congr rfl fun j _ => ?_
    rw [R_shift n j, R_succ (n + 1) j]
    have := choose_down n j
    push_cast
    linear_combination (-(s ^ j) * R (n + 1) j) * this
  rw [sum_range_succ, Nat.choose_succ_self] at h1
  simp only [Nat.cast_zero, mul_zero, zero_mul, neg_zero, add_zero, sum_neg_distrib] at h1
  unfold B at h1 ⊢; linarith

/-! ### The closed forms -/

theorem q_two (n : ℕ) : q (3 * n + 2) = 2 * (n + 1) * q (3 * n + 1) + q (3 * n) := by
  rw [q_step, a_two]
theorem q_three (n : ℕ) : q (3 * n + 3) = q (3 * n + 2) + q (3 * n + 1) := by
  have := q_step (3 * n + 1); rw [a_three] at this; simpa using this
theorem q_four (n : ℕ) : q (3 * n + 4) = q (3 * n + 3) + q (3 * n + 2) := by
  have := q_step (3 * n + 2)
  rw [show 3 * n + 2 + 2 = 3 * (n + 1) + 1 by ring, a_one] at this
  rw [show 3 * n + 4 = 3 * (n + 1) + 1 by ring, this]; simp
theorem p_two (n : ℕ) : p (3 * n + 2) = 2 * (n + 1) * p (3 * n + 1) + p (3 * n) := by
  rw [p_step, a_two]
theorem p_three (n : ℕ) : p (3 * n + 3) = p (3 * n + 2) + p (3 * n + 1) := by
  have := p_step (3 * n + 1); rw [a_three] at this; simpa using this
theorem p_four (n : ℕ) : p (3 * n + 4) = p (3 * n + 3) + p (3 * n + 2) := by
  have := p_step (3 * n + 2)
  rw [show 3 * n + 2 + 2 = 3 * (n + 1) + 1 by ring, a_one] at this
  rw [show 3 * n + 4 = 3 * (n + 1) + 1 by ring, this]; simp

/-- Closed forms for the bottom numbers q_{3n} and q_{3n+1}. -/
theorem q_closed (n : ℕ) :
    (q (3 * n) : ℤ) = (-1) ^ n * B (-1) n
      ∧ (q (3 * n + 1) : ℤ) = (-1) ^ (n + 1) * A (-1) (n + 1) := by
  induction n with
  | zero => constructor <;> simp [q, A, B, R, sum_range_succ]
  | succ n ih =>
    obtain ⟨h0, h1⟩ := ih
    have e2 : (q (3 * n + 2) : ℤ) = (-1) ^ (n + 1) * (B (-1) (n + 1) - A (-1) (n + 1)) := by
      rw [q_two]; push_cast; rw [h0, h1, B_succ]; ring
    have e3 : (q (3 * n + 3) : ℤ) = (-1) ^ (n + 1) * B (-1) (n + 1) := by
      rw [q_three]; push_cast; rw [e2, h1]; ring
    refine ⟨by rw [show 3 * (n + 1) = 3 * n + 3 by ring]; exact e3, ?_⟩
    rw [show 3 * (n + 1) + 1 = 3 * n + 4 by ring, q_four]; push_cast
    rw [e3, e2, A_succ (-1) (n + 1)]; ring

/-- Closed form for q_{3n+2}. -/
theorem q_closed_two (n : ℕ) :
    (q (3 * n + 2) : ℤ) = (-1) ^ (n + 1) * (B (-1) (n + 1) - A (-1) (n + 1)) := by
  have h3 := (q_closed (n + 1)).1
  rw [show 3 * (n + 1) = 3 * n + 3 by ring, q_three] at h3
  have h1 := (q_closed n).2
  push_cast at h3; linarith

/-- Closed forms for the top numbers p_{3n} and p_{3n+1}. -/
theorem p_closed (n : ℕ) :
    (p (3 * n) : ℤ) = A 1 n + B 1 n ∧ (p (3 * n + 1) : ℤ) = A 1 (n + 1) := by
  induction n with
  | zero => constructor <;> simp [p, A, B, R, sum_range_succ]
  | succ n ih =>
    obtain ⟨h0, h1⟩ := ih
    have e2 : (p (3 * n + 2) : ℤ) = B 1 (n + 1) := by
      rw [p_two]; push_cast; rw [h0, h1, B_succ, A_succ 1 n]; ring
    have e3 : (p (3 * n + 3) : ℤ) = A 1 (n + 1) + B 1 (n + 1) := by
      rw [p_three]; push_cast; rw [e2, h1]; ring
    refine ⟨by rw [show 3 * (n + 1) = 3 * n + 3 by ring]; exact e3, ?_⟩
    rw [show 3 * (n + 1) + 1 = 3 * n + 4 by ring, p_four]; push_cast
    rw [e3, e2, A_succ 1 (n + 1)]; ring

/-- Closed form for p_{3n+2}. -/
theorem p_closed_two (n : ℕ) : (p (3 * n + 2) : ℤ) = B 1 (n + 1) := by
  have h3 := (p_closed (n + 1)).1
  rw [show 3 * (n + 1) = 3 * n + 3 by ring, p_three] at h3
  have h1 := (p_closed n).2
  push_cast at h3; linarith

/-- R n j is (n+j)!/n!. -/
theorem R_factorial (n j : ℕ) : R n j * (n.factorial : ℤ) = ((n + j).factorial : ℤ) := by
  induction j with
  | zero => simp [R]
  | succ j ih =>
    rw [R_succ, mul_assoc, ih, ← add_assoc, Nat.factorial_succ]; push_cast; ring

/-- The third sum, as the paper writes it: ∑_{j ≤ n+1} s^j C(n+1, j) (n+j)!/n!. -/
def D (s : ℤ) (n : ℕ) : ℤ := ∑ j ∈ range (n + 2), s ^ j * ((n + 1).choose j) * R n j

theorem D_eq (s : ℤ) (n : ℕ) : D s n = A s n + s * B s n := pascal_sum s n (R n)

/-- The closed forms exactly as in the paper (its equation for q_{3n-2}, q_{3n-1}, q_{3n}, with n ≥ 1
written as n + 1). -/
theorem q_closed_paper (n : ℕ) :
    (q (3 * (n + 1) - 2) : ℤ) = (-1) ^ (n + 1) * A (-1) (n + 1)
    ∧ (q (3 * (n + 1) - 1) : ℤ) = (-1) ^ (n + 2) * D (-1) (n + 1)
    ∧ (q (3 * (n + 1)) : ℤ) = (-1) ^ (n + 1) * B (-1) (n + 1) := by
  refine ⟨?_, ?_, (q_closed (n + 1)).1⟩
  · rw [show 3 * (n + 1) - 2 = 3 * n + 1 by omega]; exact (q_closed n).2
  · rw [show 3 * (n + 1) - 1 = 3 * n + 2 by omega, q_closed_two, D_eq]; ring

theorem p_closed_paper (n : ℕ) :
    (p (3 * (n + 1) - 2) : ℤ) = A 1 (n + 1)
    ∧ (p (3 * (n + 1) - 1) : ℤ) = B 1 (n + 1)
    ∧ (p (3 * (n + 1)) : ℤ) = D 1 (n + 1) := by
  refine ⟨?_, ?_, ?_⟩
  · rw [show 3 * (n + 1) - 2 = 3 * n + 1 by omega]; exact (p_closed n).2
  · rw [show 3 * (n + 1) - 1 = 3 * n + 2 by omega]; exact p_closed_two n
  · rw [(p_closed (n + 1)).1, D_eq]; ring

/-! ### Forced divisors -/

theorem B_dvd (s : ℤ) (n : ℕ) : ((n : ℤ) + 1) ∣ B s n := by
  unfold B
  refine dvd_sum fun j _ => ?_
  rw [R_shift]; exact ⟨s ^ j * (n.choose j) * R (n + 1) j, by ring⟩

theorem dvd_choose_mul (n j : ℕ) : (n : ℤ) ∣ (n.choose j : ℤ) * j := by
  rcases n with _ | k
  · rcases j with _ | i <;> simp
  rcases j with _ | i
  · simp
  · have := Nat.add_one_mul_choose_eq k i
    exact ⟨(k.choose i : ℤ), by exact_mod_cast this.symm⟩

theorem BA_dvd (s : ℤ) (n : ℕ) : (n : ℤ) ∣ B s n - A s n := by
  unfold A B; rw [← sum_sub_distrib]
  refine dvd_sum fun j _ => ?_
  obtain ⟨c, hc⟩ := dvd_choose_mul n j
  rw [R_succ]
  exact ⟨s ^ j * R n j * (n.choose j + c), by linear_combination (s ^ j * R n j) * hc⟩

theorem R_two (n j : ℕ) : R n (j + 2) = (n + 2) * ((n + 1) * R (n + 2) j) := by
  rw [R_shift, R_shift]; push_cast; ring

theorem BA_dvd' (n : ℕ) : ((n : ℤ) + 2) ∣ B (-1) n - A (-1) n := by
  rcases n with _ | k
  · simp [A, B, R]
  unfold A B; rw [← sum_sub_distrib, sum_range_succ', sum_range_succ', add_assoc]
  refine dvd_add (dvd_sum fun j _ => ?_) ?_
  · rw [R_succ, R_two]
    exact ⟨(-1) ^ (j + 2) * ((k + 1).choose (j + 2)) * ((k + 1 : ℕ) + 1) * R (k + 1 + 2) j
      * ((k + 1 : ℕ) + (j + 2 : ℕ) + 1 - 1), by push_cast; ring⟩
  · refine ⟨-((k : ℤ) + 1) ^ 2, ?_⟩
    simp [R]; ring

/-- m divides q_{3m-3} (here m = n + 1). -/
theorem dvd_q_a (n : ℕ) : (n + 1) ∣ q (3 * n) := by
  have h : (((n + 1 : ℕ)) : ℤ) ∣ (q (3 * n) : ℤ) := by
    rw [(q_closed n).1]; push_cast; exact Dvd.dvd.mul_left (B_dvd _ n) _
  exact_mod_cast h

/-- m divides q_{3m-1} (here m = n + 1). -/
theorem dvd_q_b (n : ℕ) : (n + 1) ∣ q (3 * n + 2) := by
  have h : (((n + 1 : ℕ)) : ℤ) ∣ (q (3 * n + 2) : ℤ) := by
    rw [q_closed_two]; exact Dvd.dvd.mul_left (BA_dvd _ (n + 1)) _
  exact_mod_cast h

/-- m divides q_{3m-7} for m ≥ 3 (here m = n + 3). -/
theorem dvd_q_c (n : ℕ) : (n + 3) ∣ q (3 * n + 2) := by
  have h : (((n + 3 : ℕ)) : ℤ) ∣ (q (3 * n + 2) : ℤ) := by
    rw [q_closed_two]
    have := BA_dvd' (n + 1)
    push_cast at this ⊢
    rw [show (n : ℤ) + 3 = n + 1 + 2 by ring]
    exact Dvd.dvd.mul_left this _
  exact_mod_cast h

/-- m divides p_{3m-4} for m ≥ 2 (here m = n + 2). -/
theorem dvd_p (n : ℕ) : (n + 2) ∣ p (3 * n + 2) := by
  have h : (((n + 2 : ℕ)) : ℤ) ∣ (p (3 * n + 2) : ℤ) := by
    rw [p_closed_two]
    have := B_dvd 1 (n + 1)
    push_cast at this ⊢
    rw [show (n : ℤ) + 2 = n + 1 + 1 by ring]; exact this
  exact_mod_cast h

/-! ### Which of them can be prime -/

theorem a_pos (n : ℕ) : 1 ≤ a n := by unfold a; split_ifs <;> omega

theorem lt_q (n : ℕ) : n + 2 < q (n + 2) ∧ n + 3 < q (n + 3) := by
  induction n with
  | zero => constructor <;> decide
  | succ n ih =>
    refine ⟨ih.2, ?_⟩
    have h := q_step (n + 2)
    have ha := a_pos (n + 2 + 2)
    have : q (n + 2 + 1) ≤ a (n + 2 + 2) * q (n + 2 + 1) := Nat.le_mul_of_pos_left _ ha
    have h1 := ih.1; have h2 : n + 3 < q (n + 2 + 1) := ih.2
    show n + 1 + 3 < q (n + 2 + 2); omega

theorem lt_p (n : ℕ) : n + 1 < p n ∧ n + 2 < p (n + 1) := by
  induction n with
  | zero => constructor <;> decide
  | succ n ih =>
    refine ⟨ih.2, ?_⟩
    have h := p_step n
    have ha := a_pos (n + 2)
    have : p (n + 1) ≤ a (n + 2) * p (n + 1) := Nat.le_mul_of_pos_left _ ha
    have h1 := ih.1; have h2 := ih.2
    show n + 1 + 2 < p (n + 2); omega

/-- A bottom number of e can be prime only at step 2 or at steps one more than a multiple of 3. -/
theorem q_prime_only (n : ℕ) (h : (q n).Prime) : n = 2 ∨ n % 3 = 1 := by
  by_contra hc
  rw [not_or] at hc
  obtain ⟨hn2, hn3⟩ := hc
  have h3 : n % 3 = 0 ∨ n % 3 = 2 := by omega
  rcases h3 with h3 | h3
  · obtain ⟨k, rfl⟩ : ∃ k, n = 3 * k := ⟨n / 3, by omega⟩
    rcases k with _ | k
    · exact absurd h (by decide)
    · have := (lt_q (3 * (k + 1) - 2)).1
      rw [show 3 * (k + 1) - 2 + 2 = 3 * (k + 1) by omega] at this
      exact Nat.not_prime_of_dvd_of_lt (dvd_q_a (k + 1)) (by omega) (by omega) h
  · obtain ⟨k, rfl⟩ : ∃ k, n = 3 * k + 2 := ⟨n / 3, by omega⟩
    rcases k with _ | k
    · exact hn2 rfl
    · have := (lt_q (3 * (k + 1))).1
      exact Nat.not_prime_of_dvd_of_lt (dvd_q_b (k + 1)) (by omega) (by omega) h

/-- A top number of e at a step two more than a multiple of 3 is prime only at step 2. -/
theorem p_prime_only (n : ℕ) (h : (p n).Prime) (h3 : n % 3 = 2) : n = 2 := by
  obtain ⟨k, rfl⟩ : ∃ k, n = 3 * k + 2 := ⟨n / 3, by omega⟩
  rcases k with _ | k
  · rfl
  · have := (lt_p (3 * (k + 1) + 2)).1
    exact absurd h (Nat.not_prime_of_dvd_of_lt (dvd_p (k + 1)) (by omega) (by omega))

/-! ### The sign flip -/

theorem R_dvd (n k : ℕ) : ∀ j, n < k → k ≤ n + j → (k : ℤ) ∣ R n j := by
  intro j
  induction j with
  | zero => intro h1 h2; omega
  | succ j ih =>
    intro h1 h2
    rw [R_succ]
    rcases Nat.eq_or_lt_of_le h2 with h | h
    · exact ⟨R n j, by rw [h]; push_cast; ring⟩
    · exact Dvd.dvd.mul_left (ih h1 (by omega)) _

theorem A_prime (s : ℤ) {l : ℕ} (hl : l.Prime) : (l : ℤ) ∣ A s l - 1 := by
  have h : A s l - 1 = ∑ j ∈ range (l + 1),
      (s ^ j * (l.choose j) * R l j - if j = 0 then 1 else 0) := by
    rw [sum_sub_distrib]; simp [A]
  rw [h]
  refine dvd_sum fun j hj => ?_
  rw [mem_range] at hj
  rcases Nat.eq_zero_or_pos j with h0 | h0
  · subst h0; simp [R]
  simp only [show ¬ j = 0 by omega, ↓reduceIte, sub_zero]
  rcases Nat.eq_or_lt_of_le (Nat.lt_succ_iff.mp hj) with h1 | h1
  · exact Dvd.dvd.mul_left (dvd_trans ⟨2, by push_cast; ring⟩
      (R_dvd l (2 * l) j (by have := hl.pos; omega) (by omega))) _
  · have : (l : ℤ) ∣ (l.choose j : ℤ) := by exact_mod_cast hl.dvd_choose_self (by omega) h1
    exact Dvd.dvd.mul_right (Dvd.dvd.mul_left this _) _

theorem B_prime (s : ℤ) {l : ℕ} (hl : l.Prime) : (l : ℤ) ∣ B s l - 1 := by
  have h : B s l - 1 = ∑ j ∈ range (l + 1),
      (s ^ j * (l.choose j) * R l (j + 1) - if j = 0 then 1 else 0) := by
    rw [sum_sub_distrib]; simp [B]
  rw [h]
  refine dvd_sum fun j hj => ?_
  rw [mem_range] at hj
  rcases Nat.eq_zero_or_pos j with h0 | h0
  · subst h0; simp [R]
  simp only [show ¬ j = 0 by omega, ↓reduceIte, sub_zero]
  rcases Nat.eq_or_lt_of_le (Nat.lt_succ_iff.mp hj) with h1 | h1
  · exact Dvd.dvd.mul_left (dvd_trans ⟨2, by push_cast; ring⟩
      (R_dvd l (2 * l) (j + 1) (by have := hl.pos; omega) (by omega))) _
  · have : (l : ℤ) ∣ (l.choose j : ℤ) := by exact_mod_cast hl.dvd_choose_self (by omega) h1
    exact Dvd.dvd.mul_right (Dvd.dvd.mul_left this _) _

theorem neg_one_pow_prime {l : ℕ} (hl : l.Prime) : (l : ℤ) ∣ (-1) ^ l + 1 := by
  rcases hl.eq_two_or_odd' with h | h
  · subst h; norm_num
  · rw [h.neg_one_pow]; simp

theorem a_add (n l : ℕ) (hn : n ≠ 0) :
    a (n + 3 * l) = a n + if n % 3 = 2 then 2 * l else 0 := by
  unfold a
  simp only [show ¬ (n + 3 * l = 0) by omega, hn, ↓reduceIte]
  have h1 : (n + 3 * l) % 3 = n % 3 := by omega
  have h2 : (n + 3 * l) / 3 = n / 3 + l := by omega
  rw [h1, h2]; split_ifs <;> ring

theorem q_flip_start {l : ℕ} (hl : l.Prime) :
    (l : ℤ) ∣ (q (3 * l) : ℤ) + 1 ∧ (l : ℤ) ∣ (q (3 * l + 1) : ℤ) + 1 := by
  obtain ⟨c, hc⟩ := neg_one_pow_prime hl
  obtain ⟨b, hb⟩ := B_prime (-1) hl
  obtain ⟨d, hd⟩ := A_prime (-1) hl
  have h0 := (q_closed l).1
  have h1 := (q_closed l).2
  rw [A_succ] at h1
  refine ⟨⟨(-1) ^ l * b + c, ?_⟩, ⟨(-1) ^ l * (2 * b - d) + c, ?_⟩⟩
  · rw [h0]; linear_combination (-1) ^ l * hb + hc
  · rw [h1, pow_succ]; linear_combination (-1) ^ l * (2 * hb - hd) + hc

theorem p_flip_start {l : ℕ} (hl : l.Prime) :
    (l : ℤ) ∣ (p (3 * l) : ℤ) - 2 ∧ (l : ℤ) ∣ (p (3 * l + 1) : ℤ) - 3 := by
  obtain ⟨b, hb⟩ := B_prime 1 hl
  obtain ⟨d, hd⟩ := A_prime 1 hl
  have h0 := (p_closed l).1
  have h1 := (p_closed l).2
  rw [A_succ] at h1
  refine ⟨⟨d + b, ?_⟩, ⟨d + 2 * b, ?_⟩⟩
  · rw [h0]; linear_combination hd + hb
  · rw [h1]; linear_combination hd + 2 * hb

/-- The sign flip: 3ℓ steps on, the bottom numbers change sign modulo a prime ℓ. -/
theorem q_flip {l : ℕ} (hl : l.Prime) (n : ℕ) : (l : ℤ) ∣ (q (n + 3 * l) : ℤ) + q n := by
  have key : ∀ n, ((l : ℤ) ∣ (q (n + 3 * l) : ℤ) + q n)
      ∧ ((l : ℤ) ∣ (q (n + 1 + 3 * l) : ℤ) + q (n + 1)) := by
    intro n
    induction n with
    | zero =>
      have := q_flip_start hl
      simpa [q, add_comm] using this
    | succ n ih =>
      refine ⟨ih.2, ?_⟩
      have e1 : q (n + 1 + 1 + 3 * l)
          = a (n + 2 + 3 * l) * q (n + 1 + 3 * l) + q (n + 3 * l) := by
        rw [show n + 1 + 1 + 3 * l = (n + 3 * l) + 2 by ring, q_step,
          show n + 3 * l + 2 = n + 2 + 3 * l by ring, show n + 3 * l + 1 = n + 1 + 3 * l by ring]
      have e2 : q (n + 1 + 1) = a (n + 2) * q (n + 1) + q n := q_step n
      have e3 := a_add (n + 2) l (by omega)
      rw [e1, e2, e3]
      obtain ⟨u, hu⟩ := ih.1
      obtain ⟨v, hv⟩ := ih.2
      refine ⟨a (n + 2) * v + u + (if (n + 2) % 3 = 2 then 2 else 0) * q (n + 1 + 3 * l), ?_⟩
      split_ifs <;> push_cast <;> linear_combination (a (n + 2) : ℤ) * hv + hu
  exact (key n).1

/-- 3ℓ steps on, the top numbers come back modulo a prime ℓ. -/
theorem p_flip {l : ℕ} (hl : l.Prime) (n : ℕ) : (l : ℤ) ∣ (p (n + 3 * l) : ℤ) - p n := by
  have key : ∀ n, ((l : ℤ) ∣ (p (n + 3 * l) : ℤ) - p n)
      ∧ ((l : ℤ) ∣ (p (n + 1 + 3 * l) : ℤ) - p (n + 1)) := by
    intro n
    induction n with
    | zero =>
      have := p_flip_start hl
      simpa [p, add_comm] using this
    | succ n ih =>
      refine ⟨ih.2, ?_⟩
      have e1 : p (n + 1 + 1 + 3 * l)
          = a (n + 2 + 3 * l) * p (n + 1 + 3 * l) + p (n + 3 * l) := by
        rw [show n + 1 + 1 + 3 * l = (n + 3 * l) + 2 by ring, p_step,
          show n + 3 * l + 2 = n + 2 + 3 * l by ring, show n + 3 * l + 1 = n + 1 + 3 * l by ring]
      have e2 : p (n + 1 + 1) = a (n + 2) * p (n + 1) + p n := p_step n
      have e3 := a_add (n + 2) l (by omega)
      rw [e1, e2, e3]
      obtain ⟨u, hu⟩ := ih.1
      obtain ⟨v, hv⟩ := ih.2
      refine ⟨a (n + 2) * v + u + (if (n + 2) % 3 = 2 then 2 else 0) * p (n + 1 + 3 * l), ?_⟩
      split_ifs <;> push_cast <;> linear_combination (a (n + 2) : ℤ) * hv + hu
  exact (key n).1

/-- T is a period of the sequence x modulo l. -/
def IsPeriod (x : ℕ → ℕ) (l T : ℕ) : Prop := ∀ n, x (n + T) ≡ x n [MOD l]

theorem q_period {l : ℕ} (hl : l.Prime) : IsPeriod q l (6 * l) := by
  intro n
  rw [← Int.natCast_modEq_iff, Int.modEq_iff_dvd]
  obtain ⟨u, hu⟩ := q_flip hl n
  obtain ⟨v, hv⟩ := q_flip hl (n + 3 * l)
  rw [show n + 3 * l + 3 * l = n + 6 * l by ring] at hv
  exact ⟨u - v, by linear_combination hu - hv⟩

theorem p_period {l : ℕ} (hl : l.Prime) : IsPeriod p l (3 * l) := by
  intro n
  rw [← Int.natCast_modEq_iff, Int.modEq_iff_dvd]
  obtain ⟨u, hu⟩ := p_flip hl n
  exact ⟨-u, by linear_combination -hu⟩

/-! ### The periods are exact -/

theorem IsPeriod.mul {x : ℕ → ℕ} {l T : ℕ} (h : IsPeriod x l T) (k : ℕ) : IsPeriod x l (k * T) := by
  induction k with
  | zero => intro n; simp [Nat.ModEq.refl]
  | succ k ih =>
    intro n
    rw [show n + (k + 1) * T = (n + k * T) + T by ring]
    exact (h _).trans (ih n)

theorem IsPeriod.sub {x : ℕ → ℕ} {l T U : ℕ} (hT : IsPeriod x l T) (hU : IsPeriod x l U)
    (h : T ≤ U) : IsPeriod x l (U - T) := by
  intro n
  have := hT (n + (U - T))
  rw [show n + (U - T) + T = n + U by omega] at this
  exact this.symm.trans (hU n)

theorem IsPeriod.gcd {x : ℕ → ℕ} {l : ℕ} (T U : ℕ) :
    IsPeriod x l T → IsPeriod x l U → IsPeriod x l (Nat.gcd T U) := by
  induction T, U using Nat.gcd.induction with
  | H0 n => intro _ h; simpa using h
  | H1 m n hm ih =>
    intro h1 h2
    rw [Nat.gcd_rec]
    refine ih ?_ h1
    have := (h1.mul (n / m)).sub h2 (Nat.div_mul_le_self n m)
    rwa [show n - n / m * m = n % m by
      have := Nat.div_add_mod n m; rw [mul_comm] at this; omega] at this

theorem proper_divisor {g N : ℕ} (hN : N ≠ 0) (hg : g ∣ N) (hne : g ≠ N) :
    ∃ r, r.Prime ∧ g * r ∣ N := by
  obtain ⟨c, rfl⟩ := hg
  have hc : c ≠ 1 := by rintro rfl; simp at hne
  obtain ⟨r, hr, hrc⟩ := Nat.exists_prime_and_dvd hc
  exact ⟨r, hr, Nat.mul_dvd_mul_left g hrc⟩

/-- If T is a period of the bottom numbers modulo l, then the term a_{T+2} is 2 modulo l. -/
theorem q_period_a {l T : ℕ} (h : IsPeriod q l T) : a (T + 2) ≡ 2 [MOD l] := by
  have h0 := h 0; have h1 := h 1; have h2 := h 2
  rw [zero_add] at h0
  rw [show 2 + T = T + 2 by ring, q_step] at h2
  rw [show 1 + T = T + 1 by ring] at h1
  have h3 : a (T + 2) * q (T + 1) + q T ≡ a (T + 2) * 1 + 1 [MOD l] :=
    Nat.ModEq.add (Nat.ModEq.mul_left _ h1) h0
  have h4 : a (T + 2) + 1 ≡ 2 + 1 [MOD l] := by
    have := h3.symm.trans h2; simpa [q, a] using this
  exact Nat.ModEq.add_right_cancel' 1 h4

/-- The same for the top numbers, when l is not 3. -/
theorem p_period_a {l T : ℕ} (hl : l.Prime) (h3 : l ≠ 3) (h : IsPeriod p l T) :
    a (T + 2) ≡ 2 [MOD l] := by
  have h0 := h 0; have h1 := h 1; have h2 := h 2
  rw [zero_add] at h0
  rw [show 2 + T = T + 2 by ring, p_step] at h2
  rw [show 1 + T = T + 1 by ring] at h1
  have h3' : a (T + 2) * p (T + 1) + p T ≡ a (T + 2) * 3 + 2 [MOD l] :=
    Nat.ModEq.add (Nat.ModEq.mul_left _ h1) h0
  have h4 : a (T + 2) * 3 + 2 ≡ 2 * 3 + 2 [MOD l] := by
    have := h3'.symm.trans h2; simpa [p, a] using this
  have h5 : a (T + 2) * 3 ≡ 2 * 3 [MOD l] := Nat.ModEq.add_right_cancel' 2 h4
  have hc : Nat.gcd l 3 = 1 := by
    rw [Nat.coprime_primes hl Nat.prime_three |>.mpr h3]
  exact Nat.ModEq.cancel_right_of_coprime hc h5

theorem not_modEq_small {l x y : ℕ} (hx : x < y) (hy : y - x < l) :
    ¬ x ≡ y [MOD l] := by
  intro h
  have := (Nat.modEq_iff_dvd' hx.le).mp h
  have := Nat.le_of_dvd (by omega) this
  omega

/-- For an odd prime l the bottom numbers of e repeat modulo l with period exactly 6l. -/
theorem q_period_iff {l : ℕ} (hl : l.Prime) (hodd : l ≠ 2) (T : ℕ) :
    IsPeriod q l T ↔ 6 * l ∣ T := by
  have hl3 : 3 ≤ l := by have := hl.two_le; omega
  constructor
  · intro h
    have hg := IsPeriod.gcd T (6 * l) h (q_period hl)
    by_contra hT
    have hne : Nat.gcd T (6 * l) ≠ 6 * l := fun e => hT (e ▸ Nat.gcd_dvd_left T (6 * l))
    obtain ⟨r, hr, hrd⟩ := proper_divisor (by omega) (Nat.gcd_dvd_right T (6 * l)) hne
    -- 3l, 2l or 6 is a period
    have h6 : ¬ IsPeriod q l 6 := by
      intro h'
      have := q_period_a h'
      rw [show a (6 + 2) = 6 by decide] at this
      have h4 : l ∣ 2 * 2 := (Nat.modEq_iff_dvd' (by norm_num)).mp this.symm
      have h2 : l ∣ 2 := by rcases (hl.dvd_mul).mp h4 with h | h <;> exact h
      have := Nat.le_of_dvd (by norm_num) h2
      omega
    have h3l : ¬ IsPeriod q l (3 * l) := by
      intro h'
      have h0 := h' 0
      rw [zero_add, ← Int.natCast_modEq_iff, Int.modEq_iff_dvd] at h0
      obtain ⟨u, hu⟩ := h0
      obtain ⟨v, hv⟩ := (q_flip_start hl).1
      have : (l : ℤ) ∣ 2 := ⟨u + v, by simp [q] at hu; linear_combination hu + hv⟩
      have := Nat.le_of_dvd (by norm_num) (by exact_mod_cast this : l ∣ 2)
      omega
    have h2l : ¬ IsPeriod q l (2 * l) := by
      intro h'
      rcases eq_or_ne l 3 with rfl | hne3
      · exact h6 h'
      · have := q_period_a h'
        have ha : a (2 * l + 2) = 1 := by
          have : l % 3 ≠ 0 := fun h0 =>
            hne3 ((Nat.prime_dvd_prime_iff_eq Nat.prime_three hl).mp (Nat.dvd_of_mod_eq_zero h0)).symm
          unfold a
          simp only [show ¬ (2 * l + 2 = 0) by omega, show ¬ ((2 * l + 2) % 3 = 2) by omega,
            ↓reduceIte]
        rw [ha] at this
        exact not_modEq_small (by decide) (by omega) this
    have hr' : r ∣ 6 * l := dvd_trans (Dvd.intro_left _ rfl) hrd
    rcases (hr.dvd_mul).mp hr' with h' | h'
    · have : r ∣ 2 * 3 := h'
      rcases (hr.dvd_mul).mp this with h'' | h''
      · have hr2 := (Nat.prime_dvd_prime_iff_eq hr Nat.prime_two).mp h''
        subst hr2
        obtain ⟨c, hc⟩ : Nat.gcd T (6 * l) ∣ 3 * l :=
          Nat.dvd_of_mul_dvd_mul_right (by norm_num : 0 < 2) (by rw [show 3 * l * 2 = 6 * l by ring]; exact hrd)
        exact h3l (by rw [hc, mul_comm]; exact hg.mul c)
      · have hr3 := (Nat.prime_dvd_prime_iff_eq hr Nat.prime_three).mp h''
        subst hr3
        obtain ⟨c, hc⟩ : Nat.gcd T (6 * l) ∣ 2 * l :=
          Nat.dvd_of_mul_dvd_mul_right (by norm_num : 0 < 3) (by rw [show 2 * l * 3 = 6 * l by ring]; exact hrd)
        exact h2l (by rw [hc, mul_comm]; exact hg.mul c)
    · have hrl := (Nat.prime_dvd_prime_iff_eq hr hl).mp h'
      subst hrl
      obtain ⟨c, hc⟩ : Nat.gcd T (6 * r) ∣ 6 :=
        Nat.dvd_of_mul_dvd_mul_right hr.pos hrd
      exact h6 (by rw [hc, mul_comm]; exact hg.mul c)
  · rintro ⟨k, rfl⟩
    rw [mul_comm]; exact (q_period hl).mul k

/-- For an odd prime l the top numbers of e repeat modulo l with period exactly 3l. -/
theorem p_period_iff {l : ℕ} (hl : l.Prime) (hodd : l ≠ 2) (T : ℕ) :
    IsPeriod p l T ↔ 3 * l ∣ T := by
  have hl3 : 3 ≤ l := by have := hl.two_le; omega
  constructor
  · intro h
    have hg := IsPeriod.gcd T (3 * l) h (p_period hl)
    by_contra hT
    have hne : Nat.gcd T (3 * l) ≠ 3 * l := fun e => hT (e ▸ Nat.gcd_dvd_left T (3 * l))
    obtain ⟨r, hr, hrd⟩ := proper_divisor (by omega) (Nat.gcd_dvd_right T (3 * l)) hne
    have h3 : ¬ IsPeriod p l 3 := by
      intro h'
      rcases eq_or_ne l 3 with rfl | hne3
      · exact absurd (h' 1) (by decide)
      · have := p_period_a hl hne3 h'
        rw [show a (3 + 2) = 4 by decide] at this
        have h2 : l ∣ 2 := (Nat.modEq_iff_dvd' (by norm_num)).mp this.symm
        have := Nat.le_of_dvd (by norm_num) h2
        omega
    have hll : ¬ IsPeriod p l l := by
      intro h'
      rcases eq_or_ne l 3 with rfl | hne3
      · exact h3 h'
      · have := p_period_a hl hne3 h'
        have ha : a (l + 2) = 1 := by
          have : l % 3 ≠ 0 := fun h0 =>
            hne3 ((Nat.prime_dvd_prime_iff_eq Nat.prime_three hl).mp (Nat.dvd_of_mod_eq_zero h0)).symm
          unfold a
          simp only [show ¬ (l + 2 = 0) by omega, show ¬ ((l + 2) % 3 = 2) by omega, ↓reduceIte]
        rw [ha] at this
        exact not_modEq_small (by decide) (by omega) this
    have hr' : r ∣ 3 * l := dvd_trans (Dvd.intro_left _ rfl) hrd
    rcases (hr.dvd_mul).mp hr' with h' | h'
    · have hr3 := (Nat.prime_dvd_prime_iff_eq hr Nat.prime_three).mp h'
      subst hr3
      obtain ⟨c, hc⟩ : Nat.gcd T (3 * l) ∣ l :=
        Nat.dvd_of_mul_dvd_mul_right (by norm_num : 0 < 3) (by rw [mul_comm l 3]; exact hrd)
      exact hll (by have := hg.mul c; rwa [mul_comm, ← hc] at this)
    · have hrl := (Nat.prime_dvd_prime_iff_eq hr hl).mp h'
      subst hrl
      obtain ⟨c, hc⟩ : Nat.gcd T (3 * r) ∣ 3 :=
        Nat.dvd_of_mul_dvd_mul_right hr.pos hrd
      exact h3 (by rw [hc, mul_comm]; exact hg.mul c)
  · rintro ⟨k, rfl⟩
    rw [mul_comm]; exact (p_period hl).mul k

theorem period_six {x : ℕ → ℕ} {T : ℕ} (h6 : IsPeriod x 2 6) (h : IsPeriod x 2 T)
    (h2 : ¬ IsPeriod x 2 2) (h3 : ¬ IsPeriod x 2 3) : 6 ∣ T := by
  have hg := IsPeriod.gcd T 6 h h6
  by_contra hT
  have hne : Nat.gcd T 6 ≠ 6 := fun e => hT (e ▸ Nat.gcd_dvd_left T 6)
  obtain ⟨r, hr, hrd⟩ := proper_divisor (by norm_num) (Nat.gcd_dvd_right T 6) hne
  have hr' : r ∣ 2 * 3 := dvd_trans (Dvd.intro_left _ rfl) hrd
  rcases (hr.dvd_mul).mp hr' with h' | h'
  · have e := (Nat.prime_dvd_prime_iff_eq hr Nat.prime_two).mp h'
    subst e
    obtain ⟨c, hc⟩ : Nat.gcd T 6 ∣ 3 :=
      Nat.dvd_of_mul_dvd_mul_right (by norm_num : 0 < 2) hrd
    exact h3 (by rw [hc, mul_comm]; exact hg.mul c)
  · have e := (Nat.prime_dvd_prime_iff_eq hr Nat.prime_three).mp h'
    subst e
    obtain ⟨c, hc⟩ : Nat.gcd T 6 ∣ 2 :=
      Nat.dvd_of_mul_dvd_mul_right (by norm_num : 0 < 3) hrd
    exact h2 (by have := hg.mul c; rwa [mul_comm, ← hc] at this)

theorem q_period_two : IsPeriod q 2 6 := by
  intro n
  rw [← Int.natCast_modEq_iff, Int.modEq_iff_dvd]
  obtain ⟨u, hu⟩ := q_flip Nat.prime_two n
  exact ⟨q n - u, by push_cast at hu ⊢; linear_combination -hu⟩

/-- Modulo 2 the bottom numbers of e repeat with period exactly 6. -/
theorem q_period_two_iff (T : ℕ) : IsPeriod q 2 T ↔ 6 ∣ T := by
  constructor
  · intro h
    exact period_six q_period_two h (fun h' => absurd (h' 1) (by decide))
      (fun h' => absurd (h' 0) (by decide))
  · rintro ⟨k, rfl⟩
    rw [mul_comm]; exact q_period_two.mul k

/-- Modulo 2 the top numbers of e repeat with period exactly 6. -/
theorem p_period_two_iff (T : ℕ) : IsPeriod p 2 T ↔ 6 ∣ T := by
  constructor
  · intro h
    exact period_six (p_period Nat.prime_two) h (fun h' => absurd (h' 2) (by decide))
      (fun h' => absurd (h' 0) (by decide))
  · rintro ⟨k, rfl⟩
    rw [mul_comm]; exact (p_period Nat.prime_two).mul k

/-! ### Every modulus: the Period Conjecture of Schalm

In an appendix to J. Sondow, "Which partial sums of the Taylor series for e are convergents to e?" (2010),
K. Schalm conjectures: (a) for every odd M > 1 the denominators of e's convergents, modulo M, have period exactly
6M; (b) for every even M the period divides 3M. Both are proved here, for his sequence `Q` (ours with one more
term, 0, in front). -/

theorem choose_R_dvd (M i : ℕ) : (M : ℤ) ∣ (M.choose (i + 1) : ℤ) * R M (i + 1) := by
  obtain ⟨c, hc⟩ := dvd_choose_mul M (i + 1)
  rw [R_succ]
  exact ⟨(M.choose (i + 1) + c) * R M i, by push_cast at hc ⊢; linear_combination (R M i) * hc⟩

theorem A_all (s : ℤ) (M : ℕ) : (M : ℤ) ∣ A s M - 1 := by
  have h : A s M - 1 = ∑ j ∈ range (M + 1),
      (s ^ j * (M.choose j) * R M j - if j = 0 then 1 else 0) := by
    rw [sum_sub_distrib]; simp [A]
  rw [h]
  refine dvd_sum fun j _ => ?_
  rcases j with _ | i
  · simp [R]
  · simp only [show ¬ i + 1 = 0 by omega, ↓reduceIte, sub_zero]
    rw [mul_assoc]; exact Dvd.dvd.mul_left (choose_R_dvd M i) _

theorem B_all (s : ℤ) (M : ℕ) : (M : ℤ) ∣ B s M - 1 := by
  have h : B s M - 1 = ∑ j ∈ range (M + 1),
      (s ^ j * (M.choose j) * R M (j + 1) - if j = 0 then 1 else 0) := by
    rw [sum_sub_distrib]; simp [B]
  rw [h]
  refine dvd_sum fun j _ => ?_
  rcases j with _ | i
  · simp [R]
  · simp only [show ¬ i + 1 = 0 by omega, ↓reduceIte, sub_zero]
    obtain ⟨c, hc⟩ := choose_R_dvd M i
    rw [R_succ M (i + 1)]
    exact ⟨s ^ (i + 1) * (M + (i + 1 : ℕ) + 1) * c, by linear_combination (s ^ (i + 1) * (M + (i + 1 : ℕ) + 1)) * hc⟩

/-- For every M: 3M steps on, the bottom numbers are multiplied by (-1)^M modulo M. -/
theorem q_shift (M n : ℕ) : (M : ℤ) ∣ (q (n + 3 * M) : ℤ) - (-1) ^ M * q n := by
  have key : ∀ n, ((M : ℤ) ∣ (q (n + 3 * M) : ℤ) - (-1) ^ M * q n)
      ∧ ((M : ℤ) ∣ (q (n + 1 + 3 * M) : ℤ) - (-1) ^ M * q (n + 1)) := by
    intro n
    induction n with
    | zero =>
      obtain ⟨b, hb⟩ := B_all (-1) M
      obtain ⟨d, hd⟩ := A_all (-1) M
      have h0 := (q_closed M).1
      have h1 := (q_closed M).2
      rw [A_succ] at h1
      refine ⟨⟨(-1) ^ M * b, ?_⟩, ⟨(-1) ^ M * (2 * b - d), ?_⟩⟩
      · rw [zero_add, h0]; simp only [q]; push_cast; linear_combination (-1) ^ M * hb
      · rw [show 0 + 1 + 3 * M = 3 * M + 1 by ring, h1, pow_succ]; simp only [q]; push_cast
        linear_combination (-1) ^ M * (2 * hb - hd)
    | succ n ih =>
      refine ⟨ih.2, ?_⟩
      have e1 : q (n + 1 + 1 + 3 * M)
          = a (n + 2 + 3 * M) * q (n + 1 + 3 * M) + q (n + 3 * M) := by
        rw [show n + 1 + 1 + 3 * M = (n + 3 * M) + 2 by ring, q_step,
          show n + 3 * M + 2 = n + 2 + 3 * M by ring, show n + 3 * M + 1 = n + 1 + 3 * M by ring]
      have e2 : q (n + 1 + 1) = a (n + 2) * q (n + 1) + q n := q_step n
      have e3 := a_add (n + 2) M (by omega)
      rw [e1, e2, e3]
      obtain ⟨u, hu⟩ := ih.1
      obtain ⟨v, hv⟩ := ih.2
      refine ⟨a (n + 2) * v + u + (if (n + 2) % 3 = 2 then 2 else 0) * q (n + 1 + 3 * M), ?_⟩
      split_ifs <;> push_cast <;> linear_combination (a (n + 2) : ℤ) * hv + hu
  exact (key n).1

/-- For every M: 3M steps on, the top numbers come back modulo M. -/
theorem p_shift (M n : ℕ) : (M : ℤ) ∣ (p (n + 3 * M) : ℤ) - p n := by
  have key : ∀ n, ((M : ℤ) ∣ (p (n + 3 * M) : ℤ) - p n)
      ∧ ((M : ℤ) ∣ (p (n + 1 + 3 * M) : ℤ) - p (n + 1)) := by
    intro n
    induction n with
    | zero =>
      obtain ⟨b, hb⟩ := B_all 1 M
      obtain ⟨d, hd⟩ := A_all 1 M
      have h0 := (p_closed M).1
      have h1 := (p_closed M).2
      rw [A_succ] at h1
      refine ⟨⟨d + b, ?_⟩, ⟨d + 2 * b, ?_⟩⟩
      · rw [zero_add, h0]; simp only [p]; push_cast; linear_combination hd + hb
      · rw [show 0 + 1 + 3 * M = 3 * M + 1 by ring, h1]; simp only [p]; push_cast
        linear_combination hd + 2 * hb
    | succ n ih =>
      refine ⟨ih.2, ?_⟩
      have e1 : p (n + 1 + 1 + 3 * M)
          = a (n + 2 + 3 * M) * p (n + 1 + 3 * M) + p (n + 3 * M) := by
        rw [show n + 1 + 1 + 3 * M = (n + 3 * M) + 2 by ring, p_step,
          show n + 3 * M + 2 = n + 2 + 3 * M by ring, show n + 3 * M + 1 = n + 1 + 3 * M by ring]
      have e2 : p (n + 1 + 1) = a (n + 2) * p (n + 1) + p n := p_step n
      have e3 := a_add (n + 2) M (by omega)
      rw [e1, e2, e3]
      obtain ⟨u, hu⟩ := ih.1
      obtain ⟨v, hv⟩ := ih.2
      refine ⟨a (n + 2) * v + u + (if (n + 2) % 3 = 2 then 2 else 0) * p (n + 1 + 3 * M), ?_⟩
      split_ifs <;> push_cast <;> linear_combination (a (n + 2) : ℤ) * hv + hu
  exact (key n).1

/-- The sign flip for every odd modulus. -/
theorem q_flip_odd {M : ℕ} (hM : Odd M) (n : ℕ) : (M : ℤ) ∣ (q (n + 3 * M) : ℤ) + q n := by
  have := q_shift M n
  rwa [hM.neg_one_pow, neg_one_mul, sub_neg_eq_add] at this

theorem p_period_all (M : ℕ) : IsPeriod p M (3 * M) := by
  intro n
  rw [← Int.natCast_modEq_iff, Int.modEq_iff_dvd]
  obtain ⟨u, hu⟩ := p_shift M n
  exact ⟨-u, by linear_combination -hu⟩

theorem q_period_even {M : ℕ} (hM : Even M) : IsPeriod q M (3 * M) := by
  intro n
  rw [← Int.natCast_modEq_iff, Int.modEq_iff_dvd]
  obtain ⟨u, hu⟩ := q_shift M n
  rw [hM.neg_one_pow, one_mul] at hu
  exact ⟨-u, by linear_combination -hu⟩

theorem q_period_all (M : ℕ) : IsPeriod q M (6 * M) := by
  intro n
  rw [← Int.natCast_modEq_iff, Int.modEq_iff_dvd]
  obtain ⟨u, hu⟩ := q_shift M n
  obtain ⟨v, hv⟩ := q_shift M (n + 3 * M)
  rw [show n + 3 * M + 3 * M = n + 6 * M by ring] at hv
  have h2 : ((-1 : ℤ) ^ M) * (-1) ^ M = 1 := by rw [← mul_pow]; norm_num
  exact ⟨-(v + (-1) ^ M * u), by linear_combination -hv - (-1) ^ M * hu - (q n : ℤ) * h2⟩

/-- For every odd M > 1, T is a period of the bottom numbers modulo M exactly when 6M divides T. -/
theorem q_period_iff_odd {M : ℕ} (hM : Odd M) (h1 : 1 < M) (T : ℕ) :
    IsPeriod q M T ↔ 6 * M ∣ T := by
  have hM3 : 3 ≤ M := by obtain ⟨k, rfl⟩ := hM; omega
  have h2M : ¬ 2 ∣ M := by obtain ⟨k, rfl⟩ := hM; omega
  constructor
  · intro h
    have hg := IsPeriod.gcd T (6 * M) h (q_period_all M)
    by_contra hT
    have hne : Nat.gcd T (6 * M) ≠ 6 * M := fun e => hT (e ▸ Nat.gcd_dvd_left T (6 * M))
    obtain ⟨r, hr, hrd⟩ := proper_divisor (by omega) (Nat.gcd_dvd_right T (6 * M)) hne
    -- 6M / r is then a period, for a prime r dividing 6M; each case is impossible
    have h3M : ¬ IsPeriod q M (3 * M) := by
      intro h'
      have h0 := h' 0
      rw [zero_add, ← Int.natCast_modEq_iff, Int.modEq_iff_dvd] at h0
      obtain ⟨u, hu⟩ := h0
      obtain ⟨v, hv⟩ := q_flip_odd hM 0
      have : (M : ℤ) ∣ 2 := ⟨u + v, by
        rw [zero_add] at hv; simp [q] at hu hv; linear_combination hu + hv⟩
      have := Nat.le_of_dvd (by norm_num) (by exact_mod_cast this : M ∣ 2)
      omega
    have h2M' : ¬ 3 ∣ M → ¬ IsPeriod q M (2 * M) := by
      intro h3 h'
      have := q_period_a h'
      have ha : a (2 * M + 2) = 1 := by
        unfold a
        simp only [show ¬ (2 * M + 2 = 0) by omega, show ¬ ((2 * M + 2) % 3 = 2) by omega,
          ↓reduceIte]
      rw [ha] at this
      exact not_modEq_small (by decide) (by omega) this
    have hdiv : ∀ k, 0 < k → ∀ r', r'.Prime → M = r' * k → ¬ IsPeriod q M (6 * k) := by
      intro k hk r' hr' hMk h'
      have := q_period_a h'
      have ha : a (6 * k + 2) = 4 * k + 2 := by
        unfold a
        simp only [show ¬ (6 * k + 2 = 0) by omega, show (6 * k + 2) % 3 = 2 by omega, ↓reduceIte]
        omega
      rw [ha] at this
      have h4 : M ∣ 4 * k + 2 - 2 := (Nat.modEq_iff_dvd' (by omega)).mp this.symm
      rw [Nat.add_sub_cancel, hMk] at h4
      have h5 : r' ∣ 4 := Nat.dvd_of_mul_dvd_mul_right hk h4
      have h5' : r' ∣ 2 * 2 := h5
      have h6 : r' ∣ 2 := by
        rcases (hr'.dvd_mul).mp h5' with h | h <;> exact h
      have e := (Nat.prime_dvd_prime_iff_eq hr' Nat.prime_two).mp h6
      subst e
      exact h2M ⟨k, hMk⟩
    have hr' : r ∣ 6 * M := dvd_trans (Dvd.intro_left _ rfl) hrd
    have case_M : r ∣ M → False := by
      rintro ⟨k, hk⟩
      have hkpos : 0 < k := by rcases Nat.eq_zero_or_pos k with h0 | h0; · subst h0; omega
                               · exact h0
      obtain ⟨c, hc⟩ : Nat.gcd T (6 * M) ∣ 6 * k :=
        Nat.dvd_of_mul_dvd_mul_right hr.pos (by rw [show 6 * k * r = 6 * M by rw [hk]; ring]; exact hrd)
      exact hdiv k hkpos r hr hk (by have := hg.mul c; rwa [mul_comm, ← hc] at this)
    rcases (hr.dvd_mul).mp hr' with h' | h'
    · have h6' : r ∣ 2 * 3 := h'
      rcases (hr.dvd_mul).mp h6' with h'' | h''
      · have hr2 := (Nat.prime_dvd_prime_iff_eq hr Nat.prime_two).mp h''
        subst hr2
        obtain ⟨c, hc⟩ : Nat.gcd T (6 * M) ∣ 3 * M :=
          Nat.dvd_of_mul_dvd_mul_right (by norm_num : 0 < 2) (by rw [show 3 * M * 2 = 6 * M by ring]; exact hrd)
        exact h3M (by have := hg.mul c; rwa [mul_comm, ← hc] at this)
      · have hr3 := (Nat.prime_dvd_prime_iff_eq hr Nat.prime_three).mp h''
        subst hr3
        by_cases h3 : 3 ∣ M
        · exact case_M h3
        · obtain ⟨c, hc⟩ : Nat.gcd T (6 * M) ∣ 2 * M :=
            Nat.dvd_of_mul_dvd_mul_right (by norm_num : 0 < 3) (by rw [show 2 * M * 3 = 6 * M by ring]; exact hrd)
          exact h2M' h3 (by have := hg.mul c; rwa [mul_comm, ← hc] at this)
    · exact case_M h'
  · rintro ⟨k, rfl⟩
    rw [mul_comm]; exact (q_period_all M).mul k

/-- T is the period: the least positive period. -/
def IsLeastPeriod (x : ℕ → ℕ) (l T : ℕ) : Prop :=
  0 < T ∧ IsPeriod x l T ∧ ∀ T', 0 < T' → IsPeriod x l T' → T ≤ T'

theorem IsLeastPeriod.dvd {x : ℕ → ℕ} {l T U : ℕ} (h : IsLeastPeriod x l T) (hU : IsPeriod x l U) :
    T ∣ U := by
  have hg := IsPeriod.gcd T U h.2.1 hU
  have hpos : 0 < Nat.gcd T U := Nat.gcd_pos_of_pos_left U h.1
  have hle := h.2.2 _ hpos hg
  have := Nat.le_of_dvd h.1 (Nat.gcd_dvd_left T U)
  have e : Nat.gcd T U = T := le_antisymm this hle
  exact e ▸ Nat.gcd_dvd_right T U

/-- Schalm's sequence: Q 0 = 0, Q 1 = 1, Q 2 = 1, Q 3 = 3, …, that is ours with a 0 in front. -/
def Q : ℕ → ℕ
  | 0 => 0
  | n + 1 => q n

theorem Q_period_of_q {M T : ℕ} (h : IsPeriod Q M T) : IsPeriod q M T := fun n => by
  have := h (n + 1)
  rwa [show n + 1 + T = (n + T) + 1 by ring] at this

theorem dvd_q_pred (M k : ℕ) (hM : 0 < M) (hk : 0 < k) : M ∣ q (3 * M * k - 1) := by
  obtain ⟨m, rfl⟩ : ∃ m, M = m + 1 := ⟨M - 1, by omega⟩
  obtain ⟨j, rfl⟩ : ∃ j, k = j + 1 := ⟨k - 1, by omega⟩
  induction j with
  | zero => rw [show 3 * (m + 1) * (0 + 1) - 1 = 3 * m + 2 by omega]; exact dvd_q_b m
  | succ j ih =>
    have ih' := ih (by omega)
    have hs := q_shift (m + 1) (3 * (m + 1) * (j + 1) - 1)
    rw [show 3 * (m + 1) * (j + 1) - 1 + 3 * (m + 1) = 3 * (m + 1) * (j + 1 + 1) - 1 by
      have : 0 < 3 * (m + 1) * (j + 1) := by positivity
      rw [show 3 * (m + 1) * (j + 1 + 1) = 3 * (m + 1) * (j + 1) + 3 * (m + 1) by ring]; omega] at hs
    have h1 : ((m + 1 : ℕ) : ℤ) ∣ (q (3 * (m + 1) * (j + 1) - 1) : ℤ) := by exact_mod_cast ih'
    obtain ⟨c, hc⟩ := hs
    obtain ⟨d, hd⟩ := h1
    have h2 : ((m + 1 : ℕ) : ℤ) ∣ (q (3 * (m + 1) * (j + 1 + 1) - 1) : ℤ) :=
      ⟨c + (-1) ^ (m + 1) * d, by linear_combination hc + (-1) ^ (m + 1) * hd⟩
    exact_mod_cast h2

theorem Q_period_of_mul {M k : ℕ} (hM : 0 < M) (h : IsPeriod q M (3 * M * k)) :
    IsPeriod Q M (3 * M * k) := by
  intro n
  rcases n with _ | n
  · rcases Nat.eq_zero_or_pos k with rfl | hk
    · simp [Nat.ModEq.refl]
    · have hd := dvd_q_pred M k hM hk
      have hpos : 0 < 3 * M * k := by positivity
      obtain ⟨t, ht⟩ : ∃ t, 3 * M * k = t + 1 := ⟨3 * M * k - 1, by omega⟩
      rw [zero_add, ht]
      show q t ≡ 0 [MOD M]
      rw [show t = 3 * M * k - 1 by omega]
      exact (Nat.modEq_zero_iff_dvd).mpr hd
  · have := h n
    rw [show n + 1 + 3 * M * k = (n + 3 * M * k) + 1 by ring]
    exact this

/-- Schalm's Period Conjecture (a): for every odd M > 1 the period of Q modulo M is exactly 6M. -/
theorem schalm_period_odd {M : ℕ} (hM : Odd M) (h1 : 1 < M) : IsLeastPeriod Q M (6 * M) := by
  refine ⟨by omega, ?_, fun T' hT' h' => ?_⟩
  · have := Q_period_of_mul (M := M) (k := 2) (by omega) (by rw [show 3 * M * 2 = 6 * M by ring]; exact q_period_all M)
    rwa [show 3 * M * 2 = 6 * M by ring] at this
  · exact Nat.le_of_dvd hT' ((q_period_iff_odd hM h1 T').mp (Q_period_of_q h'))

/-- Schalm's Period Conjecture (b): for every even M > 0 the period of Q modulo M divides 3M. -/
theorem schalm_period_even {M T : ℕ} (hM : Even M) (h0 : 0 < M) (hT : IsLeastPeriod Q M T) :
    T ∣ 3 * M := by
  have := Q_period_of_mul (M := M) (k := 1) h0 (by rw [mul_one]; exact q_period_even hM)
  rw [mul_one] at this
  exact hT.dvd this

end Rhythm.E
