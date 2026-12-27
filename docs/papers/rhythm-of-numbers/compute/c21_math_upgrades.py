"""Verification and macro generation for the December 2026 math upgrades (Chapter 17 updates):
1. Complete integer moment theorem for C_m and G_m, closing the Fatou-lemma gap on
   int lambda^{-1} d(nu) = kappa and int ln(lambda) d(nu) = sum (1/p) ln(1 - 1/p),
   plus exact second inverse moment kappa_2 and third moment M_3.
2. Exact expectation theorem for prime intermediate denominators (semi-convergents).
3. Palindrome symmetry of q_{3k+1}(e) mod M for odd M, even zero multiplicity,
   gcd(q_{3k+1}(e), 30) = 1, and independent recomputation of the 3.4 local factor.

Runs with standard library + numpy (no mpmath required).
"""
import json
import math
import os
import random
from fractions import Fraction
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.join(HERE, 'out')
GEN_DIR = os.path.join(HERE, '..', 'paper', 'gen')


def primes_up_to(N):
    s = bytearray([1]) * (N + 1)
    s[0] = s[1] = 0
    for p in range(2, int(N ** 0.5) + 1):
        if s[p]:
            s[p * p:N + 1:p] = bytearray(len(range(p * p, N + 1, p)))
    return [i for i, v in enumerate(s) if v], s


def sieve_phi_mu_spf(N):
    phi = list(range(N + 1))
    mu = [1] * (N + 1)
    spf = list(range(N + 1))
    for p in range(2, N + 1):
        if spf[p] == p:
            for m in range(p, N + 1, p):
                if spf[m] == m:
                    spf[m] = p
                phi[m] -= phi[m] // p
                mu[m] = -mu[m]
            for m in range(p * p, N + 1, p * p):
                mu[m] = 0
    return phi, mu, spf


def exact_inv2_traces(m):
    phi, mu, spf = sieve_phi_mu_spf(m)
    primes_of = [[] for _ in range(m + 1)]
    for n in range(2, m + 1):
        x = n
        while x > 1:
            p = spf[x]
            primes_of[n].append(p)
            while x % p == 0:
                x //= p
    sqfree = [n for n in range(1, m + 1) if mu[n] != 0]
    trG = 0.0
    trC = 0.0
    gcd = math.gcd
    # u = v = 1
    for d in range(1, m + 1):
        prod1 = float(d)
        pow2 = 1.0
        for p in primes_of[d]:
            prod1 *= (1.0 + 1.0 / p)
            pow2 *= 2.0
        denom = float(phi[d]) * float(phi[d])
        trG += (prod1 * prod1) / denom
        if d >= 2:
            diff = prod1 - pow2
            trC += (diff * diff) / denom
    # u < v, coprime squarefree
    for idx_v, v in enumerate(sqfree):
        if v == 1:
            continue
        D_max = m // v
        if D_max == 0:
            break
        for u in sqfree[:idx_v]:
            if gcd(u, v) != 1:
                continue
            uv = u * v
            for d in range(1, D_max + 1):
                prod1 = float(d)
                pow2 = 1.0
                for p in primes_of[d]:
                    if uv % p != 0:
                        prod1 *= (1.0 + 1.0 / p)
                        pow2 *= 2.0
                denom = float(phi[d * u]) * float(phi[d * v])
                trG += 2.0 * (prod1 * prod1) / denom
                if d * u >= 2:
                    diff = prod1 - pow2
                    trC += 2.0 * (diff * diff) / denom
    return trG / m, trC / (m - 1)


def direct_matrix_moments(m):
    idx = np.arange(1, m + 1, dtype=np.int64)
    g = np.gcd.outer(idx, idx).astype(np.float64)
    s = np.sqrt(idx.astype(np.float64))
    G = g / np.outer(s, s)
    G2 = G @ G
    trG3 = float(np.sum(G2 * G)) / m

    idxC = idx[1:]
    sC = np.sqrt((idxC - 1).astype(np.float64))
    C = (g[1:, 1:] - 1.0) / np.outer(sC, sC)
    C2 = C @ C
    trC3 = float(np.sum(C2 * C)) / (m - 1)

    trG_inv2 = None
    trC_inv2 = None
    if m <= 400:
        eG = np.linalg.eigvalsh(G)
        eC = np.linalg.eigvalsh(C)
        trG_inv2 = float(np.mean(1.0 / (eG ** 2)))
        trC_inv2 = float(np.mean(1.0 / (eC ** 2)))
    return trG3, trC3, trG_inv2, trC_inv2


def compute_part1(ps):
    # 1. Verify exact double-sum formulas against dense eigenvalues at m = 50, 100, 200, 400
    max_err_G = 0.0
    max_err_C = 0.0
    rows = []
    for m in [50, 100, 200, 400, 1000, 2000]:
        g_inv2, c_inv2 = exact_inv2_traces(m)
        trG3, trC3, g_dir, c_dir = direct_matrix_moments(m)
        if g_dir is not None:
            max_err_G = max(max_err_G, abs(g_inv2 - g_dir))
            max_err_C = max(max_err_C, abs(c_inv2 - c_dir))
        rows.append((m, g_inv2, c_inv2, trG3, trC3))
    assert max_err_G < 1e-10, f"G_m^-2 mismatch: {max_err_G}"
    assert max_err_C < 1e-10, f"C_m^-2 mismatch: {max_err_C}"

    # 2. Compute kappa, E, S(M) to M = 8000, and analytical tail
    E = 1.0
    kappa = 1.0
    c_h = 1.0
    c_v = 1.0
    for p in ps:
        E *= 1.0 + 4.0 / ((p - 1) ** 2)
        kappa *= 1.0 + 2.0 / (p * (p - 1))
        hp = (p * p - p + 1.0) / (p * ((p - 1) ** 2 + 4.0))
        c_h *= (1.0 - 1.0 / p) * (1.0 + hp)
        c_v *= (1.0 - 1.0 / p) * (1.0 + hp / (1.0 + hp))
    tail_coeff = 2.0 * c_h * c_v

    M = 8000
    _, mu, spf = sieve_phi_mu_spf(M)
    h = [0.0] * (M + 1)
    h[1] = 1.0
    for n in range(2, M + 1):
        if mu[n] == 0:
            continue
        p = spf[n]
        h[n] = h[n // p] * (p * p - p + 1.0) / (p * ((p - 1) ** 2 + 4.0))
    sqfree = [n for n in range(1, M + 1) if mu[n] != 0]

    S_vals = {}
    S = 1.0
    cps = [2000, 4000, 8000]
    cp_i = 0
    gcd = math.gcd
    for idx_v, v in enumerate(sqfree):
        if v == 1:
            continue
        while cp_i < len(cps) and v > cps[cp_i]:
            S_vals[cps[cp_i]] = S
            cp_i += 1
        inner = 0.0
        for u in sqfree[:idx_v]:
            if gcd(u, v) == 1:
                inner += h[u]
        S += 2.0 * (h[v] / v) * inner
    while cp_i < len(cps):
        S_vals[cps[cp_i]] = S
        cp_i += 1

    # Add leading tail + Richardson O(1/M) refinement from M=4000 and M=8000
    k2_4000 = E * (S_vals[4000] + tail_coeff * (math.log(4000) + 1.0) / 4000.0)
    k2_8000 = E * (S_vals[8000] + tail_coeff * (math.log(8000) + 1.0) / 8000.0)
    k2_extrap = 2.0 * k2_8000 - k2_4000
    var_inv = k2_extrap - kappa * kappa

    return {
        'max_err_G': max_err_G,
        'max_err_C': max_err_C,
        'E': E,
        'kappa': kappa,
        'S_8000': S_vals[8000],
        'k2_8000_raw': E * S_vals[8000],
        'k2_8000_tail': k2_8000,
        'k2_extrap': k2_extrap,
        'var_inv': var_inv,
        'rows': rows,
    }


def compute_part2(ps, is_p):
    # 1. Exact rational verification for 2 <= q <= 25
    q_max = 25
    enum_vals = [Fraction(0)] * (q_max + 1)
    stack = [(1, a1) for a1 in range(1, q_max)]
    while stack:
        qm1, qn = stack.pop()
        k = 1
        while qm1 + k * qn <= q_max:
            q = qm1 + k * qn
            enum_vals[q] += Fraction(1, qn * (q + qn))
            k += 1
        a = 1
        while a * qn + qm1 < q_max:
            stack.append((qn, a * qn + qm1))
            a += 1
    for q in range(2, q_max + 1):
        form = sum(Fraction(2, r * (q + r)) for r in range(1, q) if math.gcd(r, q) == 1) - Fraction(1, q + 1)
        assert enum_vals[q] == form, f"Mismatch at q={q}"

    # 2. Exact asymptotic constant B_int
    gamma = 0.5772156649015328606
    M_mertens = 0.261497212847642783755
    def H(n):
        if n < 100:
            return sum(1.0 / k for k in range(1, n + 1))
        return math.log(n) + gamma + 1.0 / (2 * n) - 1.0 / (12 * n * n) + 1.0 / (120 * (n ** 4))

    E_M = gamma + sum(math.log(p) / (p * (p - 1)) for p in ps)
    C_int = sum((2.0 / p) * ((H(p - 1) - math.log(p) - gamma) - (H(2 * p - 1) - H(p) - math.log(2)))
                + (1.0 / p - 1.0 / (p + 1)) for p in ps)
    B_int = -2.0 * E_M + (2.0 * gamma - 2.0 * math.log(2) - 1.0) * M_mertens + C_int

    # 3. Monte Carlo check (10,000 random reals)
    X_list = [100, 500, 1000, 5000]
    X_max = max(X_list)
    exact_exp = {
        X: sum((2.0 / p) * (H(p - 1) - (H(2 * p - 1) - H(p))) - 1.0 / (p + 1)
               for p in range(2, X + 1) if is_p[p])
        for X in X_list
    }
    rng = random.Random(42)
    N_trials = 10000
    counts = {X: np.zeros(N_trials, dtype=np.int64) for X in X_list}
    DEN = 1 << 120
    for t in range(N_trials):
        num = rng.randrange(1, DEN)
        den = DEN
        qm1, q0 = 0, 1
        n = 0
        while num > 0:
            a = den // num
            den, num = num, den - a * num
            if n >= 1:
                max_k = min(a - 1, (X_max - qm1) // q0)
                for k in range(1, max_k + 1):
                    q = qm1 + k * q0
                    if is_p[q]:
                        for X in X_list:
                            if q <= X:
                                counts[X][t] += 1
            q_next = a * q0 + qm1
            if q_next > X_max:
                break
            qm1, q0 = q0, q_next
            n += 1

    sim_rows = []
    for X in X_list:
        mean = float(np.mean(counts[X]))
        se = float(np.std(counts[X], ddof=1) / math.sqrt(N_trials))
        sim_rows.append((X, mean, se, exact_exp[X]))

    return {
        'q_verified_max': q_max,
        'loglog_coeff': 2.0 * gamma - 2.0 * math.log(2) - 1.0,
        'B_int': B_int,
        'N_trials': N_trials,
        'sim_rows': sim_rows,
    }


def compute_part3(ps):
    # 1. Verify Q_{M-3-k} == Q_k (mod M), Q_{M-2} == 1, Q_{M-1} == -1 for ALL odd M in [3, 500]
    for M in range(3, 501, 2):
        # Compute Q_0..Q_{M-1} via Q_{k+1} = (4k+6)Q_k + Q_{k-1}, Q_{-1}=1, Q_0=1
        Q = [0] * M
        Q[0] = 1 % M
        q_m1, q_0 = 1 % M, 1 % M
        for k in range(1, M):
            val = ((4 * (k - 1) + 6) * q_0 + q_m1) % M
            Q[k] = val
            q_m1, q_0 = q_0, val
        assert Q[M - 2] == 1 % M, f"Q_{{M-2}} failed at M={M}"
        assert Q[M - 1] == (M - 1) % M, f"Q_{{M-1}} failed at M={M}"
        for k in range(M - 2):
            assert Q[k] == Q[M - 3 - k], f"Palindrome failed at M={M}, k={k}"

    # 2. Check primes < 10,000 for zeros of Q_k mod l and local product
    ps10k = [p for p in ps if p < 10000]
    prod = 1.0
    prods = {}
    center_zeros = []
    odd_z = []
    zero_free_5_to_10k = 0
    total_5_to_10k = 0
    for l in ps10k:
        if l in (2, 3):
            f1 = 0.0
        else:
            q_m1, q_0 = 1, 1
            zeros = 0
            k_star = (l - 3) // 2
            cval = None
            for k in range(l - 2):
                if k == 0:
                    val = 1
                else:
                    val = ((4 * (k - 1) + 6) * q_0 + q_m1) % l
                    q_m1, q_0 = q_0, val
                if val == 0:
                    zeros += 1
                if k == k_star:
                    cval = val
            if l == 5:
                assert zeros == 0
            if cval == 0:
                center_zeros.append(l)
            if zeros % 2 == 1:
                odd_z.append((l, zeros))
            if zeros == 0:
                zero_free_5_to_10k += 1
            total_5_to_10k += 1
            f1 = zeros / l
        prod *= (1.0 - f1) / (1.0 - 1.0 / l)
        for cp in (100, 1000, 5000, 10000):
            if l <= cp:
                prods[cp] = prod

    assert center_zeros == [79], f"Unexpected center zeros: {center_zeros}"
    assert odd_z == [(79, 1)], f"Unexpected odd zero counts: {odd_z}"

    return {
        'odd_M_verified_max': 499,
        'center_zeros': center_zeros,
        'zero_free_count': zero_free_5_to_10k,
        'primes_5_to_10k': total_5_to_10k,
        'zero_free_pct': 100.0 * zero_free_5_to_10k / total_5_to_10k,
        'prods': prods,
    }


def main():
    ps, is_p = primes_up_to(1000000)
    p1 = compute_part1(ps)
    p2 = compute_part2(ps, is_p)
    p3 = compute_part3(ps)

    results = {'part1': p1, 'part2': p2, 'part3': p3}
    print(json.dumps(results, indent=2))

    # Write TeX macros if paper/gen exists (or to current dir when testing in VM)
    gen_path = os.path.join(GEN_DIR, 'c21_math_upgrades.tex') if os.path.isdir(GEN_DIR) else 'c21_math_upgrades.tex'
    macros = {
        'UpEConst': f"{p1['E']:.4f}",
        'UpKappaTwo': f"{p1['k2_extrap']:.3f}",
        'UpVarInv': f"{p1['var_inv']:.3f}",
        'UpTrCInvTwoTwoK': f"{p1['rows'][-1][2]:.3f}",
        'UpTrGInvTwoTwoK': f"{p1['rows'][-1][1]:.3f}",
        'UpTrCThreeTwoK': f"{p1['rows'][-1][4]:.3f}",
        'UpTrGThreeTwoK': f"{p1['rows'][-1][3]:.3f}",
        'UpInterQMax': str(p2['q_verified_max']),
        'UpInterLogLog': f"{p2['loglog_coeff']:.4f}",
        'UpInterB': f"{p2['B_int']:.4f}",
        'UpInterSimN': f"{p2['N_trials']:,}".replace(',', '{,}'),
        'UpEProdH': f"{p3['prods'][100]:.3f}",
        'UpEProdK': f"{p3['prods'][1000]:.3f}",
        'UpEProdFiveK': f"{p3['prods'][5000]:.3f}",
        'UpEProdTenK': f"{p3['prods'][10000]:.3f}",
        'UpEZeroFreeN': str(p3['zero_free_count']),
        'UpEPrimesTenK': f"{p3['primes_5_to_10k']:,}".replace(',', '{,}'),
        'UpEZeroFreePct': f"{p3['zero_free_pct']:.1f}",
    }
    # Format table rows for matrix moments and intermediate-fraction simulation
    mat_rows = []
    for m, gi2, ci2, g3, c3 in p1['rows']:
        ms = f"{m:,}".replace(',', '{,}')
        mat_rows.append(f"{ms} & {gi2:.3f} & {ci2:.3f} & {g3:.3f} & {c3:.3f} \\\\")
    macros['UpMatTable'] = "\n".join(mat_rows)

    sim_rows = []
    for X, mean, se, ex in p2['sim_rows']:
        Xs = f"{X:,}".replace(',', '{,}')
        sim_rows.append(f"{Xs} & {mean:.3f} & {se:.3f} & {ex:.3f} \\\\")
    macros['UpInterSimTable'] = "\n".join(sim_rows)

    with open(gen_path, 'w') as f:
        f.write('% generated by compute/c21_math_upgrades.py -- do not edit\n')
        for k, v in sorted(macros.items()):
            f.write(f'\\newcommand{{\\{k}}}{{{v}}}\n')
    print(f"\nWrote macros to {gen_path}")


if __name__ == '__main__':
    main()
