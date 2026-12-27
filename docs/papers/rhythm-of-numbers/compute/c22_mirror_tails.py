#!/usr/bin/env python3
"""Independent verification and macro generation for Phase 2 Round 2 math upgrades:
1. Tridiagonal tensor-product mirror form M_S isospectral to G_S^{-1} (prop:18tridiag).
2. Exact KMS deficit asymmetry on single-prime chains K_p^{(k)} (thm:18kms).
3. Damped spectral Euler-product bounds and grand-canonical ratio rho(sigma) (prop:18euler-ub).
4. Trace-to-spectral-radius inequality F_k(p) <= lambda_max(K_p(1/k))^k and tail bounds (thm:th-tails).
"""
import math
import sys
import numpy as np
from scipy.linalg import eigh_tridiagonal


def primes_up_to(n: int) -> np.ndarray:
    sieve = np.ones(n + 1, dtype=bool)
    sieve[:2] = False
    for i in range(2, int(n**0.5) + 1):
        if sieve[i]:
            sieve[i * i :: i] = False
    return np.nonzero(sieve)[0]


def factor_exps(n: int) -> dict[int, int]:
    d: dict[int, int] = {}
    x = n
    p = 2
    while p * p <= x:
        while x % p == 0:
            d[p] = d.get(p, 0) + 1
            x //= p
        p += 1
    if x > 1:
        d[x] = d.get(x, 0) + 1
    return d


def L_p_entry(p: int, i: int, j: int) -> float:
    if i == 0 and j == 0:
        return 1.0
    if i == j:
        return (p + 1.0) / (p - 1.0)
    if abs(i - j) == 1:
        if min(i, j) == 0:
            return 1.0 / math.sqrt(p - 1.0)
        return math.sqrt(p) / (p - 1.0)
    return 0.0


def build_G_on_set(S: list[int]) -> np.ndarray:
    arr = np.array(S, dtype=np.int64)
    g = np.gcd.outer(arr, arr)
    return g / np.sqrt(np.outer(arr, arr))


def build_M_on_set(S: list[int]) -> np.ndarray:
    exps = [factor_exps(n) for n in S]
    n = len(S)
    M = np.zeros((n, n))
    for i in range(n):
        ea = exps[i]
        for j in range(i, n):
            eb = exps[j]
            ps = set(ea.keys()) | set(eb.keys())
            val = 1.0
            for p in ps:
                va = ea.get(p, 0)
                vb = eb.get(p, 0)
                if abs(va - vb) > 1:
                    val = 0.0
                    break
                val *= L_p_entry(p, va, vb)
            M[i, j] = M[j, i] = val
    return M


def lmax_K_sigma(p: int, sigma: float, dim: int) -> float:
    idx = np.arange(dim)
    K = p ** (
        -0.5 * np.abs(idx[:, None] - idx[None, :])
        - 0.5 * sigma * (idx[:, None] + idx[None, :])
    )
    return float(np.linalg.eigvalsh(K)[-1])


def lmax_L_sigma(p: int, sigma: float, dim: int) -> float:
    d = np.empty(dim)
    d[0] = 1.0
    i = np.arange(1, dim)
    d[1:] = ((p + 1.0) / (p - 1.0)) * (p ** (-sigma * i))
    e = np.empty(dim - 1)
    e[0] = (1.0 / math.sqrt(p - 1.0)) * (p ** (-0.5 * sigma))
    j = np.arange(1, dim - 1)
    e[1:] = (math.sqrt(p) / (p - 1.0)) * (p ** (-0.5 * sigma * (2 * j + 1)))
    return float(
        eigh_tridiagonal(d, e, eigvals_only=True, select="i", select_range=(dim - 1, dim - 1))[0]
    )


def compute_euler_products(sigma: float, ps: np.ndarray) -> tuple[float, float, float, float, float]:
    """Return (log_K, log_L, d_small, d_mid, d_big) over primes ps."""
    log_K = 0.0
    log_L = 0.0
    d_small = 0.0
    d_mid = 0.0
    d_big = 0.0
    ps_small = ps[ps <= 5000]
    ps_large = ps[ps > 5000].astype(np.float64)

    for p_np in ps_small:
        p = int(p_np)
        if p <= 29:
            dim = min(160, max(50, int(6.0 / (sigma * math.log(p))) + 15))
        elif p <= 500:
            dim = min(80, max(16, int(4.0 / (sigma * math.log(p))) + 8))
        else:
            dim = 6
        lk = lmax_K_sigma(p, sigma, dim)
        ll = lmax_L_sigma(p, sigma, dim)
        log_K += math.log(lk)
        log_L += math.log(ll)
        diff = math.log(ll / lk)
        if p <= 29:
            d_small += diff
        elif p <= 500:
            d_mid += diff
        else:
            d_big += diff

    if len(ps_large) > 0:
        ps_m = ps_large ** (-sigma)
        lk_arr = 0.5 * ((1.0 + ps_m) + np.sqrt((1.0 - ps_m) ** 2 + 4.0 * ps_m / ps_large))
        dL_arr = (ps_large + 1.0) / (ps_large - 1.0) * ps_m
        ll_arr = 0.5 * ((1.0 + dL_arr) + np.sqrt((1.0 - dL_arr) ** 2 + 4.0 * ps_m / (ps_large - 1.0)))
        log_K += float(np.sum(np.log(lk_arr)))
        log_L += float(np.sum(np.log(ll_arr)))
        d_big += float(np.sum(np.log(ll_arr / lk_arr)))

    return log_K, log_L, d_small, d_mid, d_big


def main() -> None:
    out_path = sys.argv[1] if len(sys.argv) > 1 else "c22_mirror_tails.tex"
    macros: list[tuple[str, str]] = []

    # ------------------------------------------------------------------
    # 1. Verify prop:18tridiag (M_S isospectral to G_S^{-1})
    # ------------------------------------------------------------------
    max_err_intervals = 0.0
    for m in [20, 50, 100]:
        S = list(range(1, m + 1))
        G = build_G_on_set(S)
        M = build_M_on_set(S)
        eGinv = np.sort(1.0 / np.linalg.eigvalsh(G))
        eM = np.sort(np.linalg.eigvalsh(M))
        err = float(np.max(np.abs(eGinv - eM)))
        max_err_intervals = max(max_err_intervals, err)
        assert err < 1e-11, f"Isospectrality failed at m={m}: {err}"

    # Also test 5-smooth numbers up to 1000 (a non-interval divisor-closed set)
    smooth5 = []
    for a in range(10):
        for b in range(7):
            for c in range(5):
                val = (2**a) * (3**b) * (5**c)
                if val <= 1000:
                    smooth5.append(val)
    smooth5.sort()
    G_sm = build_G_on_set(smooth5)
    M_sm = build_M_on_set(smooth5)
    err_sm = float(np.max(np.abs(np.sort(1.0 / np.linalg.eigvalsh(G_sm)) - np.sort(np.linalg.eigvalsh(M_sm)))))
    assert err_sm < 1e-11, f"Smooth-set isospectrality failed: {err_sm}"

    macros.append(("MirMaxErr", f"{max(max_err_intervals, err_sm):.1e}".replace("e-0", "e-")))
    macros.append(("MirSmoothN", str(len(smooth5))))

    # ------------------------------------------------------------------
    # 2. Verify thm:18kms (KMS deficit theorem) and build table
    # ------------------------------------------------------------------
    kms_rows = []
    for p in [2, 3, 5, 7]:
        r = p ** (-0.5)
        Mp = (1.0 + r) / (1.0 - r)
        Mp2 = Mp**2
        c_rat = 4.0 * math.pi**2 * p / (p - 1.0) ** 2

        res = {}
        for k in [24, 400]:
            idx = np.arange(k)
            K = r ** np.abs(idx[:, None] - idx[None, :])
            ev = np.linalg.eigvalsh(K)
            lmax = float(ev[-1])
            linv = float(1.0 / ev[0])
            d_top = Mp - lmax
            d_bot = Mp - linv
            res[k] = (d_top, d_bot, d_top / d_bot, k * k * (linv / lmax - 1.0))

        assert abs(res[400][2] - Mp2) / Mp2 < 0.04
        assert abs(res[400][3] - c_rat) / c_rat < 0.04

        kms_rows.append(
            f"${p}$ & ${Mp:.3f}$ & ${Mp2:.2f}$ & ${res[24][2]:.2f}$ & ${res[400][2]:.2f}$ & ${c_rat:.2f}$ & ${res[400][3]:.2f}$ \\\\"
        )
        if p == 2:
            macros.append(("KmsMTwoSq", f"{Mp2:.2f}"))
            macros.append(("KmsTwoDefRatio", f"{res[24][2]:.1f}"))
        elif p == 3:
            macros.append(("KmsMThreeSq", f"{Mp2:.2f}"))
        elif p == 5:
            macros.append(("KmsMFiveSq", f"{Mp2:.2f}"))
        elif p == 7:
            macros.append(("KmsMSevenSq", f"{Mp2:.2f}"))

    macros.append(("KmsTable", "\n".join(kms_rows)))

    # ------------------------------------------------------------------
    # 3. Verify prop:18euler-ub and grand-canonical ratio rho(sigma)
    # ------------------------------------------------------------------
    P_MAX = 200000
    ps = primes_up_to(P_MAX)
    sigma_list = [0.5, 0.3, 0.2, 0.15, 0.10, 0.05, 0.02, 0.01, 0.005]
    rho_rows = []
    rho_peak = 0.0
    sigma_peak = 0.0
    for s in sigma_list:
        lk, ll, ds, dm, db = compute_euler_products(s, ps)
        rho = math.exp(ll - lk)
        if rho > rho_peak:
            rho_peak = rho
            sigma_peak = s
        rho_rows.append(
            f"${s:.3f}$ & ${lk:.3f}$ & ${ll:.3f}$ & ${ds:.3f}$ & ${dm:.3f}$ & ${db:.3f}$ & ${rho:.3f}$ \\\\"
        )
        if s == 0.005:
            macros.append(("RhoMinVal", f"{rho:.3f}"))

    macros.append(("RhoPeakVal", f"{rho_peak:.3f}"))
    macros.append(("RhoPeakSigma", f"{sigma_peak:.2f}"))
    macros.append(("RhoTable", "\n".join(rho_rows)))

    # Rigorous Euler-product upper bound at m = 10^4 and m = 10^6 using Rosser-Schoenfeld
    # prime tail bound: for p > P_MAX = 200000 and s >= 0.10, p^s > 3.38 > 2 * M_p (M_p < 1.005),
    # so log lambda_max <= 1 / ((p-1)(p^s - M_p)) <= 1.5 / p^{1+s}, and
    # sum_{p > P} p^{-1-s} <= 1.25506 * (1 + s) / (s * P^s * ln P).
    sig_grid = np.geomspace(0.10, 0.45, 36)
    lks = []
    lls = []
    for s_np in sig_grid:
        s = float(s_np)
        lk, ll, _, _, _ = compute_euler_products(s, ps)
        tail_ub = 1.5 * 1.25506 * (1.0 + s) / (s * (P_MAX**s) * math.log(P_MAX))
        lks.append(lk + tail_ub)
        lls.append(ll + tail_ub)
    lks_arr = np.array(lks)
    lls_arr = np.array(lls)

    ub_k_4 = float(np.min(np.exp(sig_grid * math.log(1e4) + lks_arr)))
    ub_l_4 = float(np.min(np.exp(sig_grid * math.log(1e4) + lls_arr)))
    ub_k_6 = float(np.min(np.exp(sig_grid * math.log(1e6) + lks_arr)))
    ub_l_6 = float(np.min(np.exp(sig_grid * math.log(1e6) + lls_arr)))

    macros.append(("EulerUbKFour", f"{ub_k_4:.1f}"))
    macros.append(("EulerUbLFour", f"{ub_l_4:.1f}"))
    macros.append(("EulerUbKSix", f"{ub_k_6:.1f}"))
    macros.append(("EulerUbLSix", f"{ub_l_6:.1f}"))

    # ------------------------------------------------------------------
    # 4. Verify thm:th-tails: F_k(p) = (1-1/p) tr(K_p(1/k)^k) <= lmax(K_p(1/k))^k
    # ------------------------------------------------------------------
    for p in [2, 3, 5, 7, 11, 29]:
        for k in [2, 3, 4, 6, 10]:
            dim = min(200, max(30, int(12 * k / math.log(p)) + 15))
            idx = np.arange(dim)
            T = p ** (-0.5 * np.abs(idx[:, None] - idx[None, :]) - (idx[:, None] + idx[None, :]) / (2.0 * k))
            ev = np.linalg.eigvalsh(T)
            fk = (1.0 - 1.0 / p) * float(np.sum(ev**k))
            assert fk <= float(ev[-1] ** k) * (1.0 + 1e-12)

            d = ((p + 1.0) / (p - 1.0)) * (p ** (-idx / k))
            e = (math.sqrt(p) / (p - 1.0)) * (p ** (-(2 * np.arange(dim - 1) + 1) / (2.0 * k)))
            evL = eigh_tridiagonal(d, e, eigvals_only=True)
            fkL = (1.0 - 1.0 / p) * float(np.sum(evL**k))
            assert fkL <= float(evL[-1] ** k) * (1.0 + 1e-12)

    with open(out_path, "w", encoding="utf-8") as f:
        f.write("% Generated by compute/c22_mirror_tails.py -- do not edit by hand.\n")
        for name, val in macros:
            f.write(f"\\newcommand{{\\{name}}}{{{val}}}\n")

    print(f"All assertions PASSED. Wrote {len(macros)} macros to {out_path}.")
    for name, val in macros:
        if "\n" not in val:
            print(f"  \\{name} = {val}")


if __name__ == "__main__":
    main()
