"""Search of pi's convergents p_n and q_n, 50,000 < n <= 100,000, for probable primes (continuing Teddy Rook's search to 50,000).
Same method as c12_third_sieve.py in the Rhythm of Numbers paper: certified continued-fraction terms of pi (mpmath at two
precisions, common prefix only), the rhythm sieve modulo every prime below 10^7, then a strong test to base 2 and Baillie-PSW
on survivors. Probable-prime tests, not proofs.
  python3 search.py sieve [q|p]      -> terms.json, sieved.json, survivors.json (and checks the known primes); each kind takes about 8 minutes
  python3 search.py work K W         -> worker K of W tests every W-th survivor, in order of n; state in work_K.json (resumable)
  python3 search.py status           -> progress and results"""
import sys, os, json, time, hashlib
import numpy as np, gmpy2, mpmath
from gmpy2 import mpz
START, N, LIM = 50001, 100000, 10 ** 7
D = os.path.dirname(os.path.abspath(__file__))
def path(f): return os.path.join(D, f)

def pi_terms(dps, n):
    mpmath.mp.dps = dps; x = +mpmath.pi
    num = mpz(int(x.man)) << max(0, x.exp); den = mpz(1) << max(0, -x.exp); out = []
    while den and len(out) < n + 80:
        a, r = gmpy2.f_divmod(num, den); out.append(int(a)); num, den = den, r
    return out

def certified_terms(n):
    dps = int(1.04 * n) + 2000
    A = pi_terms(dps, n); B = pi_terms(dps + 400, n); k = 0
    while k < min(len(A), len(B)) and A[k] == B[k]: k += 1
    assert k - 1 > n + 10, (k, n); assert A[:8] == [3, 7, 15, 1, 292, 1, 1, 1]
    return A[:k - 1]

def sieve(kinds):
    t = time.time()
    if os.path.exists(path('terms.json')): T = json.load(open(path('terms.json')))
    else: T = certified_terms(N); json.dump(T, open(path('terms.json'), 'w'))
    print('terms', len(T), round(time.time() - t), 's', flush=True)
    s = np.ones(LIM, dtype=bool); s[:2] = False
    for i in range(2, int(LIM ** .5) + 1):
        if s[i]: s[i * i::i] = False
    P = np.nonzero(s)[0].astype(np.int64)
    out = json.load(open(path('sieved.json'))) if os.path.exists(path('sieved.json')) else {}
    for kind, (a0, a1) in (('q', (0, 1)), ('p', (1, 3))):
        if kind not in kinds or kind in out: continue
        x0 = np.full_like(P, a0); x1 = np.full_like(P, a1); surv = []
        for n in range(1, N + 1):
            x0, x1 = x1, (T[n] % P * x1 + x0) % P
            if not (x1 == 0).any(): surv.append(n)
        out[kind] = surv; json.dump(out, open(path('sieved.json'), 'w')); print(kind, 'sieve done', round(time.time() - t), 's', flush=True)
    if len(out) < 2: return
    for kind, n in (('q', 25332), ('q', 27651), ('q', 32394), ('q', 37721), ('p', 42037)):
        assert n in out[kind], (kind, n)
    # rebuild the known primes and compare with the site's SHA-256 fingerprints
    want = {('q', 25332): '73f98bd6', ('q', 37721): 'e400a170', ('p', 42037): 'ca837a33'}
    p0, q0, p1, q1 = mpz(1), mpz(0), mpz(T[0]), mpz(1)
    for n in range(1, 42038):
        p0, p1 = p1, T[n] * p1 + p0; q0, q1 = q1, T[n] * q1 + q0
        for kind, x in (('q', q1), ('p', p1)):
            if (kind, n) in want:
                assert hashlib.sha256(str(x).encode()).hexdigest().startswith(want[(kind, n)]), (kind, n)
    print('known primes survive the sieve and match the site', flush=True)
    S = {k: [n for n in v if n >= START] for k, v in out.items()}
    json.dump(S, open(path('survivors.json'), 'w'))
    print('survivors', {k: len(v) for k, v in S.items()}, 'of', N - START + 1, 'each', flush=True)

def work(K, W):
    T = json.load(open(path('terms.json'))); S = json.load(open(path('survivors.json')))
    jobs = sorted((n, k) for k in S for n in S[k])[K::W]
    fn = path('work_%d.json' % K)
    st = json.load(open(fn)) if os.path.exists(fn) else {'done': [], 'prp': [], 'seconds': 0}
    done = {tuple(x) for x in st['done']}; mine = set(jobs)
    p0, q0, p1, q1 = mpz(1), mpz(0), mpz(T[0]), mpz(1)
    for n in range(1, N + 1):
        p0, p1 = p1, T[n] * p1 + p0; q0, q1 = q1, T[n] * q1 + q0
        for k, x in (('q', q1), ('p', p1)):
            if (n, k) in mine and (n, k) not in done:
                t = time.time()
                if gmpy2.is_strong_prp(x, 2) and gmpy2.is_strong_bpsw_prp(x):
                    st['prp'].append([n, k, x.num_digits()])
                    open(path('FOUND.txt'), 'a').write('%s_%d probable prime, %d digits, %s\n' % (k, n, x.num_digits(), time.strftime('%Y-%m-%d %H:%M')))
                    open(path('%s%d.txt' % (k, n)), 'w').write(str(x) + '\n')
                st['done'].append([n, k]); st['seconds'] += time.time() - t; st['last'] = [n, k, time.strftime('%Y-%m-%d %H:%M')]
                json.dump(st, open(fn + '.tmp', 'w')); os.replace(fn + '.tmp', fn)
    st['finished'] = True; json.dump(st, open(fn, 'w'))

def status():
    S = json.load(open(path('survivors.json'))); total = sum(len(v) for v in S.values()); d = 0; prp = []
    for f in sorted(os.listdir(D)):
        if f.startswith('work_') and f.endswith('.json'):
            st = json.load(open(path(f))); d += len(st['done']); prp += st['prp']
            print(f, len(st['done']), 'done, last', st.get('last'), 'finished' if st.get('finished') else '')
    print('tested', d, 'of', total, '; probable primes:', sorted(prp))

if __name__ == '__main__':
    c = sys.argv[1]
    if c == 'sieve': sieve(sys.argv[2] if len(sys.argv) > 2 else 'qp')
    elif c == 'work': work(int(sys.argv[2]), int(sys.argv[3]))
    else: status()
