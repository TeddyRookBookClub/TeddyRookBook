#!/usr/bin/env python3
"""
c24_round4_verify.py -- Independent numerical verification of Round 4 theorems
for *The Rhythm of Numbers*:
  1. Matching lower tail & moment bounds for nu (Kronecker-interlacing compression
     V^T G_m V = lambda_max(G_N) * G_{S_m} and V^T M_m V = (1/lambda_min(G_N)) * M_{S_m}).
  2. Strict universal KMS ratio inequality (1/lambda_min(K_p^(k))) / lambda_max(K_p^(k)) > 1
     for all k >= 2 and r in (0, 1), via exact half-angle secular equations.
  3. Complete modular palindromes and forced divisibilities for e's numerators
     p_{3k+1}(e) and p_{3k}(e) (including 2 | p_{6j}, 3 | p_{9j+1}, gcd(p_{3k+1}, 770) = 1,
     gcd(p_{3k}, 105) = 1).
"""
import math
import numpy as np


def primes_up_to(n):
    sieve = [True] * (n + 1)
    for i in range(2, int(n ** 0.5) + 1):
        if sieve[i]:
            for j in range(i * i, n + 1, i):
                sieve[j] = False
    return [i for i in range(2, n + 1) if sieve[i]]


def vp(n, p):
    e = 0
    while n % p == 0:
        n //= p
        e += 1
    return e


def build_G(S):
    n = len(S)
    G = np.zeros((n, n))
    for i, a in enumerate(S):
        for j, b in enumerate(S):
            G[i, j] = math.gcd(a, b) / math.sqrt(a * b)
    return G


def build_M(S, primes):
    n = len(S)
    M = np.ones((n, n))
    for p in primes:
        exps = [vp(a, p) for a in S]
        if max(exps) == 0:
            continue
        for i in range(n):
            ei = exps[i]
            for j in range(n):
                ej = exps[j]
                if ei == ej:
                    if ei > 0:
                        M[i, j] *= (p + 1) / (p - 1)
                elif abs(ei - ej) == 1:
                    if min(ei, ej) == 0:
                        M[i, j] *= 1.0 / math.sqrt(p - 1)
                    else:
                        M[i, j] *= math.sqrt(p) / (p - 1)
                else:
                    M[i, j] = 0.0
    return M


def verify_kronecker_interlacing():
    print("[1] Verifying Kronecker-interlacing lower tail bounds...")
    for N, m in [(6, 120), (10, 200), (12, 240)]:
        D = list(range(1, N + 1))
        ps_N = primes_up_to(N)
        ps_m = primes_up_to(m)
        S_m = [c for c in range(1, m // N + 1) if all(c % p != 0 for p in ps_N)]

        G_m = build_G(list(range(1, m + 1)))
        G_D = build_G(D)
        G_S = build_G(S_m)
        ev_D, evec_D = np.linalg.eigh(G_D)
        lmax_D, v_D = ev_D[-1], evec_D[:, -1]

        V = np.zeros((m, len(S_m)))
        for col, c in enumerate(S_m):
            for idx_d, d in enumerate(D):
                V[c * d - 1, col] = v_D[idx_d]
        assert np.allclose(V.T @ V, np.eye(len(S_m)), atol=1e-12)
        err_G = np.max(np.abs(V.T @ G_m @ V - lmax_D * G_S))
        assert err_G < 1e-12, f"G compression error {err_G}"

        ev_Gm = np.linalg.eigvalsh(G_m)
        ev_A = np.linalg.eigvalsh(lmax_D * G_S)
        assert np.sum(ev_Gm >= 0.5 * lmax_D) >= np.sum(ev_A >= 0.5 * lmax_D)

        M_m = build_M(list(range(1, m + 1)), ps_m)
        M_D = build_M(D, ps_N)
        M_S = build_M(S_m, [p for p in ps_m if p > N])
        ev_MD, evec_MD = np.linalg.eigh(M_D)
        lmax_MD, v_MD = ev_MD[-1], evec_MD[:, -1]
        assert abs(lmax_MD - 1.0 / ev_D[0]) < 1e-11

        VM = np.zeros((m, len(S_m)))
        for col, c in enumerate(S_m):
            for idx_d, d in enumerate(D):
                VM[c * d - 1, col] = v_MD[idx_d]
        err_M = np.max(np.abs(VM.T @ M_m @ VM - lmax_MD * M_S))
        assert err_M < 1e-11, f"M compression error {err_M}"

        ev_Mm = np.linalg.eigvalsh(M_m)
        ev_AM = np.linalg.eigvalsh(lmax_MD * M_S)
        assert np.sum(ev_Mm >= 0.5 * lmax_MD) >= np.sum(ev_AM >= 0.5 * lmax_MD)
        print(f"    N={N:2d}, m={m:3d}, |S_m|={len(S_m):2d}: err_G={err_G:.2e}, err_M={err_M:.2e}, interlacing OK")


def verify_kms_strict_inequality():
    print("[2] Verifying strict universal KMS ratio inequality (all k >= 2, r in (0,1))...")
    max_err_eq = 0.0
    max_err_ratio = 0.0
    min_gap = 1e9
    for k in [2, 3, 4, 5, 7, 10, 20, 40]:
        for r in [0.05, 0.25, 1.0 / math.sqrt(5), 1.0 / math.sqrt(3), 1.0 / math.sqrt(2), 0.9]:
            idx = np.arange(k)
            K = r ** np.abs(idx[:, None] - idx[None, :])
            ev = np.linalg.eigvalsh(K)
            lmin, lmax = ev[0], ev[-1]
            ratio = 1.0 / (lmin * lmax)
            assert ratio > 1.0, f"ratio <= 1 at k={k}, r={r}"

            mu1 = (1.0 - r * r) / lmax
            muk = (1.0 - r * r) / lmin
            t1 = math.acos(max(-1.0, min(1.0, (1.0 + r * r - mu1) / (2.0 * r))))
            p1 = math.acos(max(-1.0, min(1.0, (muk - 1.0 - r * r) / (2.0 * r))))

            alpha = (1.0 + r) / (1.0 - r)
            # Equivalent cos/sin form avoids tan(x) blowup near pi/2:
            e1 = abs(alpha * math.sin(k * t1 / 2.0) * math.sin(t1 / 2.0) -
                     math.cos(k * t1 / 2.0) * math.cos(t1 / 2.0))
            e2 = abs(math.sin(k * p1 / 2.0) * math.sin(p1 / 2.0) -
                     alpha * math.cos(k * p1 / 2.0) * math.cos(p1 / 2.0))
            max_err_eq = max(max_err_eq, e1, e2)
            assert e1 < 1e-10 and e2 < 1e-10

            assert 0.0 < t1 < math.pi / (k + 1) < p1 < math.pi / k
            gap = math.pi - (k * t1 + p1)
            min_gap = min(min_gap, gap)
            assert gap > 0.0

            formula = (math.cos(t1 / 2.0) * math.cos(p1 / 2.0) /
                       (math.sin(k * t1 / 2.0) * math.sin(k * p1 / 2.0))) ** 2
            err_r = abs(ratio - formula)
            max_err_ratio = max(max_err_ratio, err_r)
            assert err_r < 1e-8

    print(f"    All 48 (k, r) pairs passed: max half-angle err={max_err_eq:.2e}, "
          f"max ratio formula err={max_err_ratio:.2e}, min(pi - (k*t1+p1))={min_gap:.5f}")


def verify_e_numerator_palindromes():
    print("[3] Verifying e numerator palindromes and forced divisibilities...")
    N = 1000
    p_prev, p_curr = 1, 2
    ps = [p_curr]
    for n in range(1, N + 1):
        a = 2 * ((n + 1) // 3) if n % 3 == 2 else 1
        p_prev, p_curr = p_curr, a * p_curr + p_prev
        ps.append(p_curr)

    # Forced divisibilities: 2 | p_{6j} and 3 | p_{9j+1}
    assert all(ps[6 * j] % 2 == 0 for j in range(N // 6))
    assert all(ps[9 * j + 1] % 3 == 0 for j in range((N - 1) // 9))
    # Coprimality: gcd(p_{3k+1}, 770) = 1 and gcd(p_{3k}, 105) = 1
    assert all(math.gcd(ps[3 * k + 1], 770) == 1 for k in range((N - 1) // 3))
    assert all(math.gcd(ps[3 * k], 105) == 1 for k in range(N // 3))

    # Exact palindromes for ALL M (both even and odd) up to 200
    for M in range(2, 200):
        ok0 = all(ps[3 * ((M - 2 - k) % M)] % M == ps[3 * k] % M for k in range(M))
        assert ok0, f"p_3k palindrome failed at M={M}"
        if M >= 3:
            ok1 = all(ps[3 * ((M - 3 - k) % M) + 1] % M == ps[3 * k + 1] % M for k in range(M))
            assert ok1, f"p_3k+1 palindrome failed at M={M}"

    print("    Verified 2|p_{6j}, 3|p_{9j+1}, gcd(p_{3k+1},770)=1, gcd(p_{3k},105)=1, "
          "and both palindromes for all 2 <= M < 200.")


if __name__ == "__main__":
    verify_kronecker_interlacing()
    verify_kms_strict_inequality()
    verify_e_numerator_palindromes()
    print("ALL ROUND 4 RHYTHM CHECKS PASSED.")
