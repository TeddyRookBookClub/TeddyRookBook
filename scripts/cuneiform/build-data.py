#!/usr/bin/env python3
"""Cuneiform pages: turn the tables of old printed translations into the files the reader loads.

  python3 scripts/cuneiform/build-data.py [MASTER.csv]

MASTER.csv  ALL_editions_master.csv (default: static/languages/cuneiform/files/ALL_editions_master.csv): every text cut
            from the nine printed editions, with CDLI's transliteration, the proofread reading and the English rendering.

Writes
  static/languages/cuneiform/data/<edition>.json   the texts of one edition, for /languages/cuneiform/reader/
  data/cuneiform.yaml                              counts and the edition list, for the pages (never edit by hand)

What goes in the reader: a text that is linked to a CDLI record, fills a gap (CDLI has a transliteration and no
translation in its August 2022 data file) and is marked clean. Two long Amarna inventories have no English rendering.
The per-row note "English rendering by Claude (AI) ..." is not copied: the pages say it once, in the method. The
note about lower-quality OCR becomes the flag "lq".
"""
import csv, json, os, re, sys, collections

csv.field_size_limit(10 ** 9)
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, 'static', 'languages', 'cuneiform', 'data')
FILES = os.path.join(ROOT, 'static', 'languages', 'cuneiform', 'files')

# key, the edition's name in the tables, short name, label for one text, language, author and title for the pages
EDITIONS = [
    ('ea', 'Knudtzon, El-Amarna-Tafeln (1915)', 'EA', 'de', 'J. A. Knudtzon', 'Die El-Amarna-Tafeln', '1915',
     'The Amarna letters: the mail of the Egyptian court in the 1300s BC'),
    ('hg', "Kohler & Ungnad, Hammurabi's Gesetz 3–5 (1909–11)", 'HG', 'de', 'J. Kohler and A. Ungnad',
     'Hammurabi’s Gesetz, volumes 3 to 5', '1909–1911', 'Old Babylonian contracts and court records'),
    ('vab6', 'Ungnad, Babylonische Briefe (1914)', 'VAB 6', 'de', 'A. Ungnad',
     'Babylonische Briefe aus der Zeit der Hammurapi-Dynastie', '1914', 'Old Babylonian letters'),
    ('vab5', 'Schorr, Urkunden (1913)', 'VAB 5', 'de', 'M. Schorr',
     'Urkunden des altbabylonischen Zivil- und Prozessrechts', '1913', 'Old Babylonian legal documents'),
    ('bap', 'Meissner, Beiträge zum altbab. Privatrecht (1893)', 'BAP', 'de', 'B. Meissner',
     'Beiträge zum altbabylonischen Privatrecht', '1893', 'Old Babylonian private documents'),
    ('abph', 'Ungnad, Altbab. Briefe Philadelphia (1920)', 'ABPh', 'de', 'A. Ungnad',
     'Altbabylonische Briefe aus dem Museum zu Philadelphia', '1920', 'Old Babylonian letters'),
    ('lih', 'King, Letters and Inscriptions of Hammurabi 3 (1900)', 'LIH', 'en', 'L. W. King',
     'The Letters and Inscriptions of Hammurabi, volume 3', '1900', 'Letters of Hammurabi and his dynasty'),
]
BYNAME = {e[1]: e for e in EDITIONS}
LQ = 'lower-quality OCR'


def num(v):
    v = str(v or '').strip()
    return v[:-2] if v.endswith('.0') else v


def key(r):
    return (r['cdli_id'], r['edition'], num(r['edition_no']))


def scan_url(scan, page, no):
    """archive.org/details/<item> plus the leaf. Hammurabi's Gesetz is three items; the number is volume:text."""
    m = re.search(r'archive\.org/details/([A-Za-z0-9_.-]+)', scan or '')
    if not m:
        return ''
    item = m.group(1)
    if item.startswith('hammurabisgesetz') and ':' in no:
        item = 'hammurabisgesetz%02dhamm' % int(no.split(':')[0])
    u = 'https://archive.org/details/' + item
    p = num(page)
    return u + ('/page/n%s/mode/1up' % p if p.isdigit() else '')


def label(short, no):
    if short == 'HG' and ':' in no:
        v, n = no.split(':', 1)
        return 'HG %s, no. %s' % (v, n)
    if short in ('VAB 6', 'VAB 5'):
        return '%s, no. %s' % (short, no)
    return '%s %s' % (short, no)


def clean_text(s):
    return re.sub(r'[ \t]+', ' ', (s or '').replace('\r', '')).strip()


def main():
    mpath = sys.argv[1] if len(sys.argv) > 1 else os.path.join(FILES, 'ALL_editions_master.csv')
    master = list(csv.DictReader(open(mpath, encoding='utf-8')))
    texts = collections.OrderedDict((e[0], []) for e in EDITIONS)
    seen = set()
    yes = lambda v: str(v).strip().lower() in ('true', '1')
    table = {'cut': len(master), 'linked': sum(1 for r in master if r['cdli_id']),
             'clean': sum(1 for r in master if r['quality'] == 'clean'), 'gap': sum(1 for r in master if yes(r['fills_gap']))}
    agree = [float(r['ocr_agreement']) for r in master if (r.get('ocr_agreement') or '').strip()]

    for r in master:
        if not (r['edition'] in BYNAME and r['quality'] == 'clean' and yes(r['fills_gap'])):
            continue
        ed = BYNAME[r['edition']]
        no = num(r['edition_no'])
        tid = '%s-%s' % (ed[0], re.sub(r'[^0-9A-Za-z]+', '-', no).strip('-'))
        assert tid not in seen, tid
        seen.add(tid)
        atf = (r['cdli_transliteration_atf_2022'] or '').replace('\r', '')
        atf = '\n'.join(l.rstrip() for l in atf.split('\n')).strip()
        assert atf and r['cdli_id'].startswith('P'), tid
        t = {'id': tid, 'label': label(ed[2], no), 'p': r['cdli_id'], 'lang': ed[3],
             'tr': clean_text(r.get('translation_proofread') or r['translation']), 'atf': atf,
             'scan': scan_url(r['scan'], r['scan_page'], no), 'page': num(r['scan_page'])}
        if (r.get('english_rendering') or '').strip():
            assert ed[3] == 'de', tid
            t['en'] = clean_text(r['english_rendering'])
        if LQ in (r.get('rendering_note') or ''):
            t['lq'] = 1
        if 'personal names' in (r.get('pairing_basis') or ''):
            t['names'] = 1          # the match rests on one printed number plus personal names
        texts[ed[0]].append(t)

    def order(t):
        return [int(x) if x.isdigit() else 0 for x in re.findall(r'\d+', t['id'])]
    os.makedirs(OUT, exist_ok=True)
    eds, total, tablets, with_en, lq, words = [], 0, set(), 0, 0, 0
    for e in EDITIONS:
        rows = sorted(texts[e[0]], key=order)
        json.dump(rows, open(os.path.join(OUT, e[0] + '.json'), 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
        n_en = sum(1 for t in rows if t.get('en'))
        eds.append({'key': e[0], 'short': e[2], 'lang': e[3], 'author': e[4], 'title': e[5], 'year': e[6], 'about': e[7],
                    'texts': len(rows), 'rendered': n_en, 'flagged': sum(1 for t in rows if t.get('lq')),
                    'scans': sorted(set(re.sub(r'/page/.*', '', t['scan']) for t in rows if t['scan']))})
        total += len(rows); with_en += n_en; lq += sum(1 for t in rows if t.get('lq'))
        tablets |= set(t['p'] for t in rows)
        words += sum(len(t.get('en', '').split()) for t in rows)
    readable = with_en + sum(e['texts'] for e in eds if e['lang'] == 'en')

    gil = []
    gp = os.path.join(FILES, 'gilgamesh_full_text_matches.csv')
    if os.path.exists(gp):
        for r in csv.DictReader(open(gp, encoding='utf-8')):
            gil.append({'id': r['id'], 'lines': int(r['chain']), 'tablet': r['chapter'], 'ms': r['ms'], 'genre': r['genre']})

    def q(s):
        return '"' + str(s).replace('\\', '\\\\').replace('"', '\\"') + '"'
    L = ['# Written by scripts/cuneiform/build-data.py. Do not edit by hand: rerun the script.',
         'table:', '  cut: %d' % table['cut'], '  linked: %d' % table['linked'], '  clean: %d' % table['clean'], '  gap: %d' % table['gap'],
         '  ocr_agreement: %d' % round(100 * sum(agree) / max(1, len(agree))),
         'reader:', '  texts: %d' % total, '  tablets: %d' % len(tablets), '  rendered: %d' % with_en,
         '  readable: %d' % readable, '  flagged: %d' % lq, '  by_names: %d' % sum(1 for e in EDITIONS for t in texts[e[0]] if t.get('names')), '  rendered_words: %d' % words, 'editions:']
    for e in eds:
        L.append('  - key: %s' % e['key'])
        for k in ('short', 'lang', 'author', 'title', 'year', 'about'):
            L.append('    %s: %s' % (k, q(e[k])))
        for k in ('texts', 'rendered', 'flagged'):
            L.append('    %s: %d' % (k, e[k]))
        L.append('    scans: [%s]' % ', '.join(q(s) for s in e['scans']))
    L.append('gilgamesh:')
    for g in gil:
        L.append('  - {id: %s, lines: %d, tablet: %s, ms: %s, genre: %s}' % (q(g['id']), g['lines'], q(g['tablet']), q(g['ms']), q(g['genre'])))
    open(os.path.join(ROOT, 'data', 'cuneiform.yaml'), 'w', encoding='utf-8').write('\n'.join(L) + '\n')
    print('reader: %d texts, %d tablets, %d with an English rendering, %d readable in English, %d flagged' % (total, len(tablets), with_en, readable, lq))
    for e in eds:
        print('  %-5s %4d texts  %s' % (e['key'], e['texts'], e['scans']))


if __name__ == '__main__':
    main()
