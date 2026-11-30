"""Crowding Out the Good, second round: checks of the results added on 2026-11-30 and the two new figures.

    python3 deep.py            prints the checks (all must say ok)                      about 4 minutes
    python3 deep.py figures    also draws ../paper/figures/fate5.pdf and fate6.pdf      about 25 more
                               (deep.py fig5 draws the first only)

What is checked
  1 the closed form for the peak crowd, and the short form of the overshoot rule
  2 the universal gain rule (gain below 1: no cycle under any delays, even random time-varying ones)
  3 composition: slow unwanted users tip the channel early; the revival rule at exactly zero pressure
  4 chase: the rest points (gamma_0, gamma*), the stability of the even mix (gamma_mix), the three regimes,
    the square-root law for the time in a venue near gamma*, and the closed form for sharp switching
"""
import sys, math, itertools
import numpy as np
from scipy.integrate import solve_ivp
from scipy.optimize import brentq, minimize_scalar
import crowd

# ------------------------------------------------------------ 1. peak crowd
def peak(a, b, G):
    """Peak crowd / long-run crowd from a fresh start: 1 + sqrt(G b / a) exp(-(a + b) t_p / 2); 1 if there is no overshoot."""
    s = (a + b) / 2; w2 = a * b * (1 + G) - s * s
    if w2 > 0: w = math.sqrt(w2); tp = math.atan2(2 * w, b - a) / w
    elif b <= a: return 1.0
    else: nu = math.sqrt(-w2); tp = math.atanh(2 * nu / (b - a)) / nu if nu > 1e-12 else 2 / (b - a)
    return 1 + math.sqrt(G * b / a) * math.exp(-s * tp)

# ------------------------------------------------------------ 3. composition
def comp_jac(R, a, bH, bL, k=4, h=0.5):
    F = crowd.F(R, k, h); dF = k * R ** (k - 1) * h ** k / (R ** k + h ** k) ** 2; m = F * (1 - R) / R ** 2; L = m * R; S = F + L
    return np.array([[-a, a * L / S ** 2, -a * F / S ** 2], [bH * dF, -bH, 0], [bL * m, 0, -bL]]), m
def early_tip(bL, a=1.0, bH=1.0):
    """Lowest pressure (as a share of m*) at which the working channel is unstable; 1 if it is stable all the way."""
    ms, Rs = crowd.m_star()
    for R in np.linspace(0.999, Rs + 1e-5, 20000):
        J, m = comp_jac(R, a, bH, bL)
        if np.linalg.eigvals(J).real.max() > 0: return m / ms
    return 1.0
def revives(a, bH, bL, k=4, h=0.5, T=6000.0):
    """Zero pressure after a collapse, integrated in logarithms (the three quantities fall below 1e-300)."""
    ms, _ = crowd.m_star(); R0 = 1e-3; u0 = [math.log(R0), math.log(crowd.F(R0, k, h)), math.log(1.6 * ms * R0)]
    def f(t, u):
        r, hh, l = u; d = l - hh; lnQ = -(d + math.log1p(math.exp(-d))) if d > 0 else -math.log1p(math.exp(d))
        lnF = k * r - math.log(math.exp(k * min(r, 2)) + h ** k) if r > -150 else k * r - math.log(h ** k)
        return [a * (math.exp(min(lnQ - r, 50)) - 1), bH * (math.exp(min(lnF - hh, 50)) - 1), -bL]
    ev = lambda t, u: u[0] - math.log(0.5); ev.terminal = True
    return solve_ivp(f, (0, T), u0, method='LSODA', rtol=1e-8, atol=1e-10, events=ev).t_events[0].size > 0

# ------------------------------------------------------------ 4. chase
BE = 3.0; BEF = 3.0; KA = 1.0; BI = 1.0
def Gam(x, be=BE, beF=BEF, ka=KA): return (ka * x - np.arctanh(x) / be) / np.tanh(beF * x)       # aversion at which x is a rest point
def gamma0(be=BE, beF=BEF, ka=KA): return (be * ka - 1) / (be * beF)
def gamma_star(be=BE, beF=BEF, ka=KA):
    r = minimize_scalar(lambda x: -Gam(x, be, beF, ka), bounds=(1e-6, 1 - 1e-9), method='bounded', options={'xatol': 1e-13}); return -r.fun, r.x
def gamma_mix(a, bF, bI=BI, be=BE, beF=BEF, ka=KA):
    """The even mix is stable for gamma_0 < gamma < gamma_mix; None if it is never stable."""
    A = bI * (be * ka - 1)
    if A >= a * bF / (a + bF): return None
    return gamma0(be, beF, ka) + (a + bF - A) * (a * bF - A * (a + bF)) / (a * bF * bI * be * beF)
def origin_eigs(g, a, bF, bI=BI, be=BE, beF=BEF, ka=KA):
    return np.linalg.eigvals(np.array([[bI * (be * ka - 1), 0, -bI * be * g], [a, -a, 0], [0, bF * beF, -bF]]))
def classify(g, a, bF, starts=((0.95, 0.95, 0.99), (0.05, 0.0, 0.0), (0.9, -0.9, -0.9)), bI=BI, be=BE, beF=BEF, ka=KA):
    """Outcome from each start, for an array of aversions g: S settled in one venue, C chase, M even mix, O swings inside one venue."""
    g = np.asarray(g, float); ns = len(starts); gg = np.tile(g, ns)
    x = np.repeat([s[0] for s in starts], len(g)).astype(float); z = np.repeat([s[1] for s in starts], len(g)).astype(float); y = np.repeat([s[2] for s in starts], len(g)).astype(float)
    fast = max(a, bF, bI * be); dt = min(0.02, 0.25 / fast); T = max(600.0, 250.0 / min(a, bF, 1.0)); n = int(T / dt)
    def f(x, z, y): return bI * (np.tanh(be * (ka * x - gg * y)) - x), a * (x - z), bF * (np.tanh(beF * z) - y)
    mn = np.full_like(gg, 9.0); mx = np.full_like(gg, -9.0)
    for i in range(n):
        k1 = f(x, z, y); k2 = f(x + dt/2*k1[0], z + dt/2*k1[1], y + dt/2*k1[2]); k3 = f(x + dt/2*k2[0], z + dt/2*k2[1], y + dt/2*k2[2]); k4 = f(x + dt*k3[0], z + dt*k3[1], y + dt*k3[2])
        x = x + dt/6*(k1[0] + 2*k2[0] + 2*k3[0] + k4[0]); z = z + dt/6*(k1[1] + 2*k2[1] + 2*k3[1] + k4[1]); y = y + dt/6*(k1[2] + 2*k2[2] + 2*k3[2] + k4[2])
        if i > 0.7 * n: mn = np.minimum(mn, x); mx = np.maximum(mx, x)
    lab = np.array([('M' if abs(hi) < 2e-2 else 'S') if hi - lo < 2e-3 else ('C' if lo < 0 < hi else 'O') for lo, hi in zip(mn, mx)]).reshape(ns, len(g))
    return [''.join(sorted(set(lab[:, j]))) for j in range(len(g))]
def dwell(g, a=0.3, bF=0.3, T=4000.0, bI=BI, be=BE, beF=BEF, ka=KA):
    """Mean time between changes of venue by the insiders (nan if they do not change)."""
    f = lambda t, u: [bI * (math.tanh(be * (ka * u[0] - g * u[2])) - u[0]), a * (u[0] - u[1]), bF * (math.tanh(beF * u[1]) - u[2])]
    s = solve_ivp(f, (0, T), [0.2, 0, 0], rtol=1e-10, atol=1e-12, events=lambda t, u: u[0], max_step=0.5)
    te = s.t_events[0]; te = te[te > 0.3 * T]
    return float(np.mean(np.diff(te))) if len(te) > 3 else float('nan')
def sharp_dwell(theta, a, bF):
    """Sharp switching, quick insiders: the time T in a venue solves kappa/gamma = 1 - 2E (2/(1 + e^{-aT}))^{bF/a} / (1 + E), E = e^{-bF T}."""
    h = lambda T: 1 - 2 * math.exp(-bF * T) * (2 / (1 + math.exp(-a * T))) ** (bF / a) / (1 + math.exp(-bF * T)) - theta
    return brentq(h, 1e-9, 5000.0)
def snic_constant(a=0.3, bF=0.3):
    """C in  time in a venue ~ C / sqrt(gamma - gamma*)  near the threshold, from the normal form at the saddle-node."""
    gs, xs = gamma_star(); y = math.tanh(BEF * xs); s = 1 - xs * xs
    J = np.array([[BI * (BE * KA * s - 1), 0, -BI * BE * gs * s], [a, -a, 0], [0, bF * BEF * (1 - y * y), -bF]])
    w, V = np.linalg.eig(J); v = V[:, np.argmin(abs(w))].real; wl, Vl = np.linalg.eig(J.T); l = Vl[:, np.argmin(abs(wl))].real; l = l / (l @ v)
    F = lambda u, g: np.array([BI * (math.tanh(BE * (KA * u[0] - g * u[2])) - u[0]), a * (u[0] - u[1]), bF * (math.tanh(BEF * u[1]) - u[2])])
    u0 = np.array([xs, xs, y]); h = 1e-4
    al = l @ ((F(u0, gs + h) - F(u0, gs - h)) / (2 * h)); k2 = l @ ((F(u0 + h * v, gs) - 2 * F(u0, gs) + F(u0 - h * v, gs)) / h ** 2)
    return math.pi / math.sqrt(abs(al * k2 / 2))

if __name__ == '__main__':
    ok = True
    def check(name, got, want, tol):
        global ok; good = abs(got - want) <= tol; ok = ok and good; print(('ok  ' if good else 'FAIL'), name, '=', round(float(got), 5), '(expected', want, ')')
    print('--- 1: peak crowd')
    check('peak / long-run, a = 0.5, b = 1, G = 2', peak(0.5, 1, 2), 1.7205, 0.0005)
    check('equal speeds, G = 2: 1 + sqrt(G) exp(-pi / (2 sqrt(G)))', peak(1, 1, 2), 1 + math.sqrt(2) * math.exp(-math.pi / (2 * math.sqrt(2))), 1e-12)
    rng = np.random.default_rng(3); worst = 0.0; rule = 0
    for _ in range(60):
        a, b, G = 10 ** rng.uniform(-1, 1, 3); t, N, R, Q = crowd.fate1(a=a, b=b, c=1.0, d=G, T=40 / min(a, b), dt=0.002 / max(a, b))
        worst = max(worst, abs(max(N.max() / (G * (crowd.plateau(G) - 0.2)), 1) - peak(a, b, G)))
        rule += crowd.overshoots_theory(a, b, G) != (crowd.rings(a, b, G) or b > a)
    check('formula against simulation, worst gap in 60 random cases', worst, 0, 1e-4)
    check('"rings or b(1 + 2G) > a" differs from "rings or b > a" in', rule, 0, 0)
    print('--- 2: universal gain rule')
    def anydelay(G, seed, T=600.0, dt=0.01):
        r = np.random.default_rng(seed); n = int(T / dt); N = np.zeros(n + 1); N[0] = r.uniform(0, 2); hist = r.uniform(0, 2, size=5000); lag = 0
        for i in range(n):
            if i % 50 == 0: lag = int(r.integers(0, 3000))
            Nl = N[i - lag] if i >= lag else hist[lag - i - 1]; N[i + 1] = N[i] + dt * (G * max(0.8 - Nl, 0) - N[i])
        return abs(N[-5000:] - 0.8 * G / (1 + G)).max()
    check('G = 0.6, delays redrawn at random up to 30 entry times: distance from the plateau', max(anydelay(0.6, s) for s in range(4)), 0, 1e-9)
    check('G = 0.95, the same', max(anydelay(0.95, s, T=3000.0) for s in range(2)), 0, 1e-6)
    print('--- 3: composition')
    check('working channel stable to the tipping level when unwanted users are quick (bL = 1)', early_tip(1.0), 1.0, 0)
    check('slow unwanted users (bL = 0.1): unstable from this share of m*', early_tip(0.1), 0.971, 0.002)
    check('very slow (bL = 0.001)', early_tip(0.001), 0.915, 0.002)
    bad = 0
    for k in (3, 4, 6):
        for a, bH in ((5, 1), (1, 1), (0.2, 1), (0.1, 1)):
            for bL in (0.25, 0.35, 0.45, 0.55, 0.63, 0.7, 0.73, 0.77, 0.8, 0.87, 1.0):
                if abs(bL / (k - 1) - min(a, bH - bL)) < 0.012: continue
                bad += revives(a, bH, bL, k=k) != (bL / (k - 1) > min(a, bH - bL))
    check('revival rule bL/(k - 1) > min(a, bH - bL): disagreements', bad, 0, 0)
    print('--- 4: chase')
    gs, xs = gamma_star()
    check('gamma_0', gamma0(), 2 / 9, 1e-12); check('gamma*', gs, 0.44112, 1e-5); check('insiders at the last settled state', (1 + xs) / 2, 0.9039, 1e-4)
    xg = np.linspace(1e-5, 1 - 1e-7, 400001); d = np.diff(Gam(xg)); check('Gamma(x) has one hump: sign changes of its slope', int(np.sum(np.sign(d[1:]) != np.sign(d[:-1]))), 1, 0)
    check('gamma_mix, a = bF = 5', gamma_mix(5, 5), 0.4, 1e-12); check('gamma_mix, a = bF = 10', gamma_mix(10, 10), 1.4222, 1e-4)
    check('no stable mix for a = bF = 3', float(gamma_mix(3, 3) is None), 1, 0)
    for r, g in ((7, 0.75), (7, 0.84), (10, 1.38), (10, 1.47)):
        check('a = bF = %g, gamma = %g: largest real part of the mix has sign' % (r, g), np.sign(origin_eigs(g, r, r).real.max()), 1 if g > gamma_mix(r, r) else -1, 0)
    lam = origin_eigs(1.0, 0.3, 0.3); check('paper case: one eigenvalue below -max(a, bF), two with positive real part', float(lam.real.min() < -0.3 and np.sum(lam.real > 0) == 2), 1, 0)
    want = {0.3: ['S', 'S', 'C', 'C'], 3.0: ['S', 'CS', 'C', 'C'], 7.0: ['S', 'MS', 'M', 'C'], 20.0: ['S', 'MS', 'M', 'M']}
    for r, w in want.items():
        got = classify([0.2, 0.42, 0.6, 2.0], r, r); check('regimes at follower speed %g for gamma = 0.2, 0.42, 0.6, 2: %s' % (r, ' '.join(got)), float(got == w), 1, 0)
    C = snic_constant(); check('square-root law constant C', C, 1.496, 0.002)
    for dg in (1e-4, 1e-3):
        T = dwell(gs + dg, T=60000.0 if dg < 5e-4 else 9000.0); check('time in a venue at gamma* + %g minus C/sqrt(gap) (stays near 16)' % dg, T - C / math.sqrt(dg), 16.2, 2.0)
    check('sharp switching, a = bF = 0.3, gamma = 3: (2/r) artanh sqrt(1/gamma)', sharp_dwell(1 / 3, 0.3, 0.3), 2 / 0.3 * math.atanh(math.sqrt(1 / 3)), 1e-9)
    check('  simulated with beta = 200, bI = 50', dwell(3, 0.3, 0.3, T=600.0, bI=50, be=200, beF=200), 4.390, 0.02)
    check('sharp switching, a = 0.1, bF = 0.5, gamma = 2: formula', sharp_dwell(0.5, 0.1, 0.5), 4.637, 0.001)
    check('  simulated with beta = 200, bI = 50', dwell(2, 0.1, 0.5, T=1500.0, bI=50, be=200, beF=200), 4.637, 0.03)
    print('ALL OK' if ok else 'SOME CHECKS FAILED')
    if len(sys.argv) > 1 and sys.argv[1] in ('figures', 'fig5'):
        import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
        gs, xs = gamma_star(); C = snic_constant()
        plt.rcParams.update({'font.size': 9, 'axes.spines.top': False, 'axes.spines.right': False, 'pdf.fonttype': 42})
        GREEN = '#004225'; GOLD = '#B8963E'; BLUE = '#2F6FB0'; RED = '#B3402A'
        # figure 5: the three regimes
        gam = np.concatenate([np.linspace(0.05, 0.6, 34), np.linspace(0.65, 3.0, 36)]); rs = 10 ** np.linspace(-1.5, 1.5, 25)
        grid = [classify(gam, r, r) for r in rs]
        col = {'S': '#cfe3d6', 'C': '#f0c9bf', 'M': '#d5dff0', 'CS': '#e9d9a6', 'MS': '#b9cfc9'}
        fig, ax = plt.subplots(1, 1, figsize=(6.3, 3.6))
        for i, r in enumerate(rs):
            for j, g in enumerate(gam): ax.scatter(g, r, s=26, marker='s', color=col.get(grid[i][j], '#999999'), linewidths=0)
        ax.axvline(gs, color=GREEN, lw=1.2); ax.axvline(gamma0(), color=GREEN, lw=0.8, ls=':')
        rr = 10 ** np.linspace(math.log10(4.02), 1.5, 200); ax.plot([gamma_mix(r, r) for r in rr], rr, color=BLUE, lw=1.4); ax.axhline(4, color=BLUE, lw=0.8, ls=':', xmin=gamma0() / 3.05)
        ax.set_yscale('log'); ax.set_xlim(0, 3.05); ax.set_xlabel(r"insiders' aversion to followers $\gamma$"); ax.set_ylabel(r'follower speed $a=b_F$')
        for t, xy in (('settle\ntogether', (0.02, 0.05)), ('chase', (1.6, 0.3)), ('even mix', (1.2, 20)), ('settle\nor mix', (0.02, 11))): ax.text(*xy, t, fontsize=8, weight='bold')
        ax.annotate('settle or chase', xy=(0.36, 3.6), xytext=(0.62, 1.35), fontsize=8, weight='bold', arrowprops=dict(arrowstyle='-', lw=0.7))
        ax.text(gs + 0.02, 0.034, r'$\gamma^*$', color=GREEN); ax.text(2.55, 10.5, r'$\gamma_{\rm mix}$', color=BLUE)
        fig.tight_layout(); fig.savefig('../paper/figures/fate5.pdf'); plt.close(fig)
        if sys.argv[1] == 'fig5': sys.exit(0)
        # figure 6: time in a venue
        fig, (a1, a2) = plt.subplots(1, 2, figsize=(7.2, 2.9))
        dgs = 10 ** np.linspace(-4, -0.3, 14); Ts = [dwell(gs + d, T=60000.0 if d < 5e-4 else 9000.0) for d in dgs]
        a1.loglog(dgs, Ts, 'o', color=GREEN, ms=4, label='simulation'); a1.loglog(dgs, C / np.sqrt(dgs), color=GOLD, label=r'$C/\sqrt{\gamma-\gamma^*}$'); a1.loglog(dgs, C / np.sqrt(dgs) + 16.2, color=GOLD, ls='--', label=r'the same $+\,16.2$')
        a1.set_xlabel(r'$\gamma-\gamma^*$'); a1.set_ylabel('time in a venue'); a1.set_title('a  just past the threshold', loc='left', fontsize=9); a1.legend(frameon=False, fontsize=7.5)
        g2 = np.linspace(1.05, 6, 60); a2.plot(g2, [2 / 0.3 * math.atanh(math.sqrt(1 / g)) for g in g2], color=GOLD, label=r'sharp limit: $\frac{2}{r}\,\mathrm{artanh}\sqrt{\kappa/\gamma}$')
        g3 = [1.2, 1.5, 2, 3, 4, 5, 6]
        a2.plot(g3, [dwell(g, T=600.0, bI=50, be=200, beF=200) for g in g3], 'o', color=GREEN, ms=4, label=r'simulation, $\beta=200$, $b_I=50$')
        a2.plot(g3, [dwell(g, T=1500.0) for g in g3], 's', color=BLUE, ms=3.5, label=r'simulation, $\beta=3$, $b_I=1$')
        a2.set_ylim(0, 14); a2.set_xlabel(r'aversion $\gamma$'); a2.set_ylabel('time in a venue'); a2.set_title('b  sharp switching', loc='left', fontsize=9); a2.legend(frameon=False, fontsize=7.5)
        fig.tight_layout(); fig.savefig('../paper/figures/fate6.pdf'); plt.close(fig)
        print('figures written')
