import json, re, os

parsed = json.load(open(r'C:/Library/_Staging_Raw/2026-12-01/_s5_r101_parsed.json', encoding='utf-8'))
out = []
for r in parsed:
    if 'ERR' in r:
        out.append(r)
        continue
    src = open(r['path'], encoding='utf-8', errors='replace').read()
    L = src.split('\n')
    body_start = 0
    for i, ln in enumerate(L):
        if re.search(r'\bEND_VAR\b', ln, re.I):
            body_start = i
    outs = [x.split(':')[0] for x in r['out']]
    ins = [x.split(':')[0] for x in r['in']]
    assign = {}
    for o in outs:
        hits = []
        for i, ln in enumerate(L):
            if i <= body_start:
                continue
            code = re.sub(r'//.*$', '', ln)
            if re.search(r'(?<![A-Za-z0-9_.])' + re.escape(o) + r'\s*:=', code):
                hits.append(i + 1)
        assign[o] = hits
    frozen = [o for o in outs if not assign[o]]
    # reading an output as rhs (holding) & raw input in fault branch
    fault_ref = {}
    for o in outs:
        pass
    # division guards
    divs = []
    for i, ln in enumerate(L):
        code = re.sub(r'//.*$', '', ln)
        for m in re.finditer(r'/\s*([A-Za-z_]\w*)', code):
            divs.append((i + 1, m.group(1), code.strip()[:90]))
    # timer calls
    tm = []
    for i, ln in enumerate(L):
        code = re.sub(r'//.*$', '', ln)
        if re.search(r'\b(TON|TOF|TP|R_TRIG|F_TRIG)\s*\(', code, re.I):
            stripped = ln
            indent = len(stripped) - len(stripped.lstrip())
            tm.append((i + 1, indent, code.strip()[:80]))
    # status var write count / CASE branch spread
    statusw = {}
    for i, ln in enumerate(L):
        code = re.sub(r'//.*$', '', ln)
        m = re.match(r'^\s*((?:_?[neE])?(?:State|Step|Phase|St|_nState|_nStep|_eState)\w*)\s*:=', code)
        if m:
            statusw.setdefault(m.group(1), []).append(i + 1)
    # bError set outside fault
    berr = [(i + 1, ln.strip()[:80]) for i, ln in enumerate(L) if re.search(r'\bbError\s*:=', re.sub(r'//.*$', '', ln))]
    # BOOL vars without init
    noinit = []
    for i, ln in enumerate(L):
        if i > body_start:
            break
        s = re.sub(r'//.*$', '', ln).strip()
        m = re.match(r'^(_?\w+)\s*:\s*BOOL\s*(:=\s*(\w+))?\s*;', s, re.I)
        if m:
            nm = m.group(1)
            if nm.startswith('_') and m.group(3) is None:
                noinit.append((i + 1, nm))
    out.append({'no': r['no'], 'name': r['name'], 'cat': r['cat'], 'cx': r['cx'], 'nlines': r['nlines'],
                'outs': outs, 'frozen': frozen, 'assign': assign, 'divs': divs, 'timers': tm,
                'statusw': statusw, 'berr': berr, 'noinit': noinit})

json.dump(out, open(r'C:/Library/_Staging_Raw/2026-12-01/_s5_r101_scan.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)

for o in out:
    if 'ERR' in o:
        print('ERR', o); continue
    print('\n===#%02d %s [cx%d L%d] outs=%d' % (o['no'], o['name'], o['cx'], o['nlines'], len(o['outs'])))
    if o['frozen']:
        print('  !! R19_EXIT_FROZEN:', [(f, o['assign'][f]) for f in o['frozen']])
    if o['noinit']:
        print('  R21 noinit():', o['noinit'])
    unguarded = [d for d in o['divs']]
    if unguarded:
        print('  DIV:', unguarded[:8])
    if o['timers']:
        print('  TIMER:', o['timers'][:6])
    multi = {k: v for k, v in o['statusw'].items() if len(v) > 3}
    if multi:
        print('  STATUS_MULTIWRITE:', multi)
    if len(o['berr']) > 1:
        print('  bError writes:', o['berr'])
