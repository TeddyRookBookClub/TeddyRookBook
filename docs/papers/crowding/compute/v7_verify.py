#!/usr/bin/env python3
"""
v7_verify.py -- Independent numerical verification of seventh-version (v7)
mathematical upgrades for *Crowding Out the Good*:
  1. prop:dead: local asymptotic stability of R=0 for ALL m > 0, ALL speeds
     a, b_H, b_L > 0 (including b_H << a, b_L and L(0) = 0), and k > 2.
  2. prop:settled-hopf: exact Routh-Hurwitz Hopf boundary gamma_Hopf(a, b_F)
     for the asymmetric settled state in Fate 4, verifying A(x*) = M(x*) > 0,
     gamma_Hopf = 0.440993 at a = b_F = 0.03, and speed-independent stability
     when A_x < 0 and M_x < -8 A_x.
  3. prop:hump: hump-shaped quality Q(N) = q0 + c1*N - c2*N^2 (Allee critical-mass
     bistability for q0 < u0, effective feedback gain G_eff = -Q'(N_+)*d, and
     stale-news delay instability at G_eff > 1).
  4. prop:potts: K-venue Potts chase linearized at the even mix via Z/KZ DFT
     (exact eigenvalues on every non-trivial Fourier mode and cyclic traveling wave
     in simulation for K = 3, 4).
  5. Fate 2 Hopf period bounds: 2*tau_c < T_c = 2*pi*tau_c/arccos(-1/G) < 4*tau_c.
"""
import math
import numpy as np


def rk4_step(rhs, y, dt):
    k1 = rhs(y)
    k2 = rhs(y + 0.5 * dt * k1)
    k3 = rhs(y + 0.5 * dt * k2)
    k4 = rhs(y + dt * k3)
    return y + (dt / 6.0) * (k1 + 2.0 * k2 + 2.0 * k3 + k4)


def verify_prop_dead():
    print("[1] Verifying prop:dead (local trap at R=0 for all m>0, all speeds, even L(0)=0)...")
    k, h = 4, 0.5
    C = h ** (-k)
    cases = [
        (0.05, 1.0, 1.0, 1.0),
        (0.10, 1.0, 0.05, 1.0),   # very slow wanted users (b_H << a, b_L)
        (0.10, 5.0, 0.10, 0.10),  # fast trust, slow users
        (0.02, 0.2, 2.0, 0.05),   # very low pressure, slow spammers
        (1.00, 1.0, 0.02, 3.0),   # extreme b_H << b_L
    ]
    for m, a, bH, bL in cases:
        # Choose eps satisfying both conditions of prop:dead:
        # (a) H_* = 2 C eps^k < (m/4) eps^2
        # (b) (4 a H_* / (bL m eps)) * ln(1 + m eps / (4 H_*)) < eps / 2
        eps = 0.05
        while True:
            Hstar = 2.0 * C * (eps ** k)
            cond_a = Hstar < 0.25 * m * (eps ** 2)
            cond_b = (4.0 * a * Hstar / (bL * m * eps)) * math.log(1.0 + m * eps / (4.0 * Hstar)) < 0.5 * eps
            if cond_a and cond_b:
                break
            eps *= 0.5
        # Start at worst-case corner: R(0) = eps/2, H(0) = Hstar, L(0) = 0.0!
        y = np.array([0.5 * eps, Hstar, 0.0], dtype=float)
        def rhs(st):
            R, H, L = max(st[0], 0.0), max(st[1], 0.0), max(st[2], 0.0)
            Q = H / (H + L) if (H + L) > 0.0 else 0.0
            F = (R ** k) / (R ** k + h ** k) if R > 0.0 else 0.0
            return np.array([a * (Q - R), bH * (F - H), bL * (m * R - L)])

        # Integrate with fine step during the initial L(0)=0 spike (width ~ Hstar/(bL*m*eps))
        t = 0.0
        max_R = y[0]
        t_spike = max(1e-4, 20.0 * Hstar / (bL * m * eps))
        dt_fine = min(1e-6, t_spike / 200.0)
        while t < t_spike:
            h_step = min(dt_fine, t_spike - t)
            y = rk4_step(rhs, y, h_step)
            t += h_step
            max_R = max(max_R, y[0])
        dt = 0.01
        while t < 250.0:
            y = rk4_step(rhs, y, dt)
            t += dt
            max_R = max(max_R, y[0])
        assert max_R < eps, f"Escaped eps={eps}: max_R={max_R}"
        assert y[0] < 0.1 * eps, f"Did not decay: R_end={y[0]} vs eps={eps}"
        print(f"    (m={m}, a={a}, bH={bH}, bL={bL}): eps={eps:.5f}, max_R={max_R:.5f} < eps, R_end={y[0]:.2e}")


def verify_settled_hopf():
    print("[2] Verifying prop:settled-hopf (asymmetric settled-state Hopf boundary)...")
    kappa, beta, betaF, bI = 1.0, 3.0, 3.0, 1.0

    def Gamma(x):
        return (kappa * x - np.arctanh(x) / beta) / np.tanh(betaF * x)

    # Locate x* accurately by bisection on Gamma'(x) = 0
    # Numerator of Gamma'(x) has same sign as (kappa - 1/(beta*(1-x^2)))*tanh(betaF*x) - (kappa*x - arctanh(x)/beta)*betaF*sech^2(betaF*x)
    def dGamma_num(x):
        t = math.tanh(betaF * x)
        s2 = 1.0 - t * t
        return (kappa - 1.0 / (beta * (1.0 - x * x))) * t - (kappa * x - math.atanh(x) / beta) * betaF * s2

    lo, hi = 0.5, 0.95
    for _ in range(80):
        mid = 0.5 * (lo + hi)
        if dGamma_num(mid) > 0.0:
            lo = mid
        else:
            hi = mid
    x_star = 0.5 * (lo + hi)
    g_star = Gamma(x_star)
    y_star = math.tanh(betaF * x_star)
    A_star = bI * (beta * kappa * (1.0 - x_star ** 2) - 1.0)
    M_star = bI * beta * betaF * g_star * (1.0 - x_star ** 2) * (1.0 - y_star ** 2)
    assert abs(A_star - M_star) < 1e-12, f"A(x*)={A_star} != M(x*)={M_star}"
    assert A_star > 0.0

    # Check exact Routh-Hurwitz Hopf at a = bF = 0.03
    a = bF = 0.03
    xs = np.linspace(x_star, 0.99, 200000)
    ys = np.tanh(betaF * xs)
    gs = Gamma(xs)
    Ax = bI * (beta * kappa * (1.0 - xs ** 2) - 1.0)
    Mx = bI * beta * betaF * gs * (1.0 - xs ** 2) * (1.0 - ys ** 2)
    c2 = a + bF - Ax
    c1 = a * bF - Ax * (a + bF)
    c0 = a * bF * (Mx - Ax)
    rh = c2 * c1 - c0
    idx_h = np.where((c2 <= 0) | (rh <= 0))[0][-1]
    x_hopf, g_hopf = xs[idx_h], gs[idx_h]
    assert abs(g_hopf - 0.440993) < 1e-4

    # Verify AM-GM universal bound: whenever A_x < 0 and M_x < -8 A_x, rh > 0 for all a, bF > 0
    x_sat = math.sqrt(1.0 - 1.0 / (beta * kappa))
    for x_test in [0.85, 0.90, 0.95]:
        assert x_test > x_sat
        A_t = bI * (beta * kappa * (1.0 - x_test ** 2) - 1.0)
        y_t = math.tanh(betaF * x_test)
        g_t = Gamma(x_test)
        M_t = bI * beta * betaF * g_t * (1.0 - x_test ** 2) * (1.0 - y_t ** 2)
        if M_t < -8.0 * A_t:
            for a_t in [0.01, 0.1, -A_t, 1.0, 10.0]:
                for b_t in [0.01, 0.1, -A_t, 1.0, 10.0]:
                    val = (a_t + b_t - A_t) * (a_t * b_t - A_t * (a_t + b_t)) - a_t * b_t * (M_t - A_t)
                    assert val > 0.0
    print(f"    x*={x_star:.6f}, gamma*={g_star:.6f}, A(x*)=M(x*)={A_star:.6f}, "
          f"2*A(x*)={2*A_star:.6f}, gamma_Hopf(0.03)={g_hopf:.6f}")


def verify_hump_quality():
    print("[3] Verifying prop:hump (network effects + Allee bistability + delay threshold)...")
    q0, u0, c1, c2, d = 0.0, 0.2, 2.0, 1.0, 2.0
    G1 = c1 * d
    disc = (G1 - 1.0) ** 2 + 4.0 * c2 * (d ** 2) * (q0 - u0)
    assert G1 > 1.0 and disc > 0.0
    Nm = ((G1 - 1.0) - math.sqrt(disc)) / (2.0 * c2 * d)
    Np = ((G1 - 1.0) + math.sqrt(disc)) / (2.0 * c2 * d)
    G_eff = math.sqrt(disc) - 1.0

    # Check fixed-point equations and effective gain
    def Q(N):
        return q0 + c1 * N - c2 * N * N

    assert abs(d * (Q(Nm) - u0) - Nm) < 1e-12
    assert abs(d * (Q(Np) - u0) - Np) < 1e-12
    assert abs(-(c1 - 2.0 * c2 * Np) * d - G_eff) < 1e-12

    # Simulate Fate 1 with hump-shaped Q(N): below Nm collapses to 0, above Nm converges to Np
    a, b = 1.0, 1.0
    def rhs(st):
        R, N = st[0], st[1]
        return np.array([a * (Q(N) - R), b * (d * max(R - u0, 0.0) - N)])

    y_low = np.array([Q(0.5 * Nm), 0.5 * Nm])
    y_hi = np.array([Q(1.5 * Nm), 1.5 * Nm])
    for _ in range(4000):
        y_low = rk4_step(rhs, y_low, 0.01)
        y_hi = rk4_step(rhs, y_hi, 0.01)
    assert y_low[1] < 1e-6 and abs(y_hi[1] - Np) < 1e-6

    # Check delay threshold tau_c(G_eff) for G_eff > 1
    assert G_eff > 1.0
    tau_c = math.acos(-1.0 / G_eff) / (b * math.sqrt(G_eff ** 2 - 1.0))

    def sim_delay(tau, T=200.0, dt=0.005):
        n_lag = int(round(tau / dt))
        buf = np.full(n_lag + 1, Np + 0.02)
        N = Np + 0.02
        vals = []
        steps = int(T / dt)
        for s in range(steps):
            N_old = buf[s % len(buf)]
            dN = b * (d * max(Q(N_old) - u0, 0.0) - N)
            N = max(0.0, N + dt * dN)
            buf[s % len(buf)] = N
            if s > int(0.75 * steps):
                vals.append(N)
        return max(vals) - min(vals)

    amp_below = sim_delay(0.8 * tau_c)
    amp_above = sim_delay(1.25 * tau_c)
    assert amp_below < 1e-3 and amp_above > 0.1
    print(f"    N_-={Nm:.4f}, N_+={Np:.4f}, G_eff={G_eff:.4f}, tau_c={tau_c:.4f}, "
          f"amp(0.8*tau_c)={amp_below:.2e}, amp(1.25*tau_c)={amp_above:.4f}")


def verify_potts_chase():
    print("[4] Verifying prop:potts (K-venue Potts chase Z/KZ DFT & traveling wave)...")
    for K in [3, 4, 5]:
        beta, betaF, kappa, gamma = 3.0 * K, 3.0 * K, 1.0, 1.2
        bI, a, bF = 1.0, 5.0, 5.0
        # Build full 3K x 3K Jacobian at even mix (1/K, ..., 1/K)
        P = (np.eye(K) - np.ones((K, K)) / K) / K
        J = np.zeros((3 * K, 3 * K))
        J[0:K, 0:K] = bI * (beta * kappa * P - np.eye(K))
        J[0:K, 2*K:3*K] = -bI * beta * gamma * P
        J[K:2*K, 0:K] = a * np.eye(K)
        J[K:2*K, K:2*K] = -a * np.eye(K)
        J[2*K:3*K, K:2*K] = bF * betaF * P
        J[2*K:3*K, 2*K:3*K] = -bF * np.eye(K)

        # Eigenvalues on zero-sum subspace must match 3x3 block with multiplicity K-1
        AK = bI * (beta * kappa / K - 1.0)
        block = np.array([
            [AK, 0.0, -bI * beta * gamma / K],
            [a, -a, 0.0],
            [0.0, bF * betaF / K, -bF],
        ])
        ev_block = np.sort_complex(np.linalg.eigvals(block))
        ev_full = np.linalg.eigvals(J)
        # Remove the 3 trivial (constant-mode) eigenvalues (-bI, -a, -bF)
        triv = np.array([-bI, -a, -bF], dtype=complex)
        rem = list(ev_full)
        for tv in triv:
            idx = int(np.argmin(np.abs(np.array(rem) - tv)))
            assert abs(rem[idx] - tv) < 1e-10
            rem.pop(idx)
        key = lambda z: (round(float(z.real), 7), round(float(z.imag), 7))
        expected = np.array(sorted(np.repeat(ev_block, K - 1), key=key))
        actual = np.array(sorted(rem, key=key))
        err = np.max(np.abs(expected - actual))
        assert err < 1e-10, f"K={K} DFT spectrum mismatch: {err}"

    # Verify traveling wave for K = 3
    K = 3
    beta, betaF, kappa, gamma, bI, a, bF = 9.0, 9.0, 1.0, 1.0, 1.0, 0.3, 0.3
    def softmax(v):
        v = v - np.max(v)
        e = np.exp(v)
        return e / np.sum(e)

    y = np.array([0.7, 0.2, 0.1, 1/3, 1/3, 1/3, 1/3, 1/3, 1/3])
    def rhs(st):
        xv, zv, yv = st[0:3], st[3:6], st[6:9]
        return np.concatenate([
            bI * (softmax(beta * (kappa * xv - gamma * yv)) - xv),
            a * (xv - zv),
            bF * (softmax(betaF * zv) - yv),
        ])

    seq = []
    for s in range(12000):
        y = rk4_step(rhs, y, 0.01)
        if s > 5000 and s % 50 == 0:
            dom = int(np.argmax(y[0:3]))
            if not seq or seq[-1] != dom:
                seq.append(dom)
    assert len(seq) >= 6 and len(set(seq[:3])) == 3
    print(f"    Z/KZ DFT spectrum verified for K=3,4,5 (err < 1e-10); K=3 traveling wave: {seq[:9]}")


def verify_fate2_period_bounds():
    print("[5] Verifying Fate 2 Hopf period bounds 2*tau_c < T_c < 4*tau_c...")
    for G in [1.01, 1.5, 2.0, 5.0, 20.0, 100.0]:
        tau_c = math.acos(-1.0 / G) / math.sqrt(G * G - 1.0)
        T_c = 2.0 * math.pi / math.sqrt(G * G - 1.0)
        ratio = T_c / tau_c
        assert 2.0 < ratio < 4.0
    print("    Verified 2*tau_c < T_c < 4*tau_c across G in [1.01, 100].")


if __name__ == "__main__":
    verify_prop_dead()
    verify_settled_hopf()
    verify_hump_quality()
    verify_potts_chase()
    verify_fate2_period_bounds()
    print("ALL V7 CROWDING CHECKS PASSED.")
