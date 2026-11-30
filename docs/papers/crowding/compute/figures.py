"""Draws the paper's figures into ../paper/figures/ from the models in crowd.py. Illustrative parameters; nothing is fitted to data."""
import math, numpy as np, matplotlib
matplotlib.use('Agg'); import matplotlib.pyplot as plt
from crowd import *
G_, GOLD, ROSE, BLUE, MUT = '#00562f', '#b8963e', '#a8325e', '#1d5fb8', '#566159'
plt.rcParams.update({'font.size': 9, 'axes.spines.top': False, 'axes.spines.right': False, 'figure.dpi': 200, 'savefig.bbox': 'tight', 'font.family': 'DejaVu Sans'})
OUT = '../paper/figures/'

# ---- fate 1
fig, ax = plt.subplots(1, 2, figsize=(7.2, 2.9))
t, N, R, Q = fate1(T=30)
ax[0].plot(t, N, color=G_, lw=1.8, label='crowd $N$'); ax[0].plot(t, R, color=GOLD, lw=1.8, label='reputation $R$'); ax[0].plot(t, Q, color=ROSE, lw=1.8, label='true quality $Q$')
ax[0].axhline(0.2, color=MUT, lw=0.8, ls=':'); ax[0].text(29.5, 0.215, 'next-best option $u_0$', ha='right', fontsize=7.5, color=MUT)
ax[0].set_xlabel('time (entry times)'); ax[0].set_title('a   boom, hangover, plateau', loc='left', fontsize=9); ax[0].legend(frameon=False, fontsize=7.5, loc='upper right'); ax[0].set_ylim(0, 1.05)
rs = np.logspace(-1, 2.5, 22)
for G, col in ((0.5, MUT), (2, G_), (5, ROSE)):
    ax[1].plot(rs, [peak_ratio(G, r) for r in rs], color=col, lw=1.8, label='$G = %g$' % G); ax[1].axhline(1 + G, color=col, lw=0.7, ls='--')
ax[1].set_xscale('log'); ax[1].set_xlabel('entry speed / belief speed, $b/a$'); ax[1].set_ylabel('peak crowd / long-run crowd'); ax[1].set_title('b   the overshoot and its ceiling $1 + G$', loc='left', fontsize=9); ax[1].legend(frameon=False, fontsize=7.5)
fig.tight_layout(); fig.savefig(OUT + 'fate1.pdf'); plt.close(fig)

# ---- fate 2
fig, ax = plt.subplots(1, 3, figsize=(7.2, 2.7), gridspec_kw={'width_ratios': [1.25, 1, 0.9]})
tc = tau_c(2); Ns = 2 * (plateau(2) - 0.2)
for k, col, lab in ((0.8, GOLD, 'delay 20% below $\\tau_c$'), (1.2, G_, 'delay 20% above $\\tau_c$')):
    t, N = fate2(G=2, tau=k * tc, T=60, dt=0.004); ax[0].plot(t, N, color=col, lw=1.5, label=lab)
ax[0].axhline(Ns, color=MUT, lw=0.8, ls=':'); ax[0].set_xlabel('time (entry times)'); ax[0].set_ylabel('crowd $N$'); ax[0].set_title('a   $G = 2$', loc='left', fontsize=9); ax[0].legend(frameon=False, fontsize=7, loc='upper right'); ax[0].set_ylim(0, 2.1)
Gs = np.linspace(1.02, 8, 300); ax[1].plot(Gs, [tau_c(g_) for g_ in Gs], color=G_, lw=1.8); ax[1].fill_between(Gs, [tau_c(g_) for g_ in Gs], 6, color=G_, alpha=0.12)
ax[1].axvline(1, color=MUT, lw=0.8, ls=':'); ax[1].set_xlim(0, 8); ax[1].set_ylim(0, 5); ax[1].text(4.6, 2.6, 'cycles forever', color=G_, fontsize=8, ha='center'); ax[1].text(0.5, 2.5, 'settles\nat any\ndelay', color=MUT, fontsize=7.5, ha='center'); ax[1].text(4.6, 0.12, 'settles', color=MUT, fontsize=7.5, ha='center')
ax[1].set_xlabel('feedback gain $G$'); ax[1].set_ylabel('delay $\\tau$ (entry times)'); ax[1].set_title('b   where cycles occur', loc='left', fontsize=9)
ns = np.arange(3, 13); ax[2].plot(ns - 1, [secant(int(n)) for n in ns], 'o-', color=G_, ms=4, lw=1.4); ax[2].axhline(1, color=MUT, lw=0.8, ls=':')
ax[2].set_xlabel('stages news passes through'); ax[2].set_ylabel('gain needed to cycle'); ax[2].set_title('c   hands, not only age', loc='left', fontsize=9); ax[2].set_ylim(0, 8.6)
fig.tight_layout(); fig.savefig(OUT + 'fate2.pdf'); plt.close(fig)

# ---- fate 3
fig, ax = plt.subplots(1, 2, figsize=(7.2, 2.9))
ms, Rs = m_star(); R = np.linspace(0.02, 0.999, 4000); m = g(R) / ms
ax[0].plot(m[R >= Rs], R[R >= Rs], color=G_, lw=1.8, label='working channel (stable)'); ax[0].plot(m[R <= Rs], R[R <= Rs], color=MUT, lw=1.2, ls='--', label='tipping line (unstable)'); ax[0].plot([0, 2], [0, 0], color=ROSE, lw=2.2, label='dead channel (stable)')
ax[0].plot([1], [Rs], 'o', color=G_, ms=4); ax[0].set_xlim(0, 2); ax[0].set_ylim(-0.03, 1.02); ax[0].set_xlabel('pressure $m / m^*$'); ax[0].set_ylabel('trust $R$'); ax[0].set_title('a   resting points', loc='left', fontsize=9); ax[0].legend(frameon=False, fontsize=7.5, loc='upper right')
ramp = lambda t: ms * min(1.6, 0.4 + 1.2 * t / 300.0) if t < 400 else 0.2 * ms
t, Rr, H, L = fate3(ramp, T=700.0)
ax[1].plot(t, Rr, color=G_, lw=1.8, label='trust $R$'); ax[1].plot(t, [ramp(x) / ms / 1.6 for x in t], color=GOLD, lw=1.3, label='pressure (scaled; peak $1.6\\,m^*$)')
ax[1].set_xlabel('time'); ax[1].set_title('b   pressure rises, then falls to $0.2\\,m^*$', loc='left', fontsize=9); ax[1].legend(frameon=False, fontsize=7.5, loc='upper right'); ax[1].set_ylim(-0.03, 1.15)
fig.tight_layout(); fig.savefig(OUT + 'fate3.pdf'); plt.close(fig)

# ---- fate 4
fig, ax = plt.subplots(1, 2, figsize=(7.2, 2.7), gridspec_kw={'width_ratios': [1.6, 1]})
t, x, y, z = fate4(T=110.0); k = t > 40
ax[0].plot(t[k] - 40, (1 + x[k]) / 2, color=G_, lw=1.8, label='insiders in venue A'); ax[0].plot(t[k] - 40, (1 + y[k]) / 2, color=ROSE, lw=1.8, label='followers in venue A')
ax[0].set_ylim(-0.02, 1.25); ax[0].set_yticks([0, 0.5, 1]); ax[0].set_xlabel('time'); ax[0].set_ylabel('share of the group'); ax[0].set_title('a   the chase ($\\gamma = 1$)', loc='left', fontsize=9); ax[0].legend(frameon=False, fontsize=7.5, loc='upper right', ncol=2)
gs = np.linspace(0.1, 3, 30); stay = []
for g_ in gs:
    st = chase_stats(gamma=float(g_), T=300.0); stay.append(st['stay'] if st['chase'] else np.nan)
ax[1].plot(gs, stay, 'o-', color=G_, ms=3, lw=1.3); ax[1].axvspan(0, 0.442, color=MUT, alpha=0.12); ax[1].text(0.22, 12, 'both\nsettle\nin one\nvenue', fontsize=7, color=MUT, ha='center')
ax[1].set_xlabel('insiders\' aversion $\\gamma$'); ax[1].set_ylabel('time insiders stay in a venue'); ax[1].set_title('b   stronger aversion, faster chase', loc='left', fontsize=9); ax[1].set_xlim(0, 3)
fig.tight_layout(); fig.savefig(OUT + 'fate4.pdf'); plt.close(fig)
print('figures written')
