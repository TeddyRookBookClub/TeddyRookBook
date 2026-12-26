"""Chapter 17 ("A third look"), Section 17.8: the search of pi's convergents from n = 50,001 to 100,000.

The search itself (December 2026) is search100k/search.py: certified terms, the rhythm sieve modulo every prime below
10^7, then a strong test to base 2 and Baillie-PSW on each survivor, in six workers. It found no probable prime.
Before the run it was checked on q_25332 and p_42037, which it reports as probable primes, and its sieve keeps all
five known new primes. Its record is search100k/record.json.
This script recomputes Heuristic 8.3 to n = 100,000 for denominators and numerators (exact Poisson-binomial law), the
chance of finding nothing between 50,000 and 100,000, and the odds of the next one by 200,000 and 400,000.
Writes gen/c12_third_hundred.tex and out/third_hundred.json.  Runtime: about a minute."""
import sys, math, json, os
import numpy as np
import mpmath
import gmpy2
from gmpy2 import mpz
from common import *

NMAX = 100000; ZETA2 = math.pi ** 2 / 6
Q_IDX = [1, 3, 26, 39, 156, 286, 410, 4116, 5174, 6925, 25332, 27651, 32394, 37721]
P_IDX = [0, 2, 4, 6, 25, 31, 93, 194, 268, 438, 1131, 1394, 1597, 6033, 8750, 42037]
REC = json.load(open(os.path.join(HERE, 'search100k', 'record.json')))
assert REC['probable_primes'] == [] and REC['tested'] == REC['survivors']


def terms(dps, n):
    mpmath.mp.dps = dps; x = +mpmath.pi
    num = mpz(int(x.man)) << max(0, x.exp); den = mpz(1) << max(0, -x.exp); out = []
    while den and len(out) < n + 80:
        a, r = gmpy2.f_divmod(num, den); out.append(int(a)); num, den = den, r
    return out


A = terms(int(1.04 * NMAX) + 2000, NMAX); B = terms(int(1.04 * NMAX) + 2400, NMAX)
k = 0
while k < min(len(A), len(B)) and A[k] == B[k]: k += 1
assert k > NMAX + 10 and A[:5] == [3, 7, 15, 1, 292]
T = A[:NMAX + 1]
lnq = np.empty(NMAX); r = None; acc = 0.0
for n in range(1, NMAX + 1):
    a = float(T[n]); r = a if r is None else a + 1 / r
    acc += math.log(r); lnq[n - 1] = acc
lnp = lnq + math.log(math.pi); lnp[0] = math.log(22)
out = {}
for lab, arr, idx in (('Q', lnq, Q_IDX), ('P', lnp, P_IDX)):
    pr = ZETA2 / arr
    dist = np.zeros(81); dist[0] = 1
    for x in pr:
        dist[1:] = dist[1:] * (1 - x) + dist[:-1] * x; dist[0] *= (1 - x)
    cdf = np.cumsum(dist); obs = len(idx)
    none = float(np.exp(np.sum(np.log1p(-pr[50000:]))))
    macro('HuExp' + lab, '%.1f' % pr.sum()); macro('HuObs' + lab, obs)
    macro('HuRange' + lab, '%d--%d' % (int(np.searchsorted(cdf, 0.025)), int(np.searchsorted(cdf, 0.975))))
    macro('HuShare' + lab, '%.2f' % cdf[obs]); macro('HuNew' + lab, '%.2f' % pr[50000:].sum()); macro('HuNone' + lab, '%.2f' % none)
    slope = (arr[-1] - arr[49999]) / (NMAX - 50000)
    for X, name in ((200000, 'TwoHundred'), (400000, 'FourHundred')):
        lam = sum(ZETA2 / (arr[-1] + slope * (n - NMAX)) for n in range(NMAX + 1, X + 1))
        macro('HuOdds' + lab + name, '%d' % round(100 * (1 - math.exp(-lam)))); out['odds_%s_%d' % (lab, X)] = 1 - math.exp(-lam)
    out[lab] = dict(expected=float(pr.sum()), observed=obs, share=float(cdf[obs]), new_expected=float(pr[50000:].sum()), none=none)
out['both_none'] = out['Q']['none'] * out['P']['none']; macro('HuNoneBoth', '%.2f' % out['both_none'])
macro('HuDigitsQ', commas(int(lnq[-1] / math.log(10)) + 1))
for k_, v in (('HuSurvQ', REC['survivors_q']), ('HuSurvP', REC['survivors_p']), ('HuHours', REC['processor_hours'])):
    macro(k_, commas(v) if isinstance(v, int) else v)
json.dump(out, open(os.path.join(OUT, 'third_hundred.json'), 'w'), indent=1)
print(json.dumps(out, indent=1))
write_macros('c12_third_hundred.tex')
