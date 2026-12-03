# -*- coding: utf-8 -*-
"""S5 R103 三道去重 v2：以 INDEX_REGISTRY(2285) 为库内全量口径"""
import json, os, re, hashlib
from collections import defaultdict

LIB = r'C:\Library'
STG = os.path.join(LIB, '_Staging_Raw', '2026-12-01')
targets = json.load(open(os.path.join(STG, 'r103_targets.json'), encoding='utf-8'))
TNAME = {t['name'] for t in targets}
reg = json.load(open(os.path.join(LIB, 'INDEX_REGISTRY.json'), encoding='utf-8'))['components']
RDIR = os.path.dirname  # unused

def strip_comments(src):
    out=[];i=0;n=len(src);instr=False
    while i<n:
        c=src[i]
        if instr:
            out.append(c)
            if c=="'":
                if i+1<n and src[i+1]=="'": out.append("'");i+=2;continue
                instr=False
            i+=1;continue
        if c=="'": instr=True;out.append(' ');i+=1;continue
        if src.startswith('(*',i):
            j=src.find('*)',i+2); j=n if j<0 else j
            out.append(' '*(j+2-i));i=j+2;continue
        if src.startswith('//',i):
            j=src.find('\n',i); j=n if j<0 else j
            out.append(' '*(j-i));i=j;continue
        out.append(c);i+=1
    return ''.join(out)

SEC=re.compile(r'\b(VAR_INPUT|VAR_OUTPUT|VAR_IN_OUT|VAR_TEMP|VAR)\b(.*?)\bEND_VAR\b',re.S|re.I)
DECL=re.compile(r'^\s*([A-Za-z_]\w*)\s*(?:,\s*[A-Za-z_]\w*\s*)*:\s*([^;:]+);',re.M)
def parse(path):
    raw=open(path,encoding='utf-8',errors='replace').read()
    s=strip_comments(raw)
    d={'inp':[],'out':[],'ino':[],'tmp':[],'loc':[],'raw':raw,'body':s,'lines':raw.count('\n')+1}
    for m in SEC.finditer(s):
        sec=m.group(1).upper();body=m.group(2)
        for dm in DECL.finditer(body):
            ty=re.sub(r'\s*:=.*$','',dm.group(2)).strip();ty=re.sub(r'\s+','',ty)
            d[{'VAR_INPUT':'inp','VAR_OUTPUT':'out','VAR_IN_OUT':'ino','VAR_TEMP':'tmp','VAR':'loc'}[sec]].append(ty)
    d['sm']=bool(re.search(r'\bCASE\b',s))
    d['kind']='FB' if re.search(r'\bFUNCTION_BLOCK\b',s,re.I) else ('FC' if re.search(r'\bFUNCTION\b',s,re.I) else '?')
    return d

def po(ty):
    t=ty.upper()
    if t.startswith('ARRAY'):return 'a'
    if t=='BOOL':return 'b'
    if t in ('REAL','LREAL'):return 'f'
    if t in ('TIME','LTIME'):return 't'
    if t in ('INT','DINT','SINT','LINT'):return 'n'
    if t in ('UINT','UDINT','USINT','ULINT','WORD','DWORD','BYTE'):return 'u'
    if t.startswith('STRING') or t.startswith('WSTRING'):return 's'
    if t.startswith('E_'):return 'e'
    if t.startswith('ST_'):return 'st'
    if t.startswith('FB_'):return 'fb'
    if t.startswith('I_'):return 'i'
    return 'x'
def sig_of(d):
    seq=''.join(sorted(po(t) for t in d['inp']))
    oseq=''.join(sorted(po(t) for t in d['out']))
    nseg=0
    for seg in re.findall(r'\bCASE\b.*?\bOF\b(.*?)\bEND_CASE\b',d['body'],re.S):
        nseg+=len(re.findall(r'^\s*(?:E_DL_\w+\.)?\w+\s*:',seg,re.M))
    key=f"{d['kind']}|{seq}|{oseq}|{len(d['inp'])}|{len(d['out'])}|{nseg if d['sm'] else 0}"
    return hashlib.sha1(key.encode()).hexdigest()[:16],key
def api_of(d):
    # 逻辑骨架同构度：函数调用 + 关键字结构签名
    b=d['body']
    calls=sorted(set(re.findall(r'\b(TON|TOF|TP|R_TRIG|F_TRIG|CTU|CTD|ABS|SQRT|EXPT|LIMIT|SEL|MUX|MAX|MIN|TRUNC|MOD|LN|LOG|EXP|SIN|COS|TAN)\b',b)))
    ifs=len(re.findall(r'\bIF\b',b)); els=len(re.findall(r'\bELSIF\b',b)); cas=len(re.findall(r'\bCASE\b',b))
    fors=len(re.findall(r'\bFOR\b',b))
    return '|'.join(calls)+f'#IF{ifs}#EL{els}#CA{cas}#FO{fors}'

# 库内全量（排除44件自身）
lib=[]
for c in reg:
    nm=c['name']
    if nm in TNAME: continue
    lib.append(c)
print('注册表总数',len(reg),'｜排除本轮44件后库内',len(lib))

libnames={c['name']:c for c in lib}
lp={}
for c in lib:
    p=c.get('file_path')
    if not p:
        for cat in ('DL_Base','DL_MathData','DL_Algo','DL_Device','DL_Motion','DL_Process'):
            q=os.path.join(LIB,cat,c['name']+'.st')
            if os.path.exists(q): p=q;break
    if p and os.path.exists(p):
        try: lp[c['name']]=(parse(p),p,c)
        except Exception: pass
print('可解析库内件',len(lp))

sig_g=defaultdict(list)
for nm,(d,p,c) in lp.items():
    sig_g[sig_of(d)[0]].append(nm)

res=[]
for t in targets:
    nm=t['name'];p=os.path.join(LIB,t['category'],nm+'.st')
    d=parse(p);s,key=sig_of(d)
    # ① 名称（区分大小写精确 + 规范化）
    nh=[]
    if nm in libnames: nh.append(('EXACT_CI',nm))
    norm=re.sub(r'^(FB_|FC_|I_|ST_|E_)+','',nm); norm=re.sub(r'^DL_','',norm).lower()
    for ln in libnames:
        l2=re.sub(r'^(FB_|FC_|I_|ST_|E_)+','',ln); l2=re.sub(r'^DL_','',l2).lower()
        if l2==norm: nh.append(('NORM',ln))
    # 大小写变体
    low=[ln for ln in libnames if ln.lower()==nm.lower()]
    for ln in low: nh.append(('CASEVAR',ln))
    # ③ 指纹
    sh=[x for x in sig_g.get(s,[]) if x!=nm]
    res.append(dict(no=t['no'],name=nm,cat=t['category'],kind=t['kind'],family=t['family'],
        purpose=t['purpose'],in_n=len(d['inp']),out_n=len(d['out']),sm=d['sm'],sig=s,sigkey=key,
        name_hit=nh,sig_hit=sh, tags=t.get('source_tag','')))
json.dump(res,open(os.path.join(STG,'_s5_dedup_raw2.json'),'w',encoding='utf-8'),ensure_ascii=False,indent=1)
print('\n① 名称命中件数 =',sum(1 for r in res if r['name_hit']))
for r in res:
    if r['name_hit']: print('  ',r['name'],r['name_hit'])
print('\n③ 指纹全同件数 =',sum(1 for r in res if r['sig_hit']))
for r in res:
    if r['sig_hit']: print('  ',r['name'],r['sigkey'],'->',len(r['sig_hit']),r['sig_hit'][:6])

# ② 语义：tag 词根 + 名称词根 + purpose 关键词 三重
STOP=set('and the of for to with by in on a an is are from unit 单位 换算 计算 与 和'.split())
def toks(s):
    s=s.lower(); s=re.sub(r'[^a-z0-9\u4e00-\u9fff]+',' ',s)
    return {w for w in s.split() if len(w)>2 and w not in STOP}
print('\n② 语义候选（tag∩≥2 或 名称词根∩≥2）')
out=[]
for r in res:
    tt=toks(' '.join([r['purpose']]))
    nm_t=toks(re.sub(r'(?<!^)(?=[A-Z])',' ',re.sub(r'^(FB_|FC_|DL_)','',r['name'])))
    cand=[]
    for c in lib:
        ct=toks(' '.join(c.get('function_tags') or []))
        cn=toks(re.sub(r'(?<!^)(?=[A-Z])',' ',re.sub(r'^(FB_|FC_|DL_)','',c['name'])))
        o1=len(tt&ct); o2=len(nm_t&cn)
        if o1>=2 or o2>=2:
            cand.append((o1+o2*2,c['name'],sorted(tt&ct),sorted(nm_t&cn)))
    cand.sort(reverse=True)
    r['sem']=cand[:5]
    out.append(r)
    print(r['no'],r['name'],'->',[(x[1],x[0]) for x in cand[:3]])
print('\n② 语义候选非空件数 =',sum(1 for r in res if r['sem']))
