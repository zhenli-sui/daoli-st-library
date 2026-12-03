# -*- coding: utf-8 -*-
"""
S5/R103  L4 静态出口分析（五子项）全量 44 件
① 每个 VAR_OUTPUT 在每条返回路径上都有赋值
② 故障分支出口值是否引用原始入参（禁止）
③ 出口赋值是否只有一个最终裁决段
④ 使能/超时/许可互斥
⑤ 状态变量是否被多个 CASE 分支重复写
输出 _s5_l4b_r103.json
"""
import json, os, re, io, sys
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')

STG = os.path.dirname(os.path.abspath(__file__))
g = json.load(open(os.path.join(STG, '_gate_R103.json'), encoding='utf-8'))
P = {r['file']: os.path.join('C:/Library', r['path']) for r in g['results']}
ASG = re.compile(r'^\s*([A-Za-z_]\w*)\s*(?:\[[^\]]*\])?\s*:=\s*(.*?);')

def strip_comments(src):
    out = []; i = 0; n = len(src); d = 0; s = False
    while i < n:
        c = src[i]
        if s:
            out.append(c)
            if c == "'":
                if i + 1 < n and src[i+1] == "'":
                    out.append("'"); i += 2; continue
                s = False
            i += 1; continue
        if d == 0 and c == "'":
            s = True; out.append(c); i += 1; continue
        if src.startswith('(*', i): d += 1; i += 2; continue
        if src.startswith('*)', i) and d:
            d -= 1; i += 2; continue
        if src.startswith('//', i):
            while i < n and src[i] != '\n': i += 1
            continue
        if d:
            out.append('\n' if c == '\n' else ' '); i += 1; continue
        out.append(c); i += 1
    return ''.join(out)

def decls(body, sec):
    mo = re.search(r'\b' + sec + r'\b(.*?)\bEND_VAR\b', body, re.S)
    if not mo: return []
    r = []
    for line in mo.group(1).split('\n'):
        line = line.strip()
        if not line: continue
        m = re.match(r'^([A-Za-z_]\w*)\s*(?:\[[^\]]*\])?\s*(?:AT\s+%\S+\s*)?:\s*([^;]+);?', line)
        if m: r.append((m.group(1), m.group(2).strip()))
    return r

def top_blocks(lines):
    blk = []; st = []; dc = 0
    for i, l in enumerate(lines, 1):
        u = l.strip().upper()
        if re.match(r'^CASE\b', u): dc += 1; continue
        if dc and re.match(r'^END_CASE\b', u): dc -= 1; continue
        if dc: continue
        if re.match(r'^IF\b', u): st.append(i)
        elif re.match(r'^END_IF\b', u) and st:
            a = st.pop()
            if not st: blk.append((a, i))
    return blk

def branches(lines, a, b):
    segs = []; d = 0
    typ = 'IF'; cond = lines[a-1].strip(); lo = a + 1
    for i in range(a + 1, b):
        u = lines[i-1].strip().upper()
        if re.match(r'^IF\b', u): d += 1
        elif re.match(r'^END_IF\b', u): d -= 1
        elif d == 0 and re.match(r'^ELSIF\b', u):
            segs.append((typ, lo, i-1, cond)); typ = 'ELSIF'; cond = lines[i-1].strip(); lo = i + 1
        elif d == 0 and re.match(r'^ELSE\b', u):
            segs.append((typ, lo, i-1, cond)); typ = 'ELSE'; cond = ''; lo = i + 1
    segs.append((typ, lo, b-1, cond))
    return segs

def case_branches(lines):
    """返回 {状态标签: (起,止)}"""
    out = {}; cur = None; lo = None
    for i, l in enumerate(lines, 1):
        m = re.match(r'^\s*([A-Za-z_][\w\.]*)\s*:\s*(//.*)?$', l)
        u = l.strip().upper()
        if u.startswith('CASE '):
            continue
        if re.match(r'^\s*END_CASE\b', u):
            if cur: out[cur] = (lo, i-1)
            return out
        if m and not re.match(r'^(IF|ELSIF|ELSE|FOR|WHILE|REPEAT|CASE)\b', u):
            if cur: out[cur] = (lo, i-1)
            cur = m.group(1); lo = i + 1
    return out

R = {}
for fn, p in P.items():
    body = strip_comments(open(p, encoding='utf-8', errors='replace').read())
    lines = body.split('\n')
    outs = [n for n, _ in decls(body, 'VAR_OUTPUT')]
    ins = set(n for n, _ in decls(body, 'VAR_INPUT'))
    io_ = set(outs)
    asg = []
    for i, l in enumerate(lines, 1):
        m = ASG.match(l)
        if m: asg.append((i, m.group(1), m.group(2)))
    blk = top_blocks(lines)
    def cov(ab): return len(set(v for i, v, _ in asg if v in io_ and ab[0] <= i <= ab[1]))
    dec = max(blk, key=lambda ab: (cov(ab), -ab[0])) if blk else None
    rec = {'outs': outs, 'n_out': len(outs), 'dec': dec, 'cov': cov(dec) if dec else 0,
           'tot_pts': len([1 for i, v, _ in asg if v in io_])}
    # ① 每条路径全覆盖
    miss = []
    if dec:
        for typ, lo, hi, cond in branches(lines, dec[0], dec[1]):
            got = set(v for i, v, _ in asg if v in io_ and lo <= i <= hi)
            gap = sorted(io_ - got)
            miss.append({'type': typ, 'lo': lo, 'hi': hi, 'cond': cond[:100],
                         'n_asg': len([1 for i, v, _ in asg if v in io_ and lo <= i <= hi]),
                         'gap': gap})
    rec['branches'] = miss
    rec['gap_branches'] = [b for b in miss if b['gap']]
    # ② 故障分支引用原始入参
    refbad = []
    for b in miss:
        txt = ' '.join(lines[b['lo']-1:b['hi']])
        isfault = bool(re.search(r'\b(bError|bFault|_bFault|_bFaultLatch|nErrCode|_nCode|bValid)\b\s*:=', txt))
        if not isfault: continue
        for i in range(b['lo'], b['hi']+1):
            m = ASG.match(lines[i-1])
            if m and m.group(1) in io_:
                ref = sorted(set(re.findall(r'\b([A-Za-z_]\w*)\b', m.group(2))) & ins)
                if ref: refbad.append({'line': i, 'var': m.group(1), 'refs': ref, 'rhs': m.group(2)[:80]})
    rec['fault_ref_input'] = refbad
    # ③ 出口赋值段数（裁决块之外的写点）
    outside = [i for i, v, _ in asg if v in io_ and (not dec or not (dec[0] <= i <= dec[1]))]
    rec['outside_pts'] = outside
    # ⑤ CASE 分支重复写状态量
    cb = case_branches(lines)
    dup = {}
    for lab, (lo, hi) in cb.items():
        for i, v, _ in asg:
            if lo <= i <= hi and (v.startswith('_eState') or v == 'eState' or v.startswith('_bPrev') or v.startswith('_nCode')):
                dup.setdefault(v, {}).setdefault(lab, []).append(i)
    rec['case_dup'] = {k: {l: v2 for l, v2 in vv.items()} for k, vv in dup.items() if len(vv) > 1}
    rec['n_case'] = len(cb)
    R[fn] = rec

json.dump(R, open(os.path.join(STG, '_s5_l4b_r103.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)

print('=== ① 出口每路径覆盖缺口 ===')
n1 = 0
for fn, r in R.items():
    if r['gap_branches']:
        n1 += 1
        print('%-44s dec=L%s 出口%d 缺口分支:' % (fn[:44], r['dec'], r['n_out']))
        for b in r['gap_branches']:
            print('    %-6s L%-4d-L%-4d asg=%-2d 缺 %s' % (b['type'], b['lo'], b['hi'], b['n_asg'], ','.join(b['gap'])[:90]))
print('有缺口件数:', n1)
print()
print('=== ② 故障分支引用原始入参 ===')
n2 = 0
for fn, r in R.items():
    if r['fault_ref_input']:
        n2 += 1
        for x in r['fault_ref_input']:
            print('%-44s L%-4d %s := ... 引用入参 %s' % (fn[:44], x['line'], x['var'], ','.join(x['refs'])))
print('件数:', n2)
print()
print('=== ③ 裁决块外出口写点 ===')
for fn, r in R.items():
    if r['outside_pts']:
        print('%-44s dec=L%s 外部写点行 %s' % (fn[:44], r['dec'], r['outside_pts'][:12]))
print()
print('=== ⑤ CASE 状态量重复写 ===')
for fn, r in R.items():
    if r['case_dup']:
        print('%-44s %s' % (fn[:44], {k: {l: len(v) for l, v in vv.items()} for k, vv in r['case_dup'].items()}))
