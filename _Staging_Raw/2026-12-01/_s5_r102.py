# -*- coding: utf-8 -*-
import json, re, hashlib, os, sys, io
BASE=r'C:\Library\_Staging_Raw'
D=os.path.join(BASE,'2026-12-01')
files=[l.strip() for l in open(os.path.join(D,'_r102_files.txt'),encoding='utf-8') if l.strip()]
names=[l.strip() for l in open(os.path.join(D,'_names_r102.txt'),encoding='utf-8') if l.strip()]
fp=json.load(open(os.path.join(BASE,'_dedup_fingerprints.json'),encoding='utf-8'))
sig_groups=fp.get('sig_groups',{})
tok_index=fp.get('token_index',{})

def parse(path):
    txt=open(path,encoding='utf-8',errors='replace').read()
    lines=txt.split('\n')
    # collect var blocks
    ins=[]; outs=[]; inouts=[]; vars_=[]
    cur=None
    enum_defs=[]
    for ln in lines:
        s=ln.strip()
        up=s.upper()
        if re.match(r'^VAR_OUTPUT\b',up): cur='out'; continue
        if re.match(r'^VAR_INPUT\b',up): cur='in'; continue
        if re.match(r'^VAR_IN_OUT\b',up): cur='io'; continue
        if re.match(r'^VAR(_TEMP|_STAT|_GLOBAL|_EXTERNAL)?\b',up): cur='v'; continue
        if re.match(r'^END_VAR\b',up): cur=None; continue
        if re.match(r'^(TYPE|END_TYPE|FUNCTION_BLOCK|FUNCTION|END_FUNCTION|METHOD|END_METHOD)\b',up):
            if re.match(r'^TYPE\b',up): pass
            cur=None
        if cur:
            m=re.match(r'^\s*([A-Za-z_][\w\s,]*?)\s*:\s*([A-Za-z_][\w\.]*)\s*(?::=.*|;.*)?$',s)
            if m:
                nm=m.group(1).strip(); ty=m.group(2).strip().upper()
                item=(nm,ty)
                if cur=='in': ins.append(item)
                elif cur=='out': outs.append(item)
                elif cur=='io': inouts.append(item)
                else: vars_.append(item)
    # enum definitions inside file
    for m in re.finditer(r'\)\s*:\s*(?:INT|DINT|SINT|USINT)\s*:=',txt):
        pass
    for m in re.finditer(r'TYPE\s+(\w+)\s*:',txt):
        enum_defs.append(m.group(1))
    return dict(path=path,lines=lines,nlines=len(lines),ins=ins,outs=outs,inouts=inouts,vars=vars_,enums=enum_defs)

def norm(name):
    n=name
    for p in ('FB_DL_','FC_DL_','FB_','FC_','ST_','I_','E_'):
        if n.startswith(p): n=n[len(p):]; break
    return n.lower()

def strip_prefix(name):
    n=name
    for p in ('FB_DL_','FC_DL_'):
        if n.startswith(p): return n[len(p):]
    return n

name_set={}
for n in names:
    name_set.setdefault(norm(n),[]).append(n)

info=[]
for p in files:
    d=parse(p)
    d['name']=os.path.basename(p)[:-3]
    d['dir']=os.path.basename(os.path.dirname(p))
    d['ntype']=norm(d['name'])
    d['sp']=strip_prefix(d['name'])
    info.append(d)

# name dedup
print('=== NAME DEDUP ===')
for d in info:
    hits=[x for x in name_set.get(d['ntype'],[]) if x!=d['name']]
    same_family=[x for x in name_set.get(d['ntype'],[]) if norm(x)==d['ntype']]
    d['name_hits']=hits
    if hits: print(d['name'],'->',hits)
# also fuzzy: same stripped suffix core
print('=== NAME NEIGHBOR (share core token) ===')
stop=set('calc ctrl seq guard limit calc fb fc axis'.split())
for d in info:
    core=set(re.findall(r'[A-Z][a-z0-9]+',d['sp']) )
    core={c.lower() for c in core}-stop
    d['core']=core

# fingerprint
def sig_of(d):
    ty_i=sorted(t for _,t in d['ins'])
    ty_o=sorted(t for _,t in d['outs'])
    alltypes=ty_i+ty_o
    key='|'.join(sorted(set(alltypes)))
    h=hashlib.sha1(key.encode()).hexdigest()[:16]
    allel=[t for t in alltypes]
    is_all_real = bool(allel) and all(t in ('REAL',) for t in allel)
    return h, is_all_real, ty_i, ty_o

name2sig={}
for h,grp in sig_groups.items():
    for g in grp: name2sig[g]=h

print('=== FINGERPRINT DEDUP (non all-REAL) ===')
for d in info:
    h,ar,ti,to=sig_of(d)
    d['sig']=h; d['allreal']=ar
    if ar:
        d['fp_hits']=[]
        print('SKIP-ALLREAL',d['name'],h)
        continue
    hits=[x for x in sig_groups.get(h,[]) if x!=d['name'] and norm(x)!=d['ntype']]
    d['fp_hits']=hits
    if hits: print('FP-HIT',d['name'],h,'->',hits)

# intra-batch
print('=== INTRA-BATCH FP ===')
seen={}
for d in info:
    if d['allreal']: continue
    seen.setdefault(d['sig'],[]).append(d['name'])
for h,g in seen.items():
    if len(g)>1: print('INTRA',h,g)

json.dump([{k:v for k,v in d.items() if k!='lines'} for d in info],open(os.path.join(D,'_s5_r102_parsed.json'),'w',encoding='utf-8'),ensure_ascii=False,indent=1)

# ---- structural scans ----
print('=== STRUCT SCAN ===')
for d in info:
    L=d['lines']; n=d['nlines']
    body=L
    outnames=[nm for nm,_ in d['outs']]
    def find(pat):
        return [i+1 for i,l in enumerate(body) if re.search(pat,l,re.I)]
    d['div']=find(r'/\s*[A-Za-z_]')
    d['case']=find(r'^\s*CASE\b')
    d['else']=find(r'^\s*ELSE\s*$')
    d['ton']=find(r'\bTON\b|\bTOF\b|\bR_TRIG\b')
    d['rets']=find(r'^\s*RETURN\s*;')
    # output assignment lines
    oa={}
    for o in outnames:
        ls=[i+1 for i,l in enumerate(body) if re.search(r'(^|[^A-Za-z0-9_])'+re.escape(o)+r'\s*:=',l)]
        oa[o]=ls
    d['outassign']=oa
    d['unassigned']=[o for o,ls in oa.items() if not ls]
    # division guard: check denominators
    print(d['name'],'out=',len(outnames),'unassigned=',d['unassigned'],'case=',d['case'],'else=',len(d['else']),'RETURN=',d['rets'])
