/* Crowding Out the Good, Section 7: doing the opposite of old news, in many random cases.
     gcc -O3 -march=native -o advice advice.c -lm
     ./advice 1000000 1 10 5      cases, seed, largest gain, largest delay (in units of tau_c); about 9 minutes on one core
     ./advice 200000 1 20 10      the wider range, where the yes-or-no rule can fail
   Model, scaled as in advice.py: q' = 1 - q - G max(q(t - tau), 0). Gain and delay are drawn log-uniformly from 1.05 up.
   Heun's method, 200 steps a delay, 500 delays, the first half dropped. The outcome of a case has no randomness in it:
   only the choice of cases is random. */
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
static unsigned long long s;
static double u(void) { s ^= s << 13; s ^= s >> 7; s ^= s << 17; return (s >> 11) * (1.0 / 9007199254740992.0); }
int main(int c, char **v) {
  int M = atoi(v[1]); double Gx = atof(v[3]), mx = atof(v[4]); enum { K = 200, L = 500 };
  int st = K * L; double *N = malloc(sizeof(double) * (st + K + 2)); s = 88172645463325252ULL + 7919ULL * atoll(v[2]);
  long never = 0, fail = 0, home = 0, back = 0; double fG = 1e9, hG = 1e9, hm = 1e9, idmax = 0;
  for (int j = 0; j < M; j++) {
    double G = exp(log(1.05) + u() * log(Gx / 1.05)), m = exp(log(1.05) + u() * log(mx / 1.05));
    double h = acos(-1 / G) / sqrt(G * G - 1) * m / K, x0 = u();
    for (int i = 0; i <= K; i++) N[i] = x0;
    for (int i = K; i < st + K; i++) {
      double a = 1 - N[i - K], b = 1 - N[i - K + 1]; a = a > 0 ? G * a : 0; b = b > 0 ? G * b : 0;
      double k = a - N[i]; N[i + 1] = N[i] + h * (k + b - (N[i] + h * k)) / 2;
    }
    double A = 0, A2 = 0, r = 0, qr = 0, g = 0, b = 0, g2 = 0, b2 = 0; long T = 0, ng = 0, nb = 0, ng2 = 0, nb2 = 0;
    for (int i = K + st / 2; i <= st + K; i++) {
      double q = 1 - N[i], o = 1 - N[i - K], o2 = 1 - N[i - 2 * K], p = o > 0 ? o : 0;
      T++; A += q; A2 += q * q; r += p; qr += q * p;
      if (o > 0) { g += q; ng++; } else { b += q; nb++; }
      if (o2 > 0) { g2 += q; ng2++; } else { b2 += q; nb2++; }
    }
    A /= T; double V = A2 / T - A * A, id = fabs(qr / T - A * r / T + V / G) / V; if (id > idmax) idmax = id;
    if (!nb) { never++; continue; }                                   /* the news never falls below the next-best option */
    g /= ng; b /= nb;
    if (b <= A || g >= A) { fail++; if (G < fG) fG = G; }
    if (b <= 0) { home++; if (G < hG) hG = G; if (m < hm) hm = m; }
    if (b2 / nb2 < g2 / ng2) back++;
  }
  printf("cases %d; news never bad %ld\n", M, never);
  printf("bad news not better than a random time, or good news not worse: %ld", fail); if (fail) printf(" (smallest gain %.2f)", fG);
  printf("\nstaying away better than going on bad news: %ld (smallest gain %.2f, smallest delay %.2f tau_c)\n", home, hG, hm);
  printf("news twice as old, the opposite does worse: %ld\n", back);
  printf("Proposition 17, largest relative error of the covariance formula: %.4f\n", idmax);
}
