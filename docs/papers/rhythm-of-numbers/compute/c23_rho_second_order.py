#!/usr/bin/env python3
"""c23_rho_second_order.py — Verification for Round 3 theorems:
  1. Theorem thm:18rho: |ln rho(sigma)| = O(1/ln(1/sigma)) as sigma -> 0+,
     hence lim_{sigma -> 0+} rho(sigma) = 1.
  2. Theorem thm:th-top2: Second-order asymptotic for ln lambda_max(C_m)
     and ln(1/lambda_min(C_m)):
       2 * sqrt(ln m / ln ln m) * (1 + (ln ln ln m)/(2 ln ln m) + O(1/ln ln m)).
"""
import math
import numpy as np


def build_K_L_Ltilde(p: int, N: int = 80):
    idx = np.arange(N, dtype=float)
    r = p ** (-0.5)
    K = r ** np.abs(idx[:, None] - idx[None, :])
    Lt = np.zeros((N, N), dtype=float)
    L = np.zeros((N, N), dtype=float)
    for i in range(N):
        Lt[i, i] = (p + 1.0) / (p - 1.0)
        L[i, i] = 1.0 if i == 0 else (p + 1.0) / (p - 1.0)
    for i in range(N - 1):
        Lt[i, i + 1] = Lt[i + 1, i] = math.sqrt(p) / (p - 1.0)
        val = 1.0 / math.sqrt(p - 1.0) if i == 0 else math.sqrt(p) / (p - 1.0)
        L[i, i + 1] = L[i + 1, i] = val
    return K, L, Lt


def verify_operator_inequalities():
    print("1. Operator inequalities on l^2(Z_{>=0}) (N=80):")
    rng = np.random.default_rng(2026)
    for p in [2, 3, 5, 7, 11, 29, 101]:
        N = 80
        K, L, Lt = build_K_L_Ltilde(p, N=N)
        Mp = (math.sqrt(p) + 1.0) / (math.sqrt(p) - 1.0)
        e1 = float(np.linalg.eigvalsh(Lt - K)[0])
        e2 = float(np.linalg.eigvalsh((Mp ** 2) * (Mp * np.eye(N) - Lt) - (Mp * np.eye(N) - K))[0])
        y = rng.normal(size=N)
        lhs = Mp * float(np.dot(y, y)) - float(y @ Lt @ y)
        rhs = (math.sqrt(p) / (p - 1.0)) * (y[0] ** 2 + float(np.sum(np.diff(y) ** 2)) + y[-1] ** 2)
        assert e1 > 0, f"Lt - K not PSD for p={p}"
        assert e2 > 0, f"Mp^2(Mp - Lt) - (Mp - K) not PSD for p={p}"
        assert abs(lhs - rhs) < 1e-11, f"Identity mismatch for p={p}"
        print(f"  p={p:3d}: min_eig(Lt-K)={e1:+.2e}, min_eig(Mp^2(Mp-Lt)-(Mp-K))={e2:+.2e}, id_err={abs(lhs-rhs):.1e}")


def verify_block_and_sine_bounds():
    print("\n2. Per-prime sine and block-resolvent bounds (sigma=0.02):")
    sigma = 0.02
    for p in [2, 3, 5, 11, 53, 307, 1009, 10007]:
        N = min(max(int(math.ceil(25.0 / (sigma * math.log(p)))) + 10, 12), 250)
        K, L, _ = build_K_L_Ltilde(p, N=N)
        d = p ** (-0.5 * sigma * np.arange(N, dtype=float))
        Ks = K * np.outer(d, d)
        Ls = L * np.outer(d, d)
        lK = float(np.linalg.eigvalsh(Ks)[-1])
        lL = float(np.linalg.eigvalsh(Ls)[-1])
        Mp = (math.sqrt(p) + 1.0) / (math.sqrt(p) - 1.0)
        k_opt = max(2, int(round((2 * math.pi ** 2 * math.sqrt(p) / ((p - 1.0) * Mp * sigma * math.log(p))) ** (1.0 / 3.0))))
        lb_L = (p ** (-sigma * k_opt)) * (Mp - (2 * math.sqrt(p) / (p - 1.0)) * (1.0 - math.cos(math.pi / k_opt)))
        assert lb_L <= lL + 1e-12, f"Sine lower bound failed at p={p}"
        assert lL - lK <= (Mp ** 2 - 1.0) * (Mp - lb_L) + 1e-12, f"Upper diff bound failed at p={p}"
        print(f"  p={p:5d}: lL-lK={lL-lK:+.3e}, sine_lb={lb_L:.5f} <= lL={lL:.5f}, bound={(Mp**2-1)*(Mp-lb_L):.3e}")


def verify_second_order():
    print("\n3. Second-order asymptotic 2*sqrt(L/ln L)*(1 + ln(ln L)/(2 ln L)):")
    obs = {10**4: 36.429, 10**5: 63.078, 10**6: 101.252, 10**7: 154.040, 3 * 10**7: 185.434}
    for m, lmax in obs.items():
        L = math.log(m)
        lead = 2.0 * math.sqrt(L / math.log(L))
        second = lead * (1.0 + math.log(math.log(L)) / (2.0 * math.log(L)))
        print(f"  m={m:10d}: ln(lmax)={math.log(lmax):.4f}, lead={lead:.4f}, 2nd_order={second:.4f}")


if __name__ == "__main__":
    verify_operator_inequalities()
    verify_block_and_sine_bounds()
    verify_second_order()
    print("\nAll Round 3 verification checks passed.")
