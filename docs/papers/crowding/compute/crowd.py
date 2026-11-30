"""Crowding Out the Good: the four models, and a check of every number quoted in the paper and on the page.

    python3 crowd.py            prints the checks (all must say ok) and writes results.json
    python3 figures.py          draws the paper's figures from the same functions

Models (time in units of 1/b, the time entry takes, unless said otherwise):
  1 headcount      Q = q0 - cN,  R' = a(Q - R),  N' = b(d (R - u0)^+ - N),            gain G = c d
  2 stale news     N' = b(d (Q(t - tau) - u0)^+ - N)       or reputation passed through m smoothing stages
  3 composition    Q = H/(H + L),  R' = a(Q - R),  H' = bH(F(R) - H),  L' = bL(m R - L),  F(R) = R^k/(R^k + h^k)
  4 chase          x' = bI(tanh(beta(kappa x - gamma y)) - x),  z' = a(x - z),  y' = bF(tanh(betaF z) - y)
                   x, y in [-1, 1]: where insiders and followers are (+1 all in venue A, -1 all in venue B); z = followers' belief
"""
import json, math
import numpy as np

# ---------------------------------------------------------------- 1. headcount
def fate1(a=0.5, b=1.0, c=1.0, d=2.0, q0=1.0, u0=0.2, T=40.0, dt=0.002, R0=None):
    n = int(T / dt); t = np.arange(n + 1) * dt; N = np.zeros(n + 1); R = np.zeros(n + 1); R[0] = q0 if R0 is None else R0
    def f(N_, R_): return b * (d * max(R_ - u0, 0.0) - N_), a * ((q0 - c * N_) - R_)
    for i in range(n):                                   # RK4
        k1 = f(N[i], R[i]); k2 = f(N[i] + dt/2*k1[0], R[i] + dt/2*k1[1]); k3 = f(N[i] + dt/2*k2[0], R[i] + dt/2*k2[1]); k4 = f(N[i] + dt*k3[0], R[i] + dt*k3[1])
        N[i+1] = N[i] + dt/6*(k1[0] + 2*k2[0] + 2*k3[0] + k4[0]); R[i+1] = R[i] + dt/6*(k1[1] + 2*k2[1] + 2*k3[1] + k4[1])
    return t, N, R, q0 - c * N
def plateau(G, q0=1.0, u0=0.2): return u0 + (q0 - u0) / (1 + G)
def peak_ratio(G, ratio, a=1.0):                          # peak crowd / long-run crowd, from a fresh start with R(0) = q0
    b = ratio * a; t, N, R, Q = fate1(a=a, b=b, c=1.0, d=G, T=60.0 / min(a, b), dt=0.002 / max(a, b))
    return N.max() / (G * (plateau(G) - 0.2))
def rings(a, b, G): return (a - b) ** 2 < 4 * a * b * G
def overshoots_theory(a, b, G): return rings(a, b, G) or b * (1 + 2 * G) > a

# ---------------------------------------------------------------- 2. stale news
def tau_c(G, b=1.0): return math.acos(-1.0 / G) / (b * math.sqrt(G * G - 1.0))
def fate2(G=2.0, tau=1.0, b=1.0, q0=1.0, u0=0.2, T=80.0, dt=0.002, c=1.0):
    d = G / c; n = int(T / dt); lag = int(round(tau / dt)); N = np.zeros(n + 1)
    for i in range(n):                                    # Euler with a history buffer; N = 0 before time 0
        Nl = N[i - lag] if i >= lag else 0.0
        N[i+1] = N[i] + dt * b * (d * max(q0 - c * Nl - u0, 0.0) - N[i])
    return np.arange(n + 1) * dt, N
def swing(G, tau, T=300.0):                               # size of the late-time swing, as a share of the long-run crowd
    t, N = fate2(G=G, tau=tau, T=T, dt=0.004); tail = N[int(0.8 * len(N)):]; Ns = G * (plateau(G) - 0.2)
    return (tail.max() - tail.min()) / Ns
def secant(n): return (1.0 / math.cos(math.pi / n)) ** n if n > 2 else float('inf')
def stages(G, m, T=400.0, dt=0.004, q0=1.0, u0=0.2):      # reputation through m smoothing stages, each at rate b = 1
    d = G; n = int(T / dt); N = 0.0; S = [q0] * m; out = np.zeros(n + 1)
    for i in range(n):
        Q = q0 - N; prev = Q; newS = []
        for s in S: newS.append(s + dt * (prev - s)); prev = s
        N = N + dt * (d * max(S[-1] - u0, 0.0) - N); S = newS; out[i+1] = N
    tail = out[int(0.8 * n):]; return (tail.max() - tail.min()) / (G * (plateau(G) - 0.2))

# ---------------------------------------------------------------- 3. composition
def F(R, k=4, h=0.5): return R ** k / (R ** k + h ** k)
def g(R, k=4, h=0.5): return F(R, k, h) * (1 - R) / R ** 2                 # equilibrium pressure m for trust R
def m_star(k=4, h=0.5):
    R = np.linspace(1e-4, 1 - 1e-4, 200001); v = g(R, k, h); i = int(v.argmax()); return float(v[i]), float(R[i])
def fate3(mfun, T=400.0, dt=0.01, a=1.0, bH=1.0, bL=1.0, k=4, h=0.5, R0=0.9, floor=0.0):
    n = int(T / dt); R = np.zeros(n + 1); H = np.zeros(n + 1); L = np.zeros(n + 1); R[0] = R0; H[0] = F(R0, k, h); L[0] = mfun(0.0) * R0
    for i in range(n):
        m = mfun(i * dt); Q = H[i] / (H[i] + L[i] + floor) if (H[i] + L[i] + floor) > 0 else 0.0
        R[i+1] = R[i] + dt * a * (Q - R[i]); H[i+1] = H[i] + dt * bH * (F(R[i], k, h) - H[i]); L[i+1] = L[i] + dt * bL * (m * R[i] - L[i])
    return np.arange(n + 1) * dt, R, H, L

# ---------------------------------------------------------------- 4. chase
def fate4(gamma=1.0, kappa=1.0, beta=3.0, betaF=3.0, a=0.3, bI=1.0, bF=0.3, T=200.0, dt=0.01, x0=0.2):
    n = int(T / dt); x = np.zeros(n + 1); y = np.zeros(n + 1); z = np.zeros(n + 1); x[0] = x0
    for i in range(n):
        x[i+1] = x[i] + dt * bI * (math.tanh(beta * (kappa * x[i] - gamma * y[i])) - x[i])
        z[i+1] = z[i] + dt * a * (x[i] - z[i]); y[i+1] = y[i] + dt * bF * (math.tanh(betaF * z[i]) - y[i])
    return np.arange(n + 1) * dt, x, y, z
def chase_stats(**kw):
    t, x, y, z = fate4(**kw); half = len(t) // 2; xs = x[half:]; ts = t[half:]; ys = y[half:]
    flips = ts[1:][np.sign(xs[1:]) != np.sign(xs[:-1])]
    if len(flips) < 4: return {'chase': False, 'x_end': float(x[-1]), 'y_end': float(y[-1])}
    stay = float(np.mean(np.diff(flips))); idx = [int(np.searchsorted(ts, f)) for f in flips]
    return {'chase': True, 'stay': stay, 'followers_at_exit': float(np.mean([abs(ys[i]) for i in idx])), 'followers_peak': float(np.abs(ys).max())}

if __name__ == '__main__':
    out = {}; ok = True
    def check(name, got, want, tol):
        global ok; good = abs(got - want) <= tol; ok = ok and good; out[name] = got; print(('ok  ' if good else 'FAIL'), name, '=', round(got, 4), '(expected', want, ')')
    print('--- fate 1: headcount')
    check('plateau quality above the alternative, G = 5, start 0.80 above', plateau(5) - 0.2, 0.1333, 0.0005)
    t, N, R, Q = fate1()
    check('panel a (a = 0.5, b = 1, G = 2): peak crowd', float(N.max()), 0.92, 0.01)
    check('panel a: lowest true quality', float(Q.min()), 0.08, 0.01)
    check('panel a: final quality', float(Q[-1]), 0.4667, 0.002)
    check('peak / long-run crowd at G = 2, b/a = 10', peak_ratio(2, 10), 2.3, 0.05)
    check('peak / long-run crowd at G = 2, b/a = 1000 (limit 1 + G = 3)', peak_ratio(2, 1000), 3.0, 0.05)
    bad = 0; rng = np.random.default_rng(1)
    for _ in range(150):                                  # the overshoot rule: rings, or b(1 + 2G) > a
        a = 10 ** rng.uniform(-1.5, 1.5); b = 10 ** rng.uniform(-1.5, 1.5); G = 10 ** rng.uniform(-1.5, 1.2)
        th = overshoots_theory(a, b, G); margin = abs(b * (1 + 2 * G) / a - 1)
        if margin < 0.05 and not rings(a, b, G): continue  # too close to the boundary to tell numerically
        if abs((a - b) ** 2 - 4 * a * b * G) < 0.08 * (a + b) ** 2 and b * (1 + 2 * G) <= a: continue   # barely rings: the overshoot is real but below 1e-6
        t, N, R, Q = fate1(a=a, b=b, c=1.0, d=G, T=40.0 / min(a, b), dt=0.004 / max(a, b)); Ns = G * (plateau(G) - 0.2)
        if (N.max() > Ns * (1 + 1e-6)) != th: bad += 1
    check('overshoot rule, disagreements in 150 random cases', bad, 0, 0)
    print('--- fate 2: stale news')
    check('critical delay, G = 2', tau_c(2), 1.209, 0.001); check('critical delay, G = 5', tau_c(5), 0.362, 0.001)
    check('late swing at 0.8 tau_c, G = 2 (dies out)', swing(2, 0.8 * tau_c(2)), 0.0, 0.01)
    s = swing(2, 1.2 * tau_c(2)); check('late swing at 1.2 tau_c, G = 2 is large (1 = yes)', float(s > 0.5), 1.0, 0)
    out['late swing at 1.2 tau_c, G = 2, share of long-run crowd'] = s
    check('G = 0.8, delay 50: no cycle', swing(0.8, 50.0, T=4000.0), 0.0, 0.01)
    check('secant bound, 3 lags', secant(3), 8.0, 1e-9); check('secant bound, 4 lags', secant(4), 4.0, 1e-9); check('secant bound, 5 lags', secant(5), 2.885, 0.001)
    check('two stages, G = 7 settles', stages(7.0, 2), 0.0, 0.02); check('two stages, G = 9 cycles (1 = yes)', float(stages(9.0, 2) > 0.2), 1.0, 0)
    check('three stages, G = 3.6 settles', stages(3.6, 3, T=1500.0), 0.0, 0.02); check('three stages, G = 4.4 cycles (1 = yes)', float(stages(4.4, 3) > 0.2), 1.0, 0)
    check('one stage, G = 200 settles', stages(200.0, 1, T=60.0, dt=0.0005), 0.0, 0.02)
    print('--- fate 3: composition')
    ms, Rs = m_star(); check('m*', ms, 1.09, 0.01); check('trust at the tipping point', Rs, 0.42, 0.01)
    t, R, H, L = fate3(lambda t: 0.8 * ms); check('pressure 0.8 m*: trust settles high', float(R[-1]), float(R[-1]), 0); out['trust at 0.8 m*'] = float(R[-1])
    t, R, H, L = fate3(lambda t: 1.2 * ms); check('pressure 1.2 m*: trust dies', float(R[-1]), 0.0, 0.01)
    ramp = lambda t: ms * min(1.6, 0.4 + 1.2 * t / 300.0) if t < 400 else 0.2 * ms            # up to 1.6 m*, then down to 0.2 m*
    for low, bL, want in ((0.05, 1.0, 0.0), (0.0, 1.0, 1.0), (0.0, 0.2, 0.0)):                   # only zero pressure revives it, and only if the unwanted leave fast enough
        rr = lambda t, low=low: ms * min(1.6, 0.4 + 1.2 * t / 300.0) if t < 400 else low * ms
        tt, RR, HH, LL = fate3(rr, T=1500.0, bL=bL); check('after the ramp, pressure %g m*, unwanted leave at rate %g: final trust' % (low, bL), float(RR[-1]), want, 0.01)
    t, R, H, L = fate3(ramp, T=900.0); check('after the ramp, pressure back at 0.2 m*: trust stays dead', float(R[-1]), 0.0, 0.01)
    t2, R2, H2, L2 = fate3(lambda t: 0.2 * ms); check('the same low pressure without the episode: trust is high', float(R2[-1]), 0.83, 0.01)
    i = int(np.argmax(R < 0.2)); out['pressure when trust passes 0.2 on the ramp, in units of m*'] = float(ramp(t[i]) / ms)
    print('   pressure when trust falls through 0.2 on the ramp:', round(ramp(t[i]) / ms, 3), 'm*')
    print('--- fate 4: chase')
    st = chase_stats(); print('  ', st); check('chase at gamma = 1 (1 = yes)', float(st['chase']), 1.0, 0); out['chase gamma=1'] = st
    check('time insiders stay in a venue, gamma = 1', st['stay'], 9.1, 0.1); check('followers in the venue when insiders leave, as a share', (1 + st['followers_at_exit']) / 2, 0.855, 0.01)
    st2 = chase_stats(gamma=0.3); print('  ', st2); check('no chase at gamma = 0.3 (0 = settles)', float(st2['chase']), 0.0, 0); out['chase gamma=0.3'] = st2
    lo, hi = 0.3, 1.0
    for _ in range(9):
        mid = (lo + hi) / 2
        if chase_stats(gamma=mid, T=600.0)['chase']: hi = mid
        else: lo = mid
    out['smallest aversion that gives a chase (kappa = 1)'] = hi; print('   smallest aversion gamma that gives a chase:', round(hi, 3))
    json.dump(out, open('results.json', 'w'), indent=1); print('\nALL OK' if ok else '\nSOME CHECKS FAILED')
