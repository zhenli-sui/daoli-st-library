# -*- coding: utf-8 -*-
"""S5 R103：L4 出口分析机（VAR_OUTPUT 分支覆盖 / 故障分支引用原参 / 裁决段唯一性 / R21 初值）"""
import json, os, re, sys
LIB = r'C:\Library'
STG = os.path.join(LIB, '_Staging_Raw', '2026-12-01')
targets = json.load(open(os.path.join(STG, 'r103_targets.json'), encoding='utf-8'))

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
            out.append('')  # 保留行结构
            seg=src[i:j+2]
            out.append('\n'*seg.count('\n'))
            i=j+2;continue
        if src.startswith('//',i):
            j=src.find('\n',i); j=n if j<0 else j
            out.append('');i=j;continue
        out.append(c);i+=1
    return ''.join(out)

TYPES={'BOOL','REAL','LREAL','INT','DINT','SINT','LINT','UINT','UDINT','USINT','ULINT','TIME','LTIME','WORD','DWORD','BYTE'}
def fmt(t):
    t=t.upper()
    if t=='BOOL':return 'B'
    if t in ('REAL','LREAL'):return 'F'
    if t in ('INT','DINT','SINT','LINT','UINT','UDINT','USINT','ULINT','WORD','DWORD','BYTE'):return 'I'
    if t in ('TIME','LTIME'):return 'T'
    return 'X'

def analyze(path):
    raw=open(path,encoding='utf-8',errors='replace').read()
    s=strip_comments(raw)
    lines=s.split('\n')
    # VAR_OUTPUT 名单
    outs={}
    mo=re.search(r'\bVAR_OUTPUT\b(.*?)\bEND_VAR\b',s,re.S|re.I)
    if mo:
        for dm in re.finditer(r'^\s*([A-Za-z_]\w*)\s*(?:,\s*[A-Za-z_]\w*\s*)*:\s*([A-Za-z_][\w\[\]\.\s]*?)\s*(?::=|;)',mo.group(1),re.M):
            nm=dm.group(1); ty=dm.group(2).strip().upper()
            base=ty.split('[')[0].strip()
            outs[nm]=fmt(base)
    body_start = 0
    for i,l in enumerate(lines):
        if re.match(r'^(FUNCTION_BLOCK|FUNCTION)\b',l.strip(),re.I):
            body_start=i; break
    # 行索引（1-based）
    assign={}
    for nm in outs:
        assign[nm]=[]
    for i,l in enumerate(lines,1):
        code=l.split('//')[0]
        m=re.match(r'^\s*([A-Za-z_]\w*)\s*(?:\[[^\]]*\])?\s*:=',code)
        if m and m.group(1) in outs:
            assign[m.group(1)].append(i)
    # 顶层分支结构：找最后的顶层 IF（缩进 0）块
    depth=0; blocks=[]  # (start,end)
    stack=[]
    for i,l in enumerate(lines,1):
        code=l.strip().lower()
        if re.match(r'^if\b',code): stack.append(i)
        elif re.match(r'^end_if\b',code):
            if stack: st=stack.pop(); blocks.append((st,i))
    return raw,lines,outs,assign,blocks

def branch_bodies(lines,start,end):
    """把 IF..END_IF 按顶层 ELSIF/ELSE 切段，返回 [(标签行, [行号范围])]"""
    segs=[];cur=start;labs=[]
    depth=0
    for i in range(start,end):
        code=lines[i-1].strip().lower()
        if re.match(r'^if\b',code) or re.match(r'^case\b',code): depth+=1
        elif re.match(r'^end_if\b',code) or re.match(r'^end_case\b',code): depth-=1
        if depth==1 and (re.match(r'^elsif\b',code) or re.match(r'^else\b',code)):
            segs.append((cur,i-1));cur=i
    segs.append((cur,end-1))
    return segs

rep=[]
for t in targets:
    nm=t['name'];p=os.path.join(LIB,t['category'],nm+'.st')
    raw,lines,outs,assign,blocks=analyze(p)
    # 最终裁决块 = 最后一个顶层 IF 块
    # 最终裁决块 = 覆盖出口赋值点最多的顶层 IF 块
    def score(b):
        return sum(1 for nm in outs for x in assign[nm] if b[0]<=x<=b[1])
    fin=None
    if blocks:
        fin=max(blocks,key=lambda b:(score(b),-b[0]))
    row={'name':nm,'no':t['no'],'outs':outs,'assign':{k:v for k,v in assign.items()},
         'fin':fin,'n_blocks':len(blocks)}
    # 出口分支覆盖：每个出口是否在最终裁决块的每个分支都有赋值
    miss_all={}; miss_branch={}
    if fin:
        segs=branch_bodies(lines,fin[0],fin[1])
        for on,d in outs.items():
            tot=len(assign[on])
            # 分支内赋值
            covered=[]
            for (a,b) in segs:
                ok=any(a<=x<=b for x in assign[on])
                covered.append(ok)
            if tot==0: miss_all[on]='零赋值'
            elif sum(covered)<len(segs): miss_branch[on]=[i for i,ok in enumerate(covered) if not ok]
    row['unassigned']=miss_all; row['branch_gap']=miss_branch
    # R21：VAR 保持量无初值
    mv=re.search(r'\nVAR\b(.*?)\bEND_VAR\b',s_:=strip_comments(raw),re.S)
    noinit=[]
    if mv:
        for dm in re.finditer(r'^\s*([A-Za-z_]\w*)\s*:\s*([A-Za-z_][\w\[\]\.\s]*?)\s*;',mv.group(1),re.M):
            noinit.append((dm.group(1),dm.group(2).strip()))
    row['noinit']=noinit
    rep.append(row)

json.dump(rep,open(os.path.join(STG,'_s5_l4.json'),'w',encoding='utf-8'),ensure_ascii=False,indent=1)
print('件  出口数  零赋值  分支缺口')
for r in rep:
    gaps={k:v for k,v in r['branch_gap'].items() if v}
    flag='  <<<' if (r['unassigned'] or gaps) else ''
    print(f"{r['no']:>2} {r['name'][:36]:36s} out={len(r['outs']):2d} 零={list(r['unassigned'])} 缺={ {k:len(v) for k,v in gaps.items()} }{flag}")
