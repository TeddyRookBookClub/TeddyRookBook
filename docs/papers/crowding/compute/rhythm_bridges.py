"""Verification of four exact mathematical bridges between
Crowding Out the Good and The Rhythm of Numbers.

Strict anti-numerology note: these are shared mathematical structures (KMS exponential
kernels, Mobius/continued-fraction fixed points, Arnold tongues/Farey mode locking,
and cyclic-group DFT diagonalization) -- not claims that prime numbers govern markets.

Run:  python3 rhythm_bridges.py
"""
import math
import numpy as np


# ==============================================================================
# Bridge 1: Fate 1 exponential memory <-> Rhythm Ch. 18 single-prime KMS chain
# ==============================================================================
def verify_bridge1_kms():
    print("--- Bridge 1: Fate 1 exponential memory <-> Rhythm Ch. 18 KMS chain ---")
    # Discrete sampling of R' = a(Q - R) at step dt gives autocorrelation r^|i-j| with r = exp(-a*dt).
    # Setting a*dt = (1/2) ln p gives r = p^(-1/2), identically the single-prime KMS matrix K_p of Rhythm Ch. 18.
    for p in (2, 3, 5):
        r = p ** (-0.5)
        a_dt = 0.5 * math.log(p)
        assert abs(math.exp(-a_dt) - r) < 1e-15

        N = 250
        idx = np.arange(N)
        K = r ** np.abs(idx[:, None] - idx[None, :])

        # Exact tridiagonal inverse (Markov property of first-order exponential memory)
        K_inv_exact = np.zeros((N, N))
        denom = 1.0 - r * r
        for i in range(N):
            K_inv_exact[i, i] = (1.0 if (i == 0 or i == N - 1) else (1.0 + r * r)) / denom
            if i + 1 < N:
                K_inv_exact[i, i + 1] = -r / denom
                K_inv_exact[i + 1, i] = -r / denom

        err = np.max(np.abs(K @ K_inv_exact - np.eye(N)))
        assert err < 1e-13, f"Tridiagonal inverse failed for p={p}: {err}"

        # Exact KMS spectral deficit ratio (Rhythm thm:18kms):
        # As N -> inf, (M_p - lambda_max) / (M_p - 1/lambda_min) -> M_p^2, where M_p = (1+r)/(1-r) = (sqrt(p)+1)/(sqrt(p)-1)
        M_p = (1.0 + r) / (1.0 - r)
        evals = np.linalg.eigvalsh(K)
        lmin, lmax = evals[0], evals[-1]
        deficit_top = M_p - lmax
        deficit_bot = M_p - 1.0 / lmin
        ratio = deficit_top / deficit_bot
        rel_err = abs(ratio - M_p * M_p) / (M_p * M_p)
        assert rel_err < 0.05, f"KMS deficit ratio mismatch for p={p}: {ratio} vs {M_p**2}"
        print(
            f"  ok  p={p} (a*dt={a_dt:.4f}, r={r:.4f}): K_p^-1 tridiagonal (err={err:.1e}), "
            f"deficit ratio={ratio:.2f} vs M_p^2={M_p**2:.2f}"
        )


# ==============================================================================
# Bridge 2: Fate 3 k=1 Mobius map <-> Continued-fraction quadratic irrationals
# ==============================================================================
def cf_terms(x, n=10):
    terms = []
    v = x
    for _ in range(n):
        a = int(math.floor(v))
        terms.append(a)
        frac = v - a
        if frac < 1e-12:
            break
        v = 1.0 / frac
    return terms


def verify_bridge2_mobius():
    print("--- Bridge 2: Fate 3 equilibrium map at k=1 (Mobius/CF) vs k>=2 (tipping) ---")
    # For F(R) = R^k / (R^k + h^k), R = F(R)/(F(R) + m R) => at k=1: R = 1 / (1 + m*(R + h))
    # This is a Mobius map T(R) = 1 / (1 + m*h + m*R), whose fixed point solves m R^2 + (1+mh) R - 1 = 0.
    # For m=1, h=0: R* = 1/phi = [0; 1, 1, 1, ...]
    # For m=1, h=1: R* = sqrt(2) - 1 = [0; 2, 2, 2, ...]
    for m, h, name, expected_cf in (
        (1.0, 0.0, "1/phi (golden ratio)", [0, 1, 1, 1, 1, 1, 1, 1]),
        (1.0, 1.0, "sqrt(2) - 1 (silver ratio)", [0, 2, 2, 2, 2, 2, 2, 2]),
        (1.0, 2.0, "(sqrt(13)-3)/2", [0, 3, 3, 3, 3, 3, 3, 3]),
    ):
        R = 0.5
        for _ in range(100):
            R = 1.0 / (1.0 + m * (R + h))
        R_exact = (-(1.0 + m * h) + math.sqrt((1.0 + m * h) ** 2 + 4.0 * m)) / (2.0 * m)
        assert abs(R - R_exact) < 1e-14
        cf = cf_terms(R_exact, 8)
        assert cf == expected_cf, f"CF mismatch for {name}: {cf}"
        # Check contraction factor |T'(R*)| = m / (1 + m(R*+h))^2 = m R*^2 < 1 always
        contr = m * R_exact * R_exact
        assert contr < 1.0
        print(f"  ok  k=1, m={m:g}, h={h:g}: R*={R_exact:.6f} = {name}, CF={cf}, |T'(R*)|={contr:.4f} < 1 (no tipping)")

    # For k >= 2, F(R)(1-R)/R^2 vanishes as R->0 (for k>2) or equals 1/h^2 at R=0 (k=2), creating finite m*
    for k in (2, 3, 4):
        h = 0.5
        Rs = np.linspace(1e-5, 1.0 - 1e-5, 100000)
        vals = (Rs ** k / (Rs ** k + h ** k)) * (1.0 - Rs) / (Rs ** 2)
        m_max = float(vals.max())
        assert math.isfinite(m_max) and m_max < 10.0
        print(f"  ok  k={k}, h={h}: cooperativity breaks Mobius structure -> finite tipping point m* = {m_max:.4f}")


# ==============================================================================
# Bridge 3: Arnold tongues & Farey mode locking in forced Fate 4 and Fate 2
# ==============================================================================
def fate4_forced_winding(Omega, eps, mode="bias", kappa0=1.0, gamma=1.0, beta=3.0, betaF=3.0, a=0.3, bI=1.0, bF=0.3):
    """Integrate periodically forced Fate 4 and return winding number W = f_osc / f_drive."""
    dt = 0.02
    T_trans = 150.0
    T_meas = 350.0
    steps_trans = int(T_trans / dt)
    steps_meas = int(T_meas / dt)
    x, z, y = 0.4, 0.1, -0.1

    def rhs(t, x_, z_, y_):
        if mode == "parametric":
            kap = kappa0 * (1.0 + eps * math.cos(Omega * t))
            dx = bI * (math.tanh(beta * (kap * x_ - gamma * y_)) - x_)
        else:  # symmetry-breaking seasonal bias
            dx = bI * (math.tanh(beta * (kappa0 * x_ - gamma * y_)) - x_) + eps * math.cos(Omega * t)
        dz = a * (x_ - z_)
        dy = bF * (math.tanh(betaF * z_) - y_)
        return dx, dz, dy

    # Transient
    for i in range(steps_trans):
        t = i * dt
        k1 = rhs(t, x, z, y)
        k2 = rhs(t + 0.5 * dt, x + 0.5 * dt * k1[0], z + 0.5 * dt * k1[1], y + 0.5 * dt * k1[2])
        k3 = rhs(t + 0.5 * dt, x + 0.5 * dt * k2[0], z + 0.5 * dt * k2[1], y + 0.5 * dt * k2[2])
        k4 = rhs(t + dt, x + dt * k3[0], z + dt * k3[1], y + dt * k3[2])
        x += dt / 6.0 * (k1[0] + 2 * k2[0] + 2 * k3[0] + k4[0])
        z += dt / 6.0 * (k1[1] + 2 * k2[1] + 2 * k3[1] + k4[1])
        y += dt / 6.0 * (k1[2] + 2 * k2[2] + 2 * k3[2] + k4[2])

    # Measure upward zero-crossings of x (full chase cycles)
    crossings = []
    t0 = steps_trans * dt
    for i in range(steps_meas):
        t = t0 + i * dt
        x_prev = x
        k1 = rhs(t, x, z, y)
        k2 = rhs(t + 0.5 * dt, x + 0.5 * dt * k1[0], z + 0.5 * dt * k1[1], y + 0.5 * dt * k1[2])
        k3 = rhs(t + 0.5 * dt, x + 0.5 * dt * k2[0], z + 0.5 * dt * k2[1], y + 0.5 * dt * k2[2])
        k4 = rhs(t + dt, x + dt * k3[0], z + dt * k3[1], y + dt * k3[2])
        x += dt / 6.0 * (k1[0] + 2 * k2[0] + 2 * k3[0] + k4[0])
        z += dt / 6.0 * (k1[1] + 2 * k2[1] + 2 * k3[1] + k4[1])
        y += dt / 6.0 * (k1[2] + 2 * k2[2] + 2 * k3[2] + k4[2])
        if x_prev <= 0.0 and x > 0.0:
            frac = -x_prev / (x - x_prev)
            crossings.append(t + frac * dt)

    if len(crossings) < 3:
        return 0.0
    avg_period = (crossings[-1] - crossings[0]) / (len(crossings) - 1)
    omega_osc = 2.0 * math.pi / avg_period
    return omega_osc / Omega


def verify_bridge3_arnold():
    print("--- Bridge 3: Arnold tongues & Farey mode locking in forced Fate 4 ---")
    # Measure unforced intrinsic frequency omega_0 of Fate 4 at gamma=1, a=bF=0.3
    W_ref = fate4_forced_winding(Omega=1.0, eps=0.0, mode="bias")
    omega0 = W_ref  # since Omega = 1.0, W = omega_0 / 1.0
    T0 = 2.0 * math.pi / omega0
    print(f"  info unforced Fate 4 (gamma=1, a=bF=0.3): T_0 = {T0:.4f}, omega_0 = {omega0:.5f}")

    # 3a. Symmetric parametric forcing kappa(t) = kappa0(1 + eps cos(Omega t)) -> Z2 symmetry locks 1/2 subharmonic
    locked_half = []
    for bare_ratio in (0.48, 0.50, 0.52):
        Omega = omega0 / bare_ratio
        W = fate4_forced_winding(Omega=Omega, eps=0.30, mode="parametric")
        locked_half.append(W)
        assert abs(W - 0.5) < 0.005, f"Parametric 1/2 tongue missed at bare={bare_ratio}: W={W}"
    print(f"  ok  symmetric parametric forcing (Z2 symmetry) locks W = 1/2 across bare [0.48, 0.52]: {[round(w, 4) for w in locked_half]}")

    # 3b. Symmetry-breaking seasonal bias +eps cos(Omega t) -> locks 1/1, 1/2, 1/3 (and 2/3) tongues
    tongues = [
        ("1/1", 1.0, 0.15, (0.95, 1.00, 1.05)),
        ("1/2", 0.5, 0.25, (0.495, 0.500, 0.505)),
        ("1/3", 1.0 / 3.0, 0.25, (0.330, 0.3333, 0.337)),
    ]
    for label, target, eps, bares in tongues:
        ws = [fate4_forced_winding(Omega=omega0 / br, eps=eps, mode="bias") for br in bares]
        for br, w in zip(bares, ws):
            assert abs(w - target) < 0.006, f"Bias tongue {label} missed at bare={br}: W={w}"
        print(f"  ok  seasonal-bias forcing locks W = {label} across bare {list(bares)}: {[round(w, 4) for w in ws]}")


# ==============================================================================
# Bridge 4: Cyclic-group Z/nZ DFT in prop:secant <-> Rhythm Ch. 9
# ==============================================================================
def verify_bridge4_cyclic_dft():
    print("--- Bridge 4: Cyclic-group Z/nZ DFT in prop:secant <-> Rhythm Ch. 9 ---")
    b = 1.0
    for n in (3, 4, 5, 8, 12):
        G = 2.5
        # Linearized n-stage equal-lag loop: J = -b I + b C_G
        # where C_G is the cyclic shift with weight -G on the wrap-around (0, n-1) entry
        J = -b * np.eye(n)
        for i in range(1, n):
            J[i, i - 1] = b
        J[0, n - 1] = -b * G

        # Exact diagonalization via twisted DFT on Z/nZ:
        # D = diag(1, g, g^2, ..., g^{n-1}) with g = G^(1/n) * exp(i pi / n) turns C_G into g * (pure cyclic shift),
        # which is diagonalized by the standard Z/nZ DFT matrix F_{jk} = exp(2 pi i j k / n) / sqrt(n)!
        g = (G ** (1.0 / n)) * np.exp(1j * math.pi / n)
        # Wait: if (D^{-1} C_G D)_{i, i-1} = g^{-1} for i>=1 and (D^{-1} C_G D)_{0, n-1} = -G g^{n-1} = g^{-1}
        # Let D = diag(g^0, g^{-1}, g^{-2}, ..., g^{-(n-1)}):
        # (D^{-1} C_G D)_{i, i-1} = g^i * 1 * g^{-(i-1)} = g
        # (D^{-1} C_G D)_{0, n-1} = 1 * (-G) * g^{-(n-1)} = -G / (G^{(n-1)/n} e^{i pi (n-1)/n}) = g !
        D = np.diag([g ** (-j) for j in range(n)])
        D_inv = np.diag([g ** j for j in range(n)])
        C_pure = (D_inv @ (J + b * np.eye(n)) @ D) / (b * g)
        # Check C_pure is the exact cyclic shift matrix on Z/nZ
        S = np.roll(np.eye(n), 1, axis=0)
        assert np.max(np.abs(C_pure - S)) < 1e-12

        # DFT diagonalizes S with eigenvalues exp(-2 pi i k / n)
        k_idx = np.arange(n)
        F = np.exp(-2j * math.pi * np.outer(k_idx, k_idx) / n) / math.sqrt(n)
        diag_mat = F.conj().T @ (D_inv @ J @ D) @ F
        off_diag = np.max(np.abs(diag_mat - np.diag(np.diag(diag_mat))))
        assert off_diag < 1e-12

        eigs_dft = np.diag(diag_mat)
        eigs_formula = b * (-1.0 + (G ** (1.0 / n)) * np.exp(1j * math.pi * (2 * k_idx + 1) / n))
        # Match each eigenvalue to its closest partner (avoids sort_complex tie-breaking on conjugate pairs)
        max_match_err = max(float(np.min(np.abs(eigs_formula - ev))) for ev in eigs_dft)
        assert max_match_err < 1e-12, f"Eigenvalue mismatch: {max_match_err}"
        sec_bound = (1.0 / math.cos(math.pi / n)) ** n
        max_re = float(np.max(np.real(eigs_dft)))
        assert (max_re < 0) == (G < sec_bound)
        print(f"  ok  n={n:2d}: twisted Z/{n}Z DFT diagonalizes loop exactly (off-diag={off_diag:.1e}), sec^n(pi/n)={sec_bound:.4f}")


if __name__ == "__main__":
    verify_bridge1_kms()
    verify_bridge2_mobius()
    verify_bridge3_arnold()
    verify_bridge4_cyclic_dft()
    print("\nALL FOUR CROSS-PAPER BRIDGES VERIFIED")
