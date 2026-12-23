"""Crowding Out the Good, Section "What the model suggests": checks of the advice, in the paper's own model.
    python3 advice.py           prints the checks (all must say ok)
Fate 2 with delayed news: N' = b(d max(Q(t-tau) - u0, 0) - N), Q = q0 - cN. In the scaled variable (Q - u0)/(q0 - u0) only the
gain G = cd and the product b tau matter, so b = 1, u0 = 0, q0 = 1 here. One extra visitor, too few to change the crowd, goes
when the news is good (quality tau ago above the next-best option), or when it is bad, or at any time.
A share s of the crowd may do the opposite of the news: its demand is d(1 - max(Q(t-tau), 0)). Heun's method, 400 steps a delay."""
import math
import numpy as np
from crowd import tau_c, fate1

def run(G, m, s=0.0, laps=600, K=400):                      # G, m = tau / tau_c, s: arrays of one length; returns Q, one column a case
    G, m = np.broadcast_arrays(np.asarray(G, float), np.asarray(m, float)); s = np.broadcast_to(np.asarray(s, float), G.shape)
    dt = np.array([tau_c(g) for g in G]) * m / K; n = laps * K
    N = np.zeros((n + K + 1, len(G)))
    def dem(Nd):
        q = np.maximum(1 - Nd, 0.0); return G * ((1 - s) * q + s * (1 - q))
    for i in range(K, n + K):                                 # N is c times the crowd
        k1 = dem(N[i - K]) - N[i]; k2 = dem(N[i - K + 1]) - (N[i] + dt * k1); N[i + 1] = N[i] + dt * (k1 + k2) / 2
    return 1 - N[K + n // 2:]

def payoffs(Q, age=1, K=400):                                 # mean quality met: news good, news bad, any time; news `age` delays old
    now, old = Q[2 * K:], Q[2 * K - age * K:len(Q) - age * K]; good = old > 0
    f = lambda w: (now * w).sum(0) / np.maximum(w.sum(0), 1)
    med = old > np.median(old, 0)
    return f(good), f(~good), now.mean(0), (~good).mean(0), f(med), f(~med)

if __name__ == '__main__':
    ok = True
    def check(name, cond):
        global ok; ok &= bool(cond); print('ok ' if cond else 'BAD', name)
    gs = [1.1, 1.25, 1.5, 2, 2.5, 3, 4, 5, 7, 10]; ms = [1.05, 1.1, 1.2, 1.35, 1.5, 1.75, 2, 3, 4, 5]
    GG, MM = [x.ravel() for x in np.meshgrid(gs, ms, indexing='ij')]
    Q = run(GG, MM); g, bad, al, share, mg, mb = payoffs(Q); g2, b2, a2, sh2, _, _ = payoffs(Q, 2)
    has = share > 0
    print('cases', len(GG), 'with news below the next-best option at some time', has.sum(), 'swing', np.ptp(Q, 0).min())
    check('going on bad news beats going on good news, wherever bad news occurs', (bad > g)[has].all())
    check('going on good news is worse than going at any time', (g < al)[has].all())
    print('going on bad news beats the next-best option in', int((bad > 0)[has].sum()), 'of', int(has.sum()))
    check('the same with news split at its median, all cases', ((mb > mg) & (mg < al)).all())
    print('news twice as old: the opposite does worse in', int((b2 < g2)[has].sum()), 'of', int(has.sum()))
    print('following good news is worse than staying away in', int((g < 0)[has].sum()))
    for G0, m0 in ((2, 1.2), (2, 2), (5, 2)):
        i = int(np.where((GG == G0) & (MM == m0))[0][0]); print('G', G0, 'tau', m0, 'tau_c: good %.2f bad %.2f any %.2f; twice as old: good %.2f bad %.2f' % tuple(0.2 + 0.8 * v[i] for v in (g, bad, al, g2, b2)))
    print('--- many people doing the opposite')
    ss = np.array([0, .05, .1, .15, .2, .24, .26, .3, .4])
    for G0 in (2.0, 5.0):
        q = run(np.full(len(ss), G0), np.full(len(ss), 2.0), ss); p = payoffs(q)
        sw = np.ptp(q, 0); gain = np.where(sw > 1e-3, p[5] - p[4], 0.0)            # no swing left: the news says nothing
        print('G', G0, 'a share', (1 - 1 / G0) / 2, 'is enough at any delay'); print('  share', ss); print('  swing', sw.round(2)); print('  gain from doing the opposite', gain.round(2))
        check('G %g: the gain from doing the opposite falls as more people do it' % G0, (np.diff(gain) <= 1e-9).all())
    for G0 in (1.5, 2.0, 5.0, 10.0):
        s0 = (1 - 1 / G0) / 2 + 0.02; q = run(np.full(3, G0), np.array([1.5, 5, 50]), np.full(3, s0)); check('G %g: a share %.3f doing the opposite ends the cycle' % (G0, s0), np.ptp(q[len(q) // 2:], 0).max() < 1e-3)
        rest = (1 - s0 * G0) / (1 + (1 - 2 * s0) * G0) if s0 * G0 <= 1 else 1 - s0 * G0
        check('  and quality rests at %.3f, below the plateau %.3f' % (rest, 1 / (1 + G0)), np.abs(q[-1] - rest).max() < 1e-3 and rest < 1 / (1 + G0))
    print('--- the news one delay old, just past the critical delay: correlation with today, against -1/G')
    q = run(np.array([1.5, 2.0, 5.0]), np.full(3, 1.01), laps=3000)
    for j, G0 in enumerate((1.5, 2.0, 5.0)):
        r = np.corrcoef(q[400:, j], q[:-400, j])[0, 1]; check('G %g: %.3f against %.3f' % (G0, r, -1 / G0), abs(r + 1 / G0) < 0.03)
    print('--- fate 1, the page\'s example'); t, N, R, Qh = fate1(); i = int(np.argmin(Qh))
    check('quality 1.00 at the start, 0.08 at the peak, 0.47 at the end', abs(Qh[0] - 1) < 1e-9 and abs(Qh[i] - 0.08) < 0.005 and abs(Qh[-1] - 0.467) < 0.002 and abs(N[i] - N.max()) < 1e-9)
    print('\nALL OK' if ok else '\nSOME CHECKS FAILED')
