# -*- coding: utf-8 -*-
"""S5 R103 三道去重：名称 / 指纹 / 语义"""
import json, os, re, hashlib, sys

LIB = r'C:\Library'
STG = os.path.join(LIB, '_Staging_Raw', '2026-12-01')
targets = json.load(open(os.path.join(STG, 'r103_targets.json'), encoding='utf-8'))
TNAME = {t['name'] for t in targets}

def strip_comments(src):
    out = []
    i = 0; n = len(src); instr = False
    while i < n:
        c = src[i]
        if instr:
            out.append(c)
            if c == "'":
                if i+1 < n and src[i+1] == "'":
                    out.append("'"); i += 2; continue
                instr = False
            i += 1; continue
        if c == "'":
            instr = True; out.append(' '); i += 1; continue
        if src.startswith('(*', i):
            j = src.find('*)', i+2)
            if j < 0: j = n
            out.append(' ' * (j+2-i)); i = j+2; continue
        if src.startswith('//', i):
            j = src.find('\n', i)
            if j < 0: j = n
            out.append(' ' * (j-i)); i = j; continue
        out.append(c); i += 1
    return ''.join(out)

SEC = re.compile(r'\b(VAR_INPUT|VAR_OUTPUT|VAR_IN_OUT|VAR_TEMP|VAR)\b(.*?)\bEND_VAR\b', re.S|re.I)
DECL = re.compile(r'^\s*([A-Za-z_]\w*\s*(?:AT\s*%?\w+)?)\s*(?:,\s*[A-Za-z_]\w*\s*)*:\s*([^;:]+);', re.M)

def parse(path):
    raw = open(path, encoding='utf-8', errors='replace').read()
    s = strip_comments(raw)
    d = {'inp':[], 'out':[], 'ino':[], 'tmp':[], 'loc':[], 'sm':False, 'lines':raw.count('\n')+1}
    for m in SEC.finditer(s):
        sec = m.group(1).upper(); body = m.group(2)
        names = []
        for dm in DECL.finditer(body):
            ty = dm.group(2).strip()
            ty = re.sub(r'\s*:=.*$', '', ty).strip()
            ty = re.sub(r'\s+', '', ty)
            names.append(ty)
        key = {'VAR_INPUT':'inp','VAR_OUTPUT':'out','VAR_IN_OUT':'ino','VAR_TEMP':'tmp','VAR':'loc'}[sec]
        d[key].extend(names)
    d['sm'] = bool(re.search(r'\bCASE\b', s)) and bool(re.search(r'E_DL_|_eState', s))
    d['kind'] = 'FB' if re.search(r'\bFUNCTION_BLOCK\b', s, re.I) else ('FC' if re.search(r'\bFUNCTION\b', s, re.I) else '?')
    d['body'] = s
    return d

def prefixof(ty):
    t = ty.upper()
    if t.startswith('ARRAY'): return 'a'
    if t in ('BOOL',): return 'b'
    if t in ('REAL','LREAL'): return 'f'
    if t in ('TIME','LTIME'): return 't'
    if t in ('INT','DINT','SINT','LINT'): return 'n'
    if t in ('UINT','UDINT','USINT','ULINT','WORD','DWORD','BYTE'): return 'u'
    if t.startswith('STRING') or t.startswith('WSTRING'): return 's'
    if t.startswith('E_'): return 'e'
    if t.startswith('ST_'): return 'st'
    if t.startswith('I_'): return 'i'
    if t.startswith('FB_'): return 'fb'
    return 'x'

def sig_of(d):
    seq = ''.join(sorted(prefixof(t) for t in d['inp']))
    oseq = ''.join(sorted(prefixof(t) for t in d['out']))
    nseg = 0
    m = re.findall(r'\bCASE\b.*?\bOF\b(.*?)\bEND_CASE\b', d['body'], re.S)
    for seg in m:
        nseg += len(re.findall(r'^\s*(?:E_DL_\w+\.)?(\w+)\s*:', seg, re.M))
    key = f"{d['kind']}|{seq}|{oseq}|{len(d['inp'])}|{len(d['out'])}|{nseg if d['sm'] else 0}"
    return hashlib.sha1(key.encode()).hexdigest()[:16], key

ROOTNOISE = {'dl','fb','fc','calc','ctrl','control','seq','guard','limit','const','and','the','of'}

def roots(name):
    b = re.sub(r'^(FB_|FC_|I_|ST_|E_|PRG_)+', '', name)
    b = re.sub(r'^DL_', '', b)
    parts = re.findall(r'[A-Z]+(?=[A-Z][a-z])|[A-Z]?[a-z]+|[A-Z]+|\d+', b)
    toks = set()
    for p in parts:
        p = p.lower()
        if p in ROOTNOISE or len(p) < 2: continue
        toks.add(p)
    return frozenset(toks)

# ---------- 库内全量 ----------
lib_files = []
for cat in ('DL_Motion','DL_Algo','DL_Process','DL_Base','DL_Comm','DL_Safety','DL_Hmi','DL_Util'):
    d = os.path.join(LIB, cat)
    if not os.path.isdir(d): continue
    for f in os.listdir(d):
        if f.endswith('.st'):
            lib_files.append((cat, f[:-3], os.path.join(d, f)))
lib_names = {}
for cat, nm, p in lib_files:
    lib_names.setdefault(nm, []).append((cat, p))
print('库内 .st 总数 =', len(lib_files), '唯一名 =', len(lib_names))

lib_parsed = {}
for cat, nm, p in lib_files:
    if nm in TNAME: continue
    try: lib_parsed[nm] = (parse(p), p)
    except Exception as e: pass
print('库内已解析 =', len(lib_parsed))

fp = {}
for nm, (d, p) in lib_parsed.items():
    s, key = sig_of(d)
    fp[nm] = (s, key, d, p)
from collections import defaultdict
sig_g = defaultdict(list); api_g = defaultdict(list)
for nm,(s,key,d,p) in fp.items():
    sig_g[s].append(nm); api_g[roots(nm)].append(nm)

res = []
for t in targets:
    nm = t['name']; path = os.path.join(LIB, t['category'], nm + '.st')
    d = parse(path); s, key = sig_of(d); rt = roots(nm)
    # ① 名称
    name_hit = []
    if nm in lib_names: name_hit.append(('EXACT', nm))
    norm = re.sub(r'^(FB_|FC_|I_|ST_|E_)+', '', nm)
    norm = re.sub(r'^DL_', '', norm).lower()
    for ln in lib_names:
        l2 = re.sub(r'^(FB_|FC_|I_|ST_|E_)+', '', ln); l2 = re.sub(r'^DL_', '', l2).lower()
        if l2 == norm and ln != nm: name_hit.append(('NORM', ln))
    # ③ 指纹
    sig_hit = [x for x in sig_g.get(s, []) if x != nm]
    api_hit = [x for x in api_g.get(rt, []) if x != nm]
    # ② 语义：token 交集
    sem = []
    for ln,(s2,key2,d2,p2) in fp.items():
        rt2 = roots(ln)
        inter = rt & rt2
        # 共同前缀词 >=2 视为同宾语族
        if len(inter) >= 2:
            j = len(inter)/len(rt|rt2)
            sem.append((round(j,3), ln, sorted(inter)))
    sem.sort(reverse=True)
    res.append({'no':t['no'],'name':nm,'cat':t['category'],'kind':t['kind'],'title':t['purpose'][:40],
                'in_n':len(d['inp']),'out_n':len(d['out']),'sm':d['sm'],'sig':s,'sigkey':key,
                'name_hit':name_hit,'sig_hit':sig_hit,'api_hit':api_hit,'sem':sem[:6]})

json.dump(res, open(os.path.join(STG,'_s5_dedup_raw.json'),'w',encoding='utf-8'), ensure_ascii=False, indent=1)

print('\n=== 名称命中 ===')
for r in res:
    if r['name_hit']: print(r['no'], r['name'], r['name_hit'])
print('名称命中件数 =', sum(1 for r in res if r['name_hit']))
print('\n=== 指纹全同(sig) ===')
for r in res:
    if r['sig_hit']: print(r['no'], r['name'], r['sigkey'], '->', r['sig_hit'])
print('sig命中件数 =', sum(1 for r in res if r['sig_hit']))
print('\n=== api词根全同 ===')
for r in res:
    if r['api_hit']: print(r['no'], r['name'], '->', r['api_hit'])
print('api命中件数 =', sum(1 for r in res if r['api_hit']))
print('\n=== 语义 Top3 ===')
for r in res:
    print(r['no'], r['name'], '|', r['sem'][:3])
