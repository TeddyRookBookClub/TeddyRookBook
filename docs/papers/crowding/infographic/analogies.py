"""Builds the infographic "The Same Four Endings: Crowding in the Mind and in Rome"
(static/img/infographics/crowding-mind-and-rome.jpg and -thumb.jpg).

    python3 analogies.py     needs what build.py needs

Two analogies for the theory in ../paper: ideas from psychology that match the model's quantities, and four Roman
episodes that fit its pattern. The Roman figures are the commonly cited ones (see the credits on the infographic's page).
"""
import os
import build as B

W, H = 300, 110
def mini(svg): return svg.replace('width="100%"', 'width="100%" height="118"')
fates = [('Plateau', '#00562f', B.c1, 'settles, barely better than the next-best choice'), ('Cycle', '#2f6fb0', B.c2, 'surges and empties without end'),
         ('Collapse', '#b3402a', B.c3, 'trust dies and does not come back'), ('Chase', '#8a5a00', B.c4, 'insiders move on, the crowd follows')]
strip = ''.join('<div class="f4" style="--c:%s"><h3>%s</h3>%s<p>%s</p></div>' % (c, n, mini(s), t) for n, c, s, t in fates)

# silver in the denarius and its successor
SW, SH = 560, 250; pts = [(64, 90), (200, 50), (260, 5)]; X = lambda y: (y - 30) / (300 - 30) * SW; Y = lambda p: SH - p / 100 * SH
silver = '<svg viewBox="-70 -44 %d %d" width="100%%" role="img" aria-label="Silver in the standard Roman coin falls from about 90 percent under Nero to about 50 percent under the Severan emperors and under 5 percent by the 260s AD.">' % (SW + 120, SH + 90) + \
    ''.join('<line x1="0" x2="%d" y1="%.1f" y2="%.1f" stroke="#d9dfdb" stroke-width="2"/><text x="-8" y="%.1f" font-size="18" fill="#5d6963" text-anchor="end">%d%%</text>' % (SW, Y(p), Y(p), Y(p) + 6, p) for p in (0, 50, 100)) + \
    '<polyline fill="none" stroke="#b3402a" stroke-width="5" stroke-linejoin="round" points="%s"/>' % ' '.join('%.1f,%.1f' % (X(a), Y(b)) for a, b in pts) + \
    ''.join('<circle cx="%.1f" cy="%.1f" r="9" fill="#b3402a"/>' % (X(a), Y(b)) for a, b in pts) + \
    '<text x="%.1f" y="%.1f" font-size="19" font-weight="700" fill="#1c2420">about 90%%</text><text x="%.1f" y="%.1f" font-size="17" fill="#5d6963">Nero, AD 54–68</text>' % (X(64) - 14, Y(90) - 38, X(64) - 14, Y(90) - 18) + \
    '<text x="%.1f" y="%.1f" font-size="19" font-weight="700" fill="#1c2420">about 50%%</text><text x="%.1f" y="%.1f" font-size="17" fill="#5d6963">the Severans, AD 193–235</text>' % (X(200) + 6, Y(50) - 38, X(200) + 6, Y(50) - 18) + \
    '<text x="%.1f" y="%.1f" font-size="19" font-weight="700" fill="#1c2420" text-anchor="end">under 5%% <tspan font-size="17" font-weight="400" fill="#5d6963">· Gallienus, AD 253–268</tspan></text>' % (X(260) - 18, Y(5) + 4) + \
    ''.join('<text x="%.1f" y="%d" font-size="17" fill="#5d6963" text-anchor="middle">AD %d</text>' % (X(y), SH + 24, y) for y in (50, 100, 150, 200, 250, 300)) + '</svg>'

css = B.css + """
header h1{font-size:92px}
.four{display:grid;grid-template-columns:repeat(4,1fr);gap:16px;margin-top:20px}
.f4{background:#fff;border:2px solid #d9dfdb;border-top:10px solid var(--c);border-radius:18px;padding:14px 18px 10px}
.f4 h3{font-size:36px;color:var(--c)}.f4 p{margin:2px 0 0;font-size:19px;color:#5d6963;line-height:1.3}
.map{display:grid;grid-template-columns:1fr 60px 1fr;gap:0;margin-top:20px;row-gap:12px;align-items:stretch}
.map .l,.map .r{background:#fff;border:2px solid #d9dfdb;border-radius:16px;padding:14px 20px}
.map .l{border-left:10px solid #00562f}.map .r{border-right:10px solid #5a3beb}
.map .l b,.map .r b{display:block;font:700 28px 'Crimson Text',serif}.map .l b{color:#004225}.map .r b{color:#3d2aa8}
.map .l span,.map .r span{display:block;font-size:20px;line-height:1.35}.map .r em{display:block;font-style:normal;font-size:17px;color:#5d6963;margin-top:3px}
.map .a{align-self:center;text-align:center;font-size:40px;color:#b8963e;font-weight:700}
.map .hd{font:700 19px 'DM Sans',sans-serif;letter-spacing:.12em;text-transform:uppercase;color:#5d6963;padding:0 6px}
.rome{display:grid;grid-template-columns:1fr 1fr;gap:20px;margin-top:22px}
.ep{background:#fff;border:2px solid #d9dfdb;border-radius:22px;padding:22px 26px;border-top:10px solid var(--c)}
.ep .k{font-size:17px;letter-spacing:.12em;text-transform:uppercase;font-weight:700;color:var(--c);margin:0}
.ep h3{font-size:40px;line-height:1.05;margin:2px 0 8px}.ep p{margin:8px 0 0}.ep ul{margin:8px 0 0;padding-left:24px}.ep li{margin:6px 0}
.ep .lens{background:#f6f3ea;border-radius:12px;padding:10px 14px;margin-top:12px;font-size:21px}
.ep .lens b{color:var(--c)}
.wide{grid-column:1/-1}.two2{display:grid;grid-template-columns:1.05fr 1fr;gap:26px;align-items:center}
.lat{font-style:italic}
.steps{display:flex;gap:10px;align-items:stretch;margin-top:10px}.steps div{flex:1;background:#f6f3ea;border-radius:12px;padding:10px 12px;text-align:center;font-size:19px;line-height:1.25}
.steps b{display:block;font:italic 700 27px 'Crimson Text',serif;color:#8a5a00}.steps i{align-self:center;flex:none;font-style:normal;font-size:30px;color:#b8963e;font-weight:700}
"""
html = """<!doctype html><html lang="en"><head><meta charset="utf-8"><style>%s</style></head><body>
<header><p class="eye">Two analogies for a working theory · Teddy Rook Book</p><h1>The Same Four Endings</h1>
<p class="sub">Crowding Out the Good, seen in the mind and in ancient Rome</p></header>

<section><h2>The theory in one line<small>Good things attract crowds, and the crowd changes them. How it ends depends on two questions: is the damage done by the crowd’s size or by its make-up, and is there a twist?</small></h2>
<div class="four">%s</div></section>

<section><h2>In the mind<small>Each quantity in the model has a counterpart that psychologists have named and measured.</small></h2>
<div class="map">
 <span class="hd">In the model</span><span></span><span class="hd">In psychology</span>
 <div class="l"><b>The crowd follows reputation</b><span>People come because others say it is good.</span></div><div class="a">↔</div>
 <div class="r"><b>Social proof</b><span>We treat what others choose as evidence of what is worth choosing.</span></div>
 <div class="l"><b>Reputation lags behind quality</b><span>Word of what a place is really like spreads slowly, so the crowd overshoots.</span></div><div class="a">↔</div>
 <div class="r"><b>Slow updating of beliefs</b><span>A first impression holds on after the facts have changed.</span></div>
 <div class="l"><b>Collapse: trust that does not return</b><span>The same low pressure can go with a working channel or a dead one. History decides.</span></div><div class="a">↔</div>
 <div class="r"><b>The asymmetry of trust</b><span>Trust is built slowly and destroyed quickly, and bad news counts for more than good.</span><em>Paul Slovic, 1993</em></div>
 <div class="l"><b>Insiders’ dislike of followers</b><span>The number that decides whether both groups can share a place.</span></div><div class="a">↔</div>
 <div class="r"><b>The need to be different</b><span>People want to belong and to stand apart at the same time, and look for the point between.</span><em>C. R. Snyder and H. Fromkin, 1977 · Marilynn Brewer, 1991</em></div>
 <div class="l"><b>The chase</b><span>Insiders move on when followers arrive, and the followers come after them.</span></div><div class="a">↔</div>
 <div class="r"><b>Identity signaling</b><span>In experiments, people dropped a taste once another social group took it up.</span><em>Jonah Berger and Chip Heath, 2008</em></div>
 <div class="l"><b>The chase, in words</b><span>The move to “the next new thing” never ends.</span></div><div class="a">↔</div>
 <div class="r"><b>The euphemism treadmill</b><span>A polite word picks up the stigma of what it names, and a new word replaces it.</span><em>Steven Pinker’s name for it</em></div>
 <div class="l"><b>A signal worn out by imitation</b><span>Ratings, titles and measures lose meaning as everyone learns to produce them.</span></div><div class="a">↔</div>
 <div class="r"><b>Campbell’s law</b><span>The more a number is used to make decisions, the more it is bent, and the less it tells you.</span><em>Donald Campbell, 1979</em></div>
</div></section>

<section><h2>In Rome<small>Four episodes that fit the pattern. All dates and figures are approximate.</small></h2>
<div class="rome">
 <div class="ep wide" style="--c:#b3402a"><p class="k">Collapse of a signal</p><h3>The silver coin</h3>
  <div class="two2"><div><p>A <span class="lat">denarius</span> was trusted because of the silver in it. Emperors short of money put in less, a little at a time. In AD 215 a new coin was issued at the value of two <span class="lat">denarii</span> with the silver of about one and a half.</p>
   <p>By the 260s the standard coin was bronze with a silver wash. The emperor Aurelian (AD 270–275) tried to restore it, and prices went on rising.</p>
   <p class="lens"><b>Through the theory:</b> debased coins are the cheap, unwanted entrants. Good coins are hoarded or melted, as wanted users leave a spoiled channel (“bad money drives out good”). Once trust in the coin’s face value was gone, easing off did not bring it back.</p></div>
  <div>%s<p class="cap">Share of silver in the standard coin</p></div></div></div>
 <div class="ep" style="--c:#b3402a"><p class="k">Collapse of a signal</p><h3>Citizenship</h3>
  <p>For centuries Roman citizenship was a privilege that set its holder apart, with rights that others lacked. In AD 212 the emperor Caracalla extended it to nearly all free inhabitants of the empire.</p>
  <p>After that, being a citizen marked no one out. The line that mattered in law became rank: the <span class="lat">honestiores</span>, “the more honorable”, and the <span class="lat">humiliores</span>, “the lowlier”.</p>
  <p class="lens"><b>Through the theory:</b> a mark of status loses its meaning when everyone holds it, and the distinction moves elsewhere.</p></div>
 <div class="ep" style="--c:#8a5a00"><p class="k">The chase</p><h3>Titles of rank</h3>
  <p>Every senator was a <span class="lat">vir clarissimus</span>, “most distinguished man”. As the senatorial order swelled in the fourth century AD, the title stopped distinguishing anyone, and higher grades were added above it.</p>
  <div class="steps"><div><b>clarissimus</b>most distinguished</div><i>→</i><div><b>spectabilis</b>admirable</div><i>→</i><div><b>illustris</b>illustrious</div></div>
  <p class="lens"><b>Through the theory:</b> insiders fill a title, followers arrive, and the insiders move to the next one.</p></div>
 <div class="ep wide" style="--c:#00562f"><p class="k">Plateau, held by a limit</p><h3>The city and its grain</h3>
  <div class="two2"><div><p>From 58 BC, citizens living in Rome could draw a monthly ration of grain free of charge. The rolls grew to about 320,000 names. Julius Caesar cut them to about 150,000, and under the emperors the number was held near 200,000.</p></div>
  <div><p class="lens" style="margin-top:0"><b>Through the theory:</b> a free benefit draws people until the place is hardly better than staying away, unless the owner caps the numbers. Rome capped them, as an airport lounge does with a waiting list.</p></div></div></div>
</div>
<p class="turn" style="font-size:27px">The second fate, the cycle driven by old news, has no clear Roman example here, and we have not forced one.</p></section>

<div class="honest"><h3>What this is and is not</h3><p>These are analogies, not findings. The psychology above was established by its own authors for its own reasons; we only point out that it lines up with the model. Historians disagree about why the Western Roman Empire ended in AD 476, and nothing here explains it. These are four episodes in which something valued was changed by how many people came to hold it.</p></div>

<footer><p class="q">A good thing, a crowd, and what the crowd does to it: an old story.</p>
<p class="u">The theory, its simulators and the paper: teddyrookbook.com/economics/crowding · Teddy Rook · 2026</p></footer>
</body></html>""" % (css, strip, silver)

if __name__ == '__main__':
    out = os.path.join(B.ROOT, 'static/img/infographics'); tmp = os.path.join(B.HERE, '_page2.html'); open(tmp, 'w', encoding='utf-8').write(html)
    from playwright.sync_api import sync_playwright
    from PIL import Image
    with sync_playwright() as p:
        b = p.chromium.launch(); pg = b.new_page(viewport={'width': 1600, 'height': 1200}); pg.goto('file://' + tmp); pg.wait_for_timeout(600)
        pg.screenshot(path=os.path.join(B.HERE, '_page2.png'), full_page=True); b.close()
    im = Image.open(os.path.join(B.HERE, '_page2.png')).convert('RGB'); im.save(os.path.join(out, 'crowding-mind-and-rome.jpg'), quality=88, optimize=True, progressive=True)
    th = im.resize((520, round(im.height * 520 / im.width)), Image.LANCZOS); th.save(os.path.join(out, 'crowding-mind-and-rome-thumb.jpg'), quality=82, optimize=True)
    os.remove(tmp); os.remove(os.path.join(B.HERE, '_page2.png')); print(im.size, os.path.getsize(os.path.join(out, 'crowding-mind-and-rome.jpg')) // 1024, 'KB')
