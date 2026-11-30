"""Builds the infographic "Crowding Out the Good" (static/img/infographics/crowding-out-the-good.jpg and -thumb.jpg).

    python3 build.py        needs Playwright's Chromium, Pillow, and the fonts Crimson Text and DM Sans

Every curve is computed from the paper's models (../compute/crowd.py, deep.py); the lists come from data/crowding/main.yaml.
"""
import sys, os, math, re
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, '../../../..'))
sys.path.insert(0, os.path.join(HERE, '../compute'))
import crowd, deep

G = '#00562f'; DG = '#004225'; GOLD = '#b8963e'; BLUE = '#2f6fb0'; RED = '#b3402a'; BROWN = '#8a5a00'; INK = '#1c2420'; MUT = '#5d6963'

def poly(xs, ys, x0, x1, y0, y1, W, H, color, width=4, dash=''):
    step = max(1, len(xs) // 300); pts = ' '.join('%.1f,%.1f' % ((x - x0) / (x1 - x0) * W, H - (y - y0) / (y1 - y0) * H) for x, y in zip(xs[::step], ys[::step]))
    return '<polyline fill="none" stroke="%s" stroke-width="%s" stroke-linejoin="round" stroke-linecap="round" %s points="%s"/>' % (color, width, ('stroke-dasharray="%s"' % dash) if dash else '', pts)
def frame(W, H, inner, base=None, label=''):
    b = '' if base is None else '<line x1="0" x2="%d" y1="%.1f" y2="%.1f" stroke="%s" stroke-width="2" stroke-dasharray="7 7"/>' % (W, base, base, MUT)
    return '<svg viewBox="-4 -8 %d %d" width="100%%" role="img" aria-label="%s"><line x1="0" x2="%d" y1="%d" y2="%d" stroke="#c9d1cc" stroke-width="2"/>%s%s</svg>' % (W + 8, H + 16, label, W, H, H, b, inner)

# the four small pictures
W, H = 620, 230
t, N, R, Q = crowd.fate1(T=22.0)
c1 = frame(W, H, poly(t, Q, 0, 22, 0, 1.05, W, H, BLUE, 3.5) + poly(t, R, 0, 22, 0, 1.05, W, H, GOLD, 3.5) + poly(t, N, 0, 22, 0, 1.05, W, H, G, 5), base=H - 0.2 / 1.05 * H, label='The crowd rises past its lasting level and settles back.')
t2, N2 = crowd.fate2(G=2.0, tau=1.45, T=60.0); Ns = 2 * (crowd.plateau(2) - 0.2)
c2 = frame(W, H, poly(t2, N2, 0, 60, 0, 1.45, W, H, G, 5), base=H - Ns / 1.45 * H, label='The crowd surges and empties without end.')
ms, Rs = crowd.m_star(); mf = lambda t: ms * (0.2 if t < 50 else 0.2 + 1.4 * (t - 50) / 200 if t < 250 else 1.6 if t < 320 else 0.2)
t3, R3, H3, L3 = crowd.fate3(mf, T=650.0, R0=0.83)
c3 = frame(W, H, poly(t3, [mf(x) / ms for x in t3], 0, 650, 0, 2, W, H, GOLD, 3.5, '10 8') + poly(t3, R3, 0, 650, 0, 2, W, H, G, 5), base=H - 1 / 2 * H, label='Pressure rises past the tipping level; trust falls to zero and stays there after the pressure is cut.')
t4, x4, y4, z4 = crowd.fate4(T=90.0)
c4 = frame(W, H, poly(t4, (1 + y4) / 2, 0, 90, -0.03, 1.03, W, H, GOLD, 3.5) + poly(t4, (1 + x4) / 2, 0, 90, -0.03, 1.03, W, H, G, 5), base=H / 2, label='Insiders flip between two venues and followers trail behind them.')

# hysteresis picture
HW, HH = 330, 215
Ru = np.linspace(Rs, 0.999, 200); Rl = np.linspace(0.02, Rs, 200)
hyst = frame(HW, HH, poly(crowd.g(Ru) / ms, Ru, 0, 1.6, 0, 1.05, HW, HH, G, 5) + poly(crowd.g(Rl) / ms, Rl, 0, 1.6, 0, 1.05, HW, HH, MUT, 3, '8 7') + '<line x1="0" x2="%d" y1="%d" y2="%d" stroke="%s" stroke-width="6"/>' % (HW, HH - 2, HH - 2, RED)
    + '<line x1="%.1f" x2="%.1f" y1="0" y2="%d" stroke="%s" stroke-width="2" stroke-dasharray="6 6"/>' % (HW / 1.6, HW / 1.6, HH, MUT)
    + '<text x="%.1f" y="18" font-size="19" fill="%s" text-anchor="start">tipping level</text>' % (HW / 1.6 + 8, MUT)
    + '<text x="16" y="60" font-size="20" font-weight="700" fill="%s">working</text><text x="16" y="%d" font-size="20" font-weight="700" fill="%s">dead</text>' % (G, HH - 14, RED), label='Trust against pressure: a working branch that ends at the tipping level, and a dead state along the bottom.')

# regime map: dislike (across) against follower speed (up, log scale)
MW, MH = 340, 235; gs, xs = deep.gamma_star(); X = lambda g: g / 3.0 * MW; Y = lambda r: MH - (math.log10(r) + 1.5) / 3.5 * MH
rr = [r for r in 10 ** np.linspace(math.log10(4.001), 2, 300) if deep.gamma_mix(r, r) <= 3.0]; gm = [deep.gamma_mix(r, r) for r in rr]
mixpoly = ' '.join('%.1f,%.1f' % (X(g), Y(r)) for g, r in zip(gm, rr))
regime = '<svg viewBox="-56 -8 %d %d" width="100%%" role="img" aria-label="Map of outcomes: settle together at low dislike, a chase beyond it, and an even mix when followers are very fast.">' % (MW + 64, MH + 60) + \
    '<rect x="0" y="0" width="%.1f" height="%d" fill="#cfe3d6"/><rect x="%.1f" y="0" width="%.1f" height="%d" fill="#f0c9bf"/>' % (X(gs), MH, X(gs), MW - X(gs), MH) + \
    '<polygon fill="#d5dff0" points="%.1f,%.1f %s %d,%.1f %d,0 %.1f,0"/>' % (X(deep.gamma0()), Y(4.0), mixpoly, MW, Y(rr[-1]), MW, X(deep.gamma0())) + \
    '<polyline fill="none" stroke="%s" stroke-width="3" points="%s"/><line x1="%.1f" x2="%.1f" y1="0" y2="%d" stroke="%s" stroke-width="3"/>' % (BLUE, mixpoly, X(gs), X(gs), MH, DG) + \
    '<text x="%.1f" y="%d" font-size="21" font-weight="700" fill="%s" text-anchor="middle" transform="rotate(-90 %.1f %d)">settle</text>' % (X(gs) / 2 + 7, MH - 60, DG, X(gs) / 2 + 7, MH - 60) + \
    '<text x="%.1f" y="%d" font-size="23" font-weight="700" fill="%s" text-anchor="middle">chase</text><text x="%.1f" y="40" font-size="21" font-weight="700" fill="%s" text-anchor="middle">even mix</text>' % (X(1.9), MH - 75, RED, X(1.35), BLUE) + \
    ''.join('<text x="-8" y="%.1f" font-size="17" fill="%s" text-anchor="end">%s</text>' % (Y(r) + 6, MUT, lab) for r, lab in ((0.1, 'slow'), (1, '1'), (10, '10'), (70, 'fast'))) + \
    ''.join('<text x="%.1f" y="%d" font-size="17" fill="%s" text-anchor="middle">%s</text>' % (X(g), MH + 22, MUT, g) for g in (0, 1, 2, 3)) + \
    '<text x="%.1f" y="%d" font-size="18" fill="%s" text-anchor="middle">insiders’ dislike of followers →</text><text x="-40" y="%.1f" font-size="18" fill="%s" text-anchor="middle" transform="rotate(-90 -40 %.1f)">follower speed →</text></svg>' % (MW / 2, MH + 46, INK, MH / 2, INK, MH / 2)

# stages bars
bars = ''.join('<div class="bar"><b style="height:%dpx"></b><span>%s</span><em>%s</em></div>' % (h, lab, v) for h, lab, v in ((150, '1 stage', 'never'), (120, '2', 'above 8'), (60, '3', 'above 4'), (43, '4', 'above 2.9'), (15, 'many', 'above 1')))

# lists from the site's data file
src = open(os.path.join(ROOT, 'data/crowding/main.yaml'), encoding='utf-8').read()
mech = re.findall(r'- \{ key: (\w+), title: "([^"]+)", line: "([^"]+)"', src); ex = re.findall(r'- \{ m: (\w+), ex: "((?:[^"\\]|\\.)*)"', src)
groups = ''.join('<div class="grp"><h4>%s</h4><p class="gl">%s</p><ul>%s</ul></div>' % (t, l, ''.join('<li>%s</li>' % e.replace('\\"', '"') for m, e in ex if m == k)) for k, t, l in mech)

css = """
*{box-sizing:border-box}html,body{margin:0}body{width:1600px;background:#f6f3ea;color:#1c2420;font:23px/1.42 'DM Sans',sans-serif}
h1,h2,h3,h4{font-family:'Crimson Text',Georgia,serif;margin:0}
header{background:#004225;color:#fff;padding:54px 70px 50px;border-bottom:8px solid #b8963e;text-align:center}
header .eye{font-size:19px;letter-spacing:.22em;text-transform:uppercase;color:#d9c48a;font-weight:700;margin:0 0 6px}
header h1{font-size:108px;line-height:1.02;font-weight:700}
header .sub{font-size:33px;margin:14px auto 0;max-width:1180px;color:#e9efe9;font-family:'Crimson Text',serif;font-style:italic}
section{padding:46px 70px 8px}
h2{font-size:54px;color:#004225;line-height:1.1}h2 small{display:block;font:500 24px 'DM Sans',sans-serif;color:#5d6963;margin-top:4px}
.story{display:grid;grid-template-columns:1fr 46px 1fr 46px 1fr;gap:10px;align-items:stretch;margin-top:24px}
.story div.s{background:#fff;border:2px solid #d9dfdb;border-radius:20px;padding:22px 26px}
.story .n{display:inline-block;width:44px;height:44px;border-radius:50%;background:#004225;color:#fff;font-weight:700;text-align:center;line-height:44px;margin-right:10px}
.story h3{display:inline;font-size:34px}.story p{margin:10px 0 0}
.story .arr{align-self:center;font-size:46px;color:#b8963e;text-align:center;font-weight:700}
.turn{font:italic 31px 'Crimson Text',serif;text-align:center;margin:26px 0 0;color:#004225}
.grid{display:grid;grid-template-columns:170px 1fr 1fr;gap:18px;margin-top:22px}
.grid .ax{font-weight:700;color:#5d6963;font-size:22px;display:flex;align-items:center;line-height:1.25}
.grid .top{justify-content:center;text-align:center;padding-bottom:2px}
.fate{background:#fff;border:2px solid #d9dfdb;border-radius:22px;padding:22px 26px 18px;border-top:10px solid var(--c)}
.fate h3{font-size:46px;color:var(--c);line-height:1}.fate .k{font-size:17px;letter-spacing:.12em;text-transform:uppercase;font-weight:700;color:#5d6963;margin:0 0 4px}
.fate p{margin:8px 0 6px}.fate .eg{color:#5d6963;font-size:20px;margin:6px 0 0}
.leg{font-size:18px;color:#5d6963;margin:2px 0 0}.leg i{display:inline-block;width:30px;border-top:5px solid;vertical-align:middle;margin:0 6px 0 14px}.leg i:first-child{margin-left:0}
.math{display:grid;grid-template-columns:1fr 1fr;gap:20px;margin-top:22px}
.m{background:#fff;border:2px solid #d9dfdb;border-radius:22px;padding:24px 28px;border-left:12px solid var(--c)}
.m h3{font-size:38px;color:var(--c)}.m .big{font:700 40px/1.12 'Crimson Text',serif;margin:8px 0 10px}
.m ul{margin:8px 0 0;padding-left:26px}.m li{margin:7px 0}
.m .two{display:grid;grid-template-columns:1.05fr 1fr;gap:18px;align-items:center}
.f{font:italic 600 27px 'Crimson Text',serif;background:#f6f3ea;border-radius:12px;padding:8px 14px;display:inline-block;margin:4px 0}
.bars{display:flex;gap:16px;align-items:flex-end;height:215px;margin-top:6px}.bar{flex:1;text-align:center;font-size:18px;display:flex;flex-direction:column;justify-content:flex-end;height:100%}
.bar b{display:block;background:#2f6fb0;border-radius:8px 8px 0 0;opacity:.85}.bar span{font-weight:700;margin-top:4px}.bar em{font-style:normal;color:#5d6963;font-size:17px}
.bar:first-child b{background:repeating-linear-gradient(45deg,#cfd6d2,#cfd6d2 8px,#e6ebe8 8px,#e6ebe8 16px)}
.cap{font-size:18px;color:#5d6963;margin:4px 0 0;line-height:1.3}
.groups{display:grid;grid-template-columns:repeat(5,1fr);gap:14px;margin-top:22px}
.grp{background:#fff;border:2px solid #d9dfdb;border-radius:18px;padding:18px 18px 12px}.grp h4{font-size:32px;color:#004225}.grp .gl{font-size:18px;color:#8a5a00;font-weight:700;margin:0 0 6px;line-height:1.25;min-height:46px}
.grp ul{margin:0;padding-left:20px;font-size:18.5px;line-height:1.3}.grp li{margin:6px 0}
.tests{display:grid;grid-template-columns:1fr 1fr;gap:12px 22px;margin-top:22px}
.tests div{background:#fff;border:2px solid #d9dfdb;border-radius:16px;padding:14px 20px;display:flex;gap:14px}.tests b.n{font:700 40px 'Crimson Text',serif;color:#b8963e;line-height:1}
.tests span{display:block;color:#5d6963;font-size:19px}
.honest{margin:40px 70px 0;background:#fff;border:2px solid #d9dfdb;border-left:12px solid #b8963e;border-radius:18px;padding:22px 28px}
.honest h3{font-size:32px;color:#004225}.honest p{margin:6px 0 0}
footer{margin-top:44px;background:#004225;color:#fff;padding:34px 70px;border-top:8px solid #b8963e;text-align:center}
footer .q{font:italic 34px 'Crimson Text',serif}footer .u{font-size:21px;color:#d9c48a;margin-top:8px;letter-spacing:.03em}
"""
html = """<!doctype html><html lang="en"><head><meta charset="utf-8"><style>%s</style></head><body>
<header><p class="eye">A working theory · Teddy Rook Book</p><h1>Crowding Out the Good</h1>
<p class="sub">Why popular things get spoiled by their own crowds, and the four ways it ends</p></header>

<section><h2>It always starts the same way</h2>
<div class="story">
 <div class="s"><span class="n">1</span><h3>Something is good</h3><p>The fast lane is fast. The lounge is quiet. A call from an unknown number is probably someone you want to hear from.</p></div><div class="arr">→</div>
 <div class="s"><span class="n">2</span><h3>People notice</h3><p>Its reputation spreads, and the crowd follows the reputation.</p></div><div class="arr">→</div>
 <div class="s"><span class="n">3</span><h3>The crowd changes it</h3><p>By coming, people remove the very thing they came for.</p></div>
</div>
<p class="turn">But the endings differ. Some settle, some cycle, some die, and some are abandoned for the next thing. Two questions tell you which.</p></section>

<section><h2>Two questions, four fates<small>Does the crowd spoil it by its size or by its make-up? And is there a twist?</small></h2>
<div class="grid">
 <span></span><span class="ax top">Nothing else going on</span><span class="ax top">With a twist</span>
 <span class="ax">The crowd’s <br>SIZE<br> does the damage</span>
 <div class="fate" style="--c:#00562f"><p class="k">Fate 1</p><h3>Plateau</h3><p>A boom, a hangover, then a steady crowd that leaves the thing only a little better than the next-best choice.</p>%s
  <p class="leg"><i style="border-color:#00562f"></i>crowd <i style="border-color:#b8963e"></i>reputation <i style="border-color:#2f6fb0"></i>true quality <i style="border-color:#5d6963;border-top-style:dashed;border-top-width:3px"></i>next-best choice</p><p class="eg">Airport lounges · national parks · “hidden gem” restaurants</p></div>
 <div class="fate" style="--c:#2f6fb0"><p class="k">Fate 2 · twist: old news</p><h3>Cycle</h3><p>People act on last week’s picture. They arrive after it has filled and stay away after it has emptied. It never settles.</p>%s
  <p class="leg"><i style="border-color:#00562f"></i>crowd <i style="border-color:#5d6963;border-top-style:dashed;border-top-width:3px"></i>where it would settle</p><p class="eg">The fast lane · navigation shortcuts · college majors · crop cycles</p></div>
 <span class="ax">The crowd’s <br>MAKE-UP<br> does the damage</span>
 <div class="fate" style="--c:#b3402a"><p class="k">Fate 3 · unwanted users get in cheaply</p><h3>Collapse</h3><p>Past a tipping level the wanted users leave and trust runs to zero. Easing the pressure afterwards does not bring it back.</p>%s
  <p class="leg"><i style="border-color:#00562f"></i>trust <i style="border-color:#b8963e;border-top-style:dashed"></i>pressure from unwanted users <i style="border-color:#5d6963;border-top-style:dashed;border-top-width:3px"></i>tipping level</p><p class="eg">Calls from unknown numbers · email · five-star ratings</p></div>
 <div class="fate" style="--c:#8a5a00"><p class="k">Fate 4 · twist: somewhere else to go</p><h3>Chase</h3><p>The people who made it good move on. The crowd follows. They move again, for good.</p>%s
  <p class="leg"><i style="border-color:#00562f"></i>insiders in venue A <i style="border-color:#b8963e"></i>followers in venue A</p><p class="eg">Social platforms · baby names · fashion · slang · neighborhoods</p></div>
</div></section>

<section><h2>What the math says<small>Each fate has a small model. These are its rules.</small></h2>
<div class="math">
 <div class="m" style="--c:#00562f"><h3>Plateau</h3><p class="big">It keeps 1 ÷ (1 + G) of its edge.</p>
  <p><b>G</b>, the gain, measures how strongly the crowd spoils the thing. At a gain of 1 it keeps half its advantage. At 5 it keeps a sixth.</p>
  <ul><li><b>Boom and hangover</b> whenever people pile in faster than word of the real quality spreads.</li>
  <li>When the two speeds are equal, the peak crowd is <span class="f">1 + √G · e<sup>−π ⁄ (2√G)</sup></span> times the lasting crowd: 1.47 times at a gain of 2.</li>
  <li>The peak can never pass 1 + G times the lasting crowd.</li>
  <li>Quality dips <b>below</b> the next-best choice when the overshoot is more than 1 ÷ G. Late arrivals get the worst of it.</li></ul></div>
 <div class="m" style="--c:#2f6fb0"><h3>Cycle</h3><p class="big">Below a gain of 1, it never cycles. Above 1, old enough news always makes it.</p>
  <div class="two"><div><p>No arrangement of late reports, reviews, rankings or rumors can make a weakly crowded thing cycle.</p><p>Above 1 there is a critical delay: 1.21 entry times at a gain of 2, and 0.36 at a gain of 5.</p><p><b>Second-hand news counts too.</b> Each extra pair of hands lowers the gain needed for a cycle.</p></div>
  <div><div class="bars">%s</div><p class="cap">Gain needed for a cycle, by how many stages the news passes through</p></div></div></div>
 <div class="m" style="--c:#b3402a"><h3>Collapse</h3><p class="big">The same low pressure has two outcomes. History decides.</p>
  <div class="two"><div><ul><li>Up to a <b>tipping level</b> of pressure the channel works. Beyond it there is no working state at all.</li><li>Once dead, any pressure above zero keeps it dead. A fix that would have saved it early does nothing late.</li><li><b>Slow spammers bring it forward:</b> they keep arriving on trust that is already falling.</li></ul></div>
  <div>%s<p class="cap">Where trust can rest at each pressure. Dashed curve: the line below which trust drains away.</p></div></div></div>
 <div class="m" style="--c:#8a5a00"><h3>Chase</h3><p class="big">Tastes decide whether they can settle. Speed decides what happens if they cannot.</p>
  <div class="two"><div><ul><li><b>Slow followers:</b> an endless chase. Insiders fill a venue, followers arrive, insiders leave.</li><li><b>Followers who copy at once:</b> no escape. Both groups mix evenly, and the venues stop meaning anything.</li><li>With all-or-nothing choices, a venue lasts <span class="f">(2 ⁄ r) · artanh √(κ ⁄ γ)</span><br>r: follower speed · κ: pull between insiders · γ: their dislike of followers</li></ul></div>
  <div>%s</div></div></div>
</div></section>

<section><h2>Forty examples<small>Five groups, by what the crowd damages. Capacity and edge work through size; composition and signal through make-up; nature has both.</small></h2>
<div class="groups">%s</div></section>

<section><h2>Seven things to test<small>If the theory is right, these should show up in data.</small></h2>
<div class="tests">
 <div><b class="n">1</b><p>Things with fresher news cycle less.<span>Lane speeds before and after live navigation apps</span></p></div>
 <div><b class="n">2</b><p>Faster adoption gives a bigger overshoot and a bigger fall.<span>First names, apps, restaurants, tourist arrivals</span></p></div>
 <div><b class="n">3</b><p>Raising the cost of unwanted entry saves a channel only before the tipping point.<span>Caller authentication, paid messaging, verification rules</span></p></div>
 <div><b class="n">4</b><p>Platforms with no substitute decay to a plateau. Those with one are abandoned.<span>Regional or professional networks against general social apps</span></p></div>
 <div><b class="n">5</b><p>Published trading edges fade faster where entry is cheaper.<span>How fast each edge faded, by trading cost</span></p></div>
 <div><b class="n">6</b><p>Where copying is nearly instant, insiders stop moving and the venues stop differing.<span>Fast-fashion copies of runway styles; features copied between apps</span></p></div>
 <div style="grid-column:1/-1"><b class="n">7</b><p>A venue that only just fails to hold both groups lasts longest, and turnover quickens as dislike grows.<span>Lifetimes of slang, names and platforms, against how strongly early users avoid late ones</span></p></div>
</div></section>

<div class="honest"><h3>What this is and is not</h3><p>A working theory built from four small models. Each piece has been studied before in its own field; what may be new is one table that says which ending to expect, and the rules above. Several rules are proved in the paper, and others come from computer runs. Nothing here has been tested against data or reviewed by an economist.</p></div>

<footer><p class="q">Good things attract crowds. What the crowd does next depends on two questions.</p>
<p class="u">Paper and live simulators: teddyrookbook.com/economics/crowding · Teddy Rook · 2026</p></footer>
</body></html>""" % (css, c1, c2, c3, c4, bars, hyst, regime, groups)

if __name__ == '__main__':
    out = os.path.join(ROOT, 'static/img/infographics'); tmp = os.path.join(HERE, '_page.html'); open(tmp, 'w', encoding='utf-8').write(html)
    from playwright.sync_api import sync_playwright
    from PIL import Image
    with sync_playwright() as p:
        b = p.chromium.launch(); pg = b.new_page(viewport={'width': 1600, 'height': 1200}); pg.goto('file://' + tmp); pg.wait_for_timeout(600)
        pg.screenshot(path=os.path.join(HERE, '_page.png'), full_page=True); b.close()
    im = Image.open(os.path.join(HERE, '_page.png')).convert('RGB'); im.save(os.path.join(out, 'crowding-out-the-good.jpg'), quality=88, optimize=True, progressive=True)
    th = im.resize((520, round(im.height * 520 / im.width)), Image.LANCZOS); th.save(os.path.join(out, 'crowding-out-the-good-thumb.jpg'), quality=82, optimize=True)
    os.remove(tmp); os.remove(os.path.join(HERE, '_page.png')); print(im.size, os.path.getsize(os.path.join(out, 'crowding-out-the-good.jpg')) // 1024, 'KB')
