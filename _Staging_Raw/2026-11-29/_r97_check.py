import re, os, json
from collections import defaultdict, Counter

BASE = r'C:\Library'
raw = open(os.path.join(BASE, '_Staging_Raw/2026-11-29/_r97_files.txt'), encoding='utf-8').read().replace('\r', '')
files = [l.strip() for l in raw.split('\n') if l.strip()]


def parse(p):
    s = open(p, encoding='utf-8').read()
    s = re.sub(r'\(\*.*?\*\)', '', s, flags=re.S)
    s = re.sub(r'//[^\n]*', '', s)
    m = re.search(r'(FUNCTION_BLOCK|FUNCTION)\s+(\S+)', s)
    kind, name = m.group(1), m.group(2)

    def block(tag):
        mm = re.search(tag + r'(.*?)END_VAR', s, flags=re.S)
        if not mm:
            return []
        out = []
        for line in mm.group(1).split(';'):
            line = line.strip()
            if ':' not in line:
                continue
            v, t = line.split(':', 1)
            t = t.split(':=')[0].strip()
            out.append((v.strip(), t))
        return out

    return kind, name, block('VAR_INPUT'), block('VAR_OUTPUT')


sig = {}
for f in files:
    k, n, i, o = parse(f)
    sig[n] = (k, [t for _, t in i], [t for _, t in o], f)

g = defaultdict(list)
for n, (k, it, ot, f) in sig.items():
    g[(k, tuple(it), tuple(ot))].append(n)

print('=== identical signature triplets (POU, IN types, OUT types) ===')
found = False
for k, v in g.items():
    if len(v) > 1:
        found = True
        print(k[0], '| IN:', k[1], '| OUT:', k[2], '->', v)
if not found:
    print('(none)')

print()
print('=== all-REAL input buckets (EXCLUDED per instruction) ===')
for k, v in g.items():
    if k[1] and all(t in ('REAL', 'LREAL') for t in k[1]):
        print('n=%d in=%d out=%d' % (len(v), len(k[1]), len(k[2])), v)

print()
print('=== coarse fingerprint vs _dedup_fingerprints.json (kind, in_n, out_n) ===')
fp = json.load(open(os.path.join(BASE, '_Staging_Raw/_dedup_fingerprints.json'), encoding='utf-8'))['components']
for n, (k, it, ot, f) in sorted(sig.items()):
    kk = 'FB' if k == 'FUNCTION_BLOCK' else 'FC'
    hits = [c for c, d in fp.items() if d['kind'] == kk and d['in_n'] == len(it) and d['out_n'] == len(ot)]
    print('%-38s %s in=%2d out=%2d coarse=%2d %s' % (n, kk, len(it), len(ot), len(hits), hits[:5]))
