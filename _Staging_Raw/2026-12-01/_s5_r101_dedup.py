import json, re, os, hashlib

LIB = r'C:/Library'
fp = json.load(open(r'C:/Library/_Staging_Raw/_dedup_fingerprints.json', encoding='utf-8'))
reg = json.load(open(r'C:/Library/INDEX_REGISTRY.json', encoding='utf-8'))
targets = json.load(open(r'C:/Library/_Staging_Raw/2026-12-01/r101_targets.json', encoding='utf-8'))
comps = reg['components']
regnames = list(comps.keys()) if isinstance(comps, dict) else [c.get('name') for c in comps]
print('REG total', len(regnames))


def norm(n):
    n = n.upper()
    for p in ('FB_DL_', 'FC_DL_', 'I_DL_', 'ST_DL_', 'E_DL_', 'FB_', 'FC_', 'I_', 'ST_', 'E_'):
        if n.startswith(p):
            n = n[len(p):]
            break
    return re.sub(r'[^A-Z0-9]', '', n)


regnorm = {}
for r_ in regnames:
    regnorm.setdefault(norm(r_), []).append(r_)


def lev(a, b):
    if abs(len(a) - len(b)) > 3:
        return 99
    prev = list(range(len(b) + 1))
    for i, ca in enumerate(a, 1):
        cur = [i] + [0] * len(b)
        for j, cb in enumerate(b, 1):
            cur[j] = min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (ca != cb))
        prev = cur
    return prev[-1]


files = {}
for root, ds, fs in os.walk(LIB):
    if '_Staging_Raw' in root:
        continue
    for f in fs:
        if f.endswith('.st'):
            files[f[:-3]] = os.path.join(root, f)

SEC = {'VAR_INPUT': 'in', 'VAR_OUTPUT': 'out', 'VAR_IN_OUT': 'io', 'VAR': 'var'}


def parse(path):
    src = open(path, encoding='utf-8', errors='replace').read()
    lines = src.split('\n')
    buckets = {'in': [], 'out': [], 'io': [], 'var': []}
    sec = None
    for ln in lines:
        s = ln.strip()
        u = s.upper()
        if not s or u.startswith('//'):
            continue
        if u.startswith('FUNCTION_BLOCK') or u.startswith('FUNCTION '):
            continue
        matched = False
        for kw, key in SEC.items():
            if re.match(r'^' + kw + r'\b', u):
                sec = key
                matched = True
                break
        if matched:
            continue
        if u.startswith('END_VAR'):
            sec = None
            continue
        m = re.match(r'^([A-Za-z_]\w*)\s*(?:AT\s+%\S+\s*)?:\s*([A-Za-z_]\w*)', s)
        if m and sec:
            t = m.group(2).upper()
            buckets[sec].append((m.group(1), t))
    return src, lines, buckets


res = []
for t in targets:
    n, name, cat = t['no'], t['name'], t['category']
    p = files.get(name)
    if not p:
        res.append({'no': n, 'name': name, 'ERR': 'FILE_NOT_FOUND'})
        continue
    src, lines, b = parse(p)
    ins, outs, io, vr = b['in'], b['out'], b['io'], b['var']
    sig = hashlib.sha1(('|'.join(sorted(x[1] for x in ins)) + '#' + '|'.join(sorted(x[1] for x in outs))).encode()).hexdigest()[:16]
    sigs = hashlib.sha1(('|'.join(x[1] for x in ins) + '>' + '|'.join(x[1] for x in outs)).encode()).hexdigest()[:16]
    allreal = bool(ins + outs) and all(x[1] in ('REAL', 'LREAL') for x in ins + outs)
    res.append({'no': n, 'name': name, 'cat': cat, 'cx': t['complexity'], 'path': p, 'nlines': len(lines),
                'in': [x[0] + ':' + x[1] for x in ins], 'out': [x[0] + ':' + x[1] for x in outs],
                'io': [x[0] + ':' + x[1] for x in io], 'sig': sig, 'sigs': sigs, 'allreal': allreal,
                'func': t['function']})

print('\n===== NAME HITS =====')
namehits = 0
for r_ in res:
    if 'ERR' in r_:
        print('ERR', r_)
        continue
    nm = r_['name']
    nn = norm(nm)
    hits = []
    for h in regnorm.get(nn, []):
        if h != nm:
            hits.append(('EXACT_NORM', h))
    for rn in regnames:
        rnn = norm(rn)
        if rnn == nn or len(rnn) < 9:
            continue
        d = lev(rnn, nn)
        if d <= 2:
            hits.append(('NEAR_LEV%d' % d, rn))
    if hits:
        namehits += 1
        print(nm, '->', hits[:6])
print('name_hit_files =', namehits)

print('\n===== SIG HITS (excl all-REAL) =====')
sigg = fp['sig_groups']
sighit = 0
allreallist = []
for r_ in res:
    if 'ERR' in r_:
        continue
    if r_['allreal']:
        allreallist.append(r_['name'])
        continue
    g = set(sigg.get(r_['sig'], [])) | set(sigg.get(r_['sigs'], []))
    g.discard(r_['name'])
    if g:
        sighit += 1
        print(r_['name'], 'sig', r_['sig'], '->', sorted(g)[:8])
print('sig_hit_files =', sighit)
print('all-REAL skipped (%d):' % len(allreallist), allreallist)

# intra-round signature collision
print('\n===== INTRA-ROUND SIG DUP =====')
from collections import defaultdict
dd = defaultdict(list)
for r_ in res:
    if 'ERR' in r_:
        continue
    dd[r_['sig']].append(r_['name'])
for k, v in dd.items():
    if len(v) > 1:
        print(k, v, 'allreal=', all(x for x in [1]) and all(
            next(r_ for r_ in res if r_['name'] == n)['allreal'] for n in v))

json.dump(res, open(r'C:/Library/_Staging_Raw/2026-12-01/_s5_r101_parsed.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print('\nparsed written')
