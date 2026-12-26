"""The "Antarctic ring" layer: builds content/ring.js, and runs the test of chance quoted in its panel.
    pip install geographiclib numpy;  node -e "global.window={};require('./content/places.js');console.log(JSON.stringify(window.PLACES.map(p=>[p.n,p.k,p.c])))" > /tmp/places.json
    python3 tools/prep-ring.py /tmp/places.json      (from the atlas folder)
The idea and the first four places are Aaron Hynes's (Megalithic Mystery, @Megalithicmyste on X); the other places and the test are ours.
Man Mound and Lizard Mound are placed on the effigies themselves as they show in USGS 3DEP LiDAR (December 2026): Man Mound about 85 m west of the coordinates usually given, and the lizard effigy about 195 m west-southwest of the park coordinates.
Distances are shortest paths on the WGS84 ellipsoid from the peak at 79°58'39.25"S 81°57'32.21"W (coordinates: Live Science, 2016)."""
import json, sys
import numpy as np
from geographiclib.geodesic import Geodesic
G = Geodesic.WGS84; LA, LO = -(79 + 58 / 60 + 39.25 / 3600), -(81 + 57 / 60 + 32.21 / 3600)
# name, lat, lon, region, first four (1) or found later (0), note, Grokipedia/Wikipedia page
S = [
("Mount Shasta", 41.4092, -122.1949, "North America", 1, "A 4,322-meter volcano in California. In the tradition of the Klamath people it is the home of Skell, spirit of the world above.", "Mount_Shasta"),
("Man Mound, Wisconsin", 43.4885, -89.6718, "North America", 0, "A figure of a person made of earth, first 214 feet long. It is the only human-shaped effigy mound still standing in North America.", "Man_Mound"),
("Devil's Lake, Wisconsin", 43.42, -89.73, "North America", 0, "A lake between quartzite cliffs, with effigy mounds built around it about 1,000 years ago.", "w:Devil's_Lake_State_Park_(Wisconsin)"),
("Lizard Mound, Wisconsin", 43.4625, -88.1413, "North America", 0, "A park with 28 mounds, some of them shaped like animals.", "w:Lizard_Mound_State_Park"),
("Fort William Henry, New York", 43.4203, -73.7111, "North America", 0, "A British fort on Lake George, taken by a French and Native American force in 1757.", "Fort_William_Henry"),
("Mount Ascutney, Vermont", 43.4445, -72.4537, "North America", 0, "A single mountain that rises steeply from low ground.", "Mount_Ascutney"),
("Azores Plateau, north edge", 39.83, -28.3, "Atlantic and Spain", 1, "The plateau is an undersea rise hundreds of kilometers wide, so part of it could match many distances. Only its deep northern edge is on this ring. None of the islands is.", "Azores_Plateau"),
("Cape St. Vincent, Portugal", 37.0225, -8.9967, "Atlantic and Spain", 0, "The Romans called this corner of Europe the Sacred Promontory. The geographer Strabo thought it was the western end of the inhabited world.", "Cape_St._Vincent"),
("Cádiz, Spain", 36.5298, -6.2931, "Atlantic and Spain", 0, "Founded by the Phoenicians as Gadir, and one of the oldest cities in western Europe.", "C%C3%A1diz"),
("Medina Sidonia, Spain", 36.457, -5.9279, "Atlantic and Spain", 0, "A hill town, probably the ancient Asido, which may have been founded by the Phoenicians.", "w:Medina-Sidonia"),
("Alborán Island", 35.9394, -3.0353, "Atlantic and Spain", 0, "A tiny, flat volcanic island between Spain and Morocco.", "w:Alboran_Island"),
("Chott el Djerid, Tunisia", 33.9713, 8.5858, "North Africa", 0, "A great salt lake, often identified with Lake Tritonis of Greek myth.", "Chott_el_Djerid"),
("Gigthis, Tunisia", 33.5325, 10.6775, "North Africa", 0, "Ruins of a Punic and Roman port, with a forum and temples.", "w:Gigthis"),
("Great Pyramid of Giza", 29.9792, 31.1342, "Egypt", 1, "The largest of Egypt's pyramids, built for King Khufu.", "Great_Pyramid_of_Giza"),
("Pyramid of Khafre", 29.9761, 31.1297, "Egypt", 0, "The second of the three great pyramids at Giza.", "Pyramid_of_Khafre"),
("Pyramid of Menkaure", 29.9725, 31.1288, "Egypt", 0, "The smallest of the three great pyramids at Giza.", "Pyramid_of_Menkaure"),
("Great Sphinx", 29.9753, 31.1376, "Egypt", 0, "The giant statue beside the Giza pyramids.", "Great_Sphinx_of_Giza"),
("Zawyet el-Aryan", 29.9328, 31.1612, "Egypt", 0, "Remains of two pyramids that were never finished, or are ruined. The site is closed to visitors.", "w:Zawyet_El_Aryan"),
("Abu Gorab sun temple", 29.9039, 31.1941, "Egypt", 0, "King Nyuserre's temple to the sun god, with a great alabaster altar.", "w:Abu_Gorab"),
("Abusir pyramids", 29.8978, 31.2036, "Egypt", 0, "Pyramids of kings of Egypt's Fifth Dynasty.", "w:Abusir"),
("Jubail, Saudi Arabia", 27.0046, 49.646, "Arabia and Pakistan", 0, "A city on the Persian Gulf, near the ruins of a church from about the 4th century.", "Jubail"),
("Khasab, Oman", 26.183, 56.25, "Arabia and Pakistan", 0, "A harbor town on the Strait of Hormuz, with a fort the Portuguese built in the early 1600s.", "Khasab"),
("Sutkagan Dor, Pakistan", 25.4999, 61.9509, "Arabia and Pakistan", 0, "The westernmost known settlement of the Indus Valley civilization, with fortified walls.", "Sutkagan_Dor"),
("Sokhta Koh, Pakistan", 25.3, 63.4167, "Arabia and Pakistan", 0, "Another Indus Valley settlement near the same coast.", "w:Sokhta_Koh"),
("Chaukhandi tombs, Karachi", 24.8639, 67.2714, "Arabia and Pakistan", 0, "Carved sandstone tombs, stacked in steps, from about the 15th to 18th centuries.", "Chaukhandi_tombs"),
("Rajrappa temple, India", 23.6321, 85.7099, "India and Bangladesh", 0, "A temple of the goddess Chhinnamasta, where two rivers meet. Many pilgrims visit it.", "w:Rajrappa"),
("Pandu Rajar Dhibi, India", 23.5719, 87.6497, "India and Bangladesh", 0, "A Copper Age settlement from about 1600 BC. Folklore ties the mound to King Pandu of the Mahabharata.", "Pandu_Rajar_Dhibi"),
("Shalban Vihara, Bangladesh", 23.4262, 91.1372, "India and Bangladesh", 0, "A square Buddhist monastery with 115 rooms for monks around a cross-shaped shrine.", "Shalban_Vihara"),
("Gejiu, China", 23.36, 103.155, "East Asia", 0, "A mining city in Yunnan, known for silver and later for tin.", "Gejiu"),
("Yonaguni Monument, Japan", 24.4358, 123.0114, "East Asia", 1, "Underwater rock shaped like steps and terraces. Most geologists think it is natural; a few think people shaped it.", "Yonaguni_Monument"),
("Ishigaki, Japan", 24.46, 124.14, "East Asia", 0, "An island east of Yonaguni.", "w:Ishigaki_Island"),
]
out = []
for n, la, lo, r, o, x, w in S:
    d = G.Inverse(LA, LO, la, lo)['s12'] / 1000; assert 13700 <= d < 13711, (n, d)
    out.append(dict(n=n, c=[round(lo, 4), round(la, 4)], r=r, o=o, d=round(d, 1), x=x, w=w))
def ring(km): return [[round(q['lon2'], 3), round(q['lat2'], 3)] for q in (G.Direct(LA, LO, a, km * 1000) for a in range(0, 361))]
open('content/ring.js', 'w').write('// The Antarctic ring layer. Built by tools/prep-ring.py; edit that file.\nwindow.RING = ' + json.dumps(dict(peak=[round(LO, 4), round(LA, 4)], edges=[ring(13700), ring(13710)], places=out), ensure_ascii=False, separators=(',', ':')) + ';\n')
print(len(out), 'places, distances', min(p['d'] for p in out), 'to', max(p['d'] for p in out))
# ---- chance: the atlas's own places (no volcanoes or earthquakes), one for each 0.1-degree spot, against random points south of 70 S
if len(sys.argv) > 1:
    seen = {}
    for n, k, c in json.load(open(sys.argv[1])):
        if k != 'quake': seen.setdefault((round(c[0], 1), round(c[1], 1)), c)
    C = np.array(list(seen.values()), float)
    def v(lo, la): lo, la = np.radians(lo), np.radians(la); return np.stack([np.cos(la) * np.cos(lo), np.cos(la) * np.sin(lo), np.sin(la)], -1)
    V, Z = v(C[:, 0], C[:, 1]), v(31.1342, 29.9792); D = lambda p, X: 6371.0088 * np.arccos(np.clip(X @ p, -1, 1))
    def two(p): d = D(p, V); s = np.sort(d); return (abs(d - D(p, Z)) <= 5).sum(), (np.searchsorted(s, s + 10, side='right') - np.arange(len(s))).max()
    rng = np.random.default_rng(1); n = 20000
    R = np.array([two(v(a, b)) for a, b in zip(rng.uniform(-180, 180, n), np.degrees(np.arcsin(rng.uniform(-1, np.sin(np.radians(-70)), n))))])
    lat = [q[1] for e in (13700, 13710) for q in ring(e)]; lo, hi = min(lat), max(lat)
    print(len(C), 'atlas places;', round(100 * ((C[:, 1] >= lo) & (C[:, 1] <= hi)).mean()), '% lie between', lo, 'and', hi, 'N, which is', round(50 * (np.sin(np.radians(hi)) - np.sin(np.radians(lo)))), '% of the Earth')
    print('10 km ring through Giza: the peak', two(v(LO, LA))[0], '; random points, mean', R[:, 0].mean().round(2)); print('best 10 km ring anywhere: the peak', two(v(LO, LA))[1], '; random points, median', np.median(R[:, 1]), 'range', R[:, 1].min(), R[:, 1].max())
