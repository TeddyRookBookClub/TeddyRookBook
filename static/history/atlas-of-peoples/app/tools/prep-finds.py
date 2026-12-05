#!/usr/bin/env python3
"""Builds data/finds.json, the "dated finds" layer, from the p3k14c database of archaeological radiocarbon dates.

  python3 tools/prep-finds.py p3k14c_scrubbed_fuzzed.csv intcal20.14c

p3k14c (Bird and others, Scientific Data 9, 2022; data CC0): https://www.p3k14c.org/  version 2022.06
IntCal20 calibration curve (Reimer and others, Radiocarbon 62, 2020).

Each radiocarbon age is turned into a calendar year with the IntCal20 curve (the single best year, which is close
enough for bins of a century or more), placed in a 1-degree square, and counted in a time bin. The file lists, for each
bin, the squares that have at least one date, with a size class (1 date, 2 to 5, 6 or more).
The public file already blurs the positions of sites in the United States and Canada for their protection.
"""
import csv, json, sys, bisect
src, curve = sys.argv[1], sys.argv[2]
pts = []
for line in open(curve):
    if line.startswith('#') or not line.strip(): continue
    a = line.split(','); pts.append((float(a[1]), float(a[0])))          # (14C age, cal BP)
pts.sort(); c14 = [p[0] for p in pts]; cal = [p[1] for p in pts]
def calib(age):
    if age <= c14[0]: return cal[0]
    if age >= c14[-1]: return None
    i = bisect.bisect_left(c14, age); a0, a1 = c14[i-1], c14[i]
    return cal[i-1] + (cal[i] - cal[i-1]) * ((age - a0) / (a1 - a0) if a1 > a0 else 0)
edges = list(range(-50000, -10000, 1000)) + list(range(-10000, -3000, 500)) + list(range(-3000, 0, 200)) + list(range(0, 1901, 100))
bins = [dict() for _ in edges[:-1]]
used = skipped = 0
for r in csv.DictReader(open(src, encoding='utf-8')):
    try: age, lon, lat = float(r['Age']), float(r['Long']), float(r['Lat'])
    except ValueError: skipped += 1; continue
    bp = calib(age)
    if bp is None or not (-180 <= lon <= 180 and -90 <= lat <= 90): skipped += 1; continue
    y = 1950 - bp; i = bisect.bisect_right(edges, y) - 1
    if i < 0 or i >= len(bins): skipped += 1; continue
    cell = (int(lat + 90) * 360) + int(lon + 180)
    bins[i][cell] = bins[i].get(cell, 0) + 1; used += 1
out = {'note': 'Squares of 1 degree with radiocarbon-dated archaeological finds, from p3k14c 2022.06 (CC0). cell = floor(lat+90)*360 + floor(lon+180); value = cell*3 + size class (0: one date, 1: 2 to 5, 2: 6 or more).',
       'edges': edges, 'bins': [sorted(c * 3 + (0 if n == 1 else 1 if n <= 5 else 2) for c, n in b.items()) for b in bins]}
json.dump(out, open('data/finds.json', 'w'), separators=(',', ':'))
print('dates used', used, 'skipped', skipped, 'entries', sum(len(b) for b in out['bins']))
