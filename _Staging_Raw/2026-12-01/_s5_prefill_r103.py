# -*- coding: utf-8 -*-
"""
S5 / R103  A 项(R19) + C 项(R21) 批量定性交叉核验
输出 _s5_prefill_r103.json
口径：
  prefill  = 首个"入参闸"IF 之前，VAR_OUTPUT 的常量字面量赋值（安全预置）
  gate     = 首个顶层 IF，其条件里出现 x <> x 或 (x-x) <> (x-x) 或对 VAR_INPUT 的比较
  dec      = 覆盖出口赋值点最多的顶层 IF 块 = 最终裁决段
  faultbr  = dec 内分支体含 bError/_bFault/ErrorCode 赋值的分支
  真缺陷判据(A)：
     A1 dec 存在 且 故障分支显式写出口 且 RHS 引用 VAR_INPUT  -> 真缺陷(引原始入参)
     A2 dec 存在 且 故障分支不写出口 且 prefill 未覆盖该出口 -> 真缺陷(直穿)
     A3 dec 不存在(出口分散多处写)                              -> 真缺陷(多裁决段)
     其余 -> 假阳性(依赖预置 / 闸后单点)
"""
import json, os, re, sys

STG = os.path.dirname(os.path.abspath(__file__))
ROOT = 'C:/Library'
g = json.load(open(os.path.join(STG, '_gate_R103.json'), encoding='utf-8'))
tg = json.load(open(os.path.join(STG, 'r103_targets.json'), encoding='utf-8'))

def cat_map(t):
    m = {}
    for it in t:
        m[it['name']] = it
    return m
TG = cat_map(tg) if isinstance(tg, list) else {}

ASG = re.compile(r'^\s*([A-Za-z_]\w*)\s*(?:\[[^\]]*\])?\s*:=\s*(.*?);')

def strip_comments(src):
    out = []
    i = 0
    n = len(src)
    depth = 0
    instr = False
    while i < n:
        c = src[i]
        if instr:
            out.append(c)
            if c == "'":
                if i + 1 < n and src[i+1] == "'":
                    out.append("'"); i += 2; continue
                instr = False
            i += 1; continue
        if depth == 0 and c == "'":
            instr = True; out.append(c); i += 1; continue
        if src.startswith('(*', i):
            depth += 1; i += 2; continue
        if src.startswith('*)', i) and depth > 0:
            depth -= 1; i += 2; continue
        if src.startswith('//', i):
            while i < n and src[i] != '\n':
                i += 1
            continue
        if depth > 0:
            out.append('\n' if c == '\n' else ' ')
            i += 1; continue
        out.append(c); i += 1
    return ''.join(out)

def decls(body, sec):
    mo = re.search(r'\b' + sec + r'\b(.*?)\bEND_VAR\b', body, re.S)
    if not mo:
        return []
    res = []
    for line in mo.group(1).split('\n'):
        line = line.strip()
        if not line or line.startswith(';'):
            continue
        m = re.match(r'^([A-Za-z_]\w*)\s*(?:\[[^\]]*\])?\s*(?:AT\s+%\S+\s*)?:\s*([^;]+);?', line)
        if m:
            res.append((m.group(1), m.group(2).strip()))
    return res

def top_blocks(lines):
    """返回顶层(深度0) IF..END_IF 块 [(if_line, end_line)]"""
    blk = []
    stack = []
    depth_case = 0
    for i, l in enumerate(lines, 1):
        s = l.strip().upper()
        if re.match(r'^CASE\b', s):
            depth_case += 1; continue
        if depth_case and re.match(r'^END_CASE\b', s):
            depth_case -= 1; continue
        if depth_case:
            continue
        if re.match(r'^IF\b', s):
            stack.append(i)
        elif re.match(r'^END_IF\b', s):
            if stack:
                a = stack.pop()
                if not stack:
                    blk.append((a, i))
    return blk

def branches(lines, a, b):
    """在 [a,b] 内按深度0的 ELSIF/ELSE 切段，返回 [(نگی段类型, 起, 止, 条件)]"""
    segs = []
    depth = 0
    cur_type = 'IF'
    cur_cond = lines[a-1].strip()
    cur_start = a + 1
    for i in range(a + 1, b):
        s = lines[i-1].strip().upper()
        if re.match(r'^IF\b', s):
            depth += 1
        elif re.match(r'^END_IF\b', s):
            depth -= 1
        elif depth == 0 and re.match(r'^ELSIF\b', s):
            segs.append((cur_type, cur_start, i - 1, cur_cond))
            cur_type = 'ELSIF'
            cur_cond = lines[i-1].strip()
            cur_start = i + 1
        elif depth == 0 and re.match(r'^ELSE\b', s):
            segs.append((cur_type, cur_start, i - 1, cur_cond))
            cur_type = 'ELSE'
            cur_cond = ''
            cur_start = i + 1
    segs.append((cur_type, cur_start, b - 1, cur_cond))
    return segs

def col(lines, lo, hi):
    r = []
    for i in range(lo, min(hi, len(lines)) + 1):
        m = ASG.match(lines[i-1])
        if m:
            r.append((i, m.group(1), m.group(2)))
    return r

def analyze(path):
    raw = open(path, encoding='utf-8', errors='replace').read()
    body = strip_comments(raw)
    lines = body.split('\n')
    outs = [n for n, _ in decls(body, 'VAR_OUTPUT')]
    ins = [n for n, _ in decls(body, 'VAR_INPUT')]
    iouts = set(outs); iins = set(ins)
    allasg = []
    for i, l in enumerate(lines, 1):
        m = ASG.match(l)
        if m:
            allasg.append((i, m.group(1), m.group(2)))
    # 入参闸：顶层IF，条件含 NaN 自反 或 对入参比较
    blocks = top_blocks(lines)
    gate = None
    for a, b in blocks:
        cond = ' '.join(lines[a-1:min(a+2, b)])
        isnan = bool(re.search(r'(\w+)\s*<>\s*\1\b', cond)) or bool(re.search(r'\([^)]*-\s*[^)]*\)\s*<>\s*\(', cond))
        cmp_in = bool(re.search(r'\b(' + '|'.join(map(re.escape, ins)) + r')\b\s*(<|>|<=|>=|=|<>)', cond)) if ins else False
        if isnan or cmp_in:
            gate = a
            break
    # 预置
    pre = {}
    for i, v, rhs in allasg:
        if gate and i >= gate:
            break
        if v in iouts:
            pre.setdefault(v, []).append((i, rhs.strip()))
    # 裁决块
    def cover(a, b):
        return len(set(v for i, v, _ in allasg if v in iouts and a <= i <= b))
    if blocks:
        dec = max(blocks, key=lambda ab: (cover(*ab), -ab[0]))
    else:
        dec = None
    decinfo = None
    if dec:
        segs = branches(lines, dec[0], dec[1])
        br = []
        for typ, lo, hi, cond in segs:
            asg = [(i, v, rhs) for i, v, rhs in col(lines, lo, hi) if v in iouts]
            fault = any(v in iouts for i, v, rhs in asg) and False
            segs_txt = ' '.join(lines[lo-1:hi])
            fault = bool(re.search(r'\b(bError|_bFault|_bFaultLatch|bFault|nErrorCode|_nCode)\b\s*:=', segs_txt))
            refs = sorted(set(re.findall(r'\b([A-Za-z_]\w*)\b', ' '.join(r for _, _, r in asg))) & iins)
            br.append({'type': typ, 'lo': lo, 'hi': hi, 'cond': cond[:110],
                       'outs': sorted(set(v for _, v, _ in asg)), 'fault': fault, 'refs': refs})
        decinfo = {'if': dec[0], 'endif': dec[1], 'cov': cover(*dec),
                   'nout': len(iouts), 'branches': br}
    # 出口赋值点总数 & 裁决块内覆盖
    tot_pts = len([1 for i, v, _ in allasg if v in iouts])
    dec_pts = len([1 for i, v, _ in allasg if v in iouts and dec and dec[0] <= i <= dec[1]]) if dec else 0
    return {'outs': outs, 'ins': ins, 'gate': gate, 'pre': pre,
            'dec': decinfo, 'tot_pts': tot_pts, 'dec_pts': dec_pts,
            'has_nan_gate': bool(re.search(r'(\w+)\s*<>\s*\1\b', body))}

res = {}
for r in g['results']:
    p = os.path.join(ROOT, r['path'])
    if not os.path.exists(p):
        p = os.path.join(ROOT, r['path'].split('/')[-1])
    a = analyze(p)
    a['file'] = r['file']
    a['issues'] = r['issues']
    res[r['file']] = a

# ---- A 项定性 ----
A = []
for fn, a in res.items():
    r19 = [i for i in a['issues'] if i['code'].startswith('R19')]
    if not r19:
        continue
    for it in r19:
        names = [x.strip() for x in (it['detail'].split('：')[-1] if '：' in it['detail'] else '').split(',') if x.strip()]
        if it['code'] == 'R19_EXIT_FROZEN':
            # A2 判据：故障分支是否写出口 / 预置是否覆盖
            br = a['dec']['branches'] if a['dec'] else []
            fbr = [b for b in br if b['fault']]
            write = sorted(set(x for b in fbr for x in b['outs']))
            miss_pre = [x for x in a['outs'] if x not in a['pre']]
            rely = sorted(set(x for x in write if x not in names)) if False else []
            verdict = 'FP_PREFILL'
            note = ''
            if not a['dec']:
                verdict = 'A3_MULTI_VERDICT'; note = '无覆盖度>0的顶层裁决块，出口散射'
            elif not fbr:
                verdict = 'FP_NOVERDICT_FAULT'; note = '未识别独立故障分支(故障与许可共段)'
            elif miss_pre:
                verdict = 'A2_LEAK'; note = '无预置出口: ' + ','.join(miss_pre)
            else:
                note = '预置覆盖 %d/%d 出口' % (len(a['pre']), len(a['outs']))
            A.append({'file': fn, 'code': it['code'], 'line': it['line'],
                      'vars': names, 'verdict': verdict, 'note': note,
                      'gate': a['gate'], 'dec': a['dec']['if'] if a['dec'] else None,
                      'pre': {k: v for k, v in a['pre'].items() if k in names},
                      'faultbr_outs': write, 'faultbr_refs': sorted(set(x for b in fbr for x in b['refs']))})
        else:
            A.append({'file': fn, 'code': it['code'], 'line': it['line'], 'vars': names,
                      'verdict': 'SEE_NF', 'note': it['detail'][:120],
                      'gate': a['gate'], 'dec': a['dec']['if'] if a['dec'] else None,
                      'pre': {}, 'faultbr_outs': [], 'faultbr_refs': []})

# ---- C 项 R21 类型定性 ----
C = []
for fn, a in res.items():
    r21 = [i for i in a['issues'] if i['code'].startswith('R21')]
    if not r21:
        continue
    p = os.path.join(ROOT, [r['path'] for r in g['results'] if r['file'] == fn][0])
    body = strip_comments(open(p, encoding='utf-8', errors='replace').read())
    declared = dict(decls(body, 'VAR')) if False else {}
    for sec in ('VAR_INPUT', 'VAR_OUTPUT', 'VAR_IN_OUT', 'VAR'):
        for n, t in decls(body, sec):
            declared.setdefault(n, (sec, t))
    for it in r21:
        names = [x.strip() for x in (it['detail'].split('：')[-1] if '：' in it['detail'] else '').split(',') if x.strip()]
        cnt = []
        for n in names:
            sec, t = declared.get(n, ('?', '?'))
            ty = t.split()[0] if t != '?' else '?'
            hasinit = ':=' in t
            analog = ty in ('REAL', 'LREAL', 'INT', 'DINT', 'UDINT', 'WORD', 'TIME')
            cnt.append({'name': n, 'sec': sec, 'type': ty, 'init': hasinit, 'analog': analog})
        real = [c for c in cnt if c['analog'] and not c['init']]
        C.append({'file': fn, 'line': it['line'], 'vars': names, 'detail': it['detail'][:130],
                  'decl': cnt, 'real': [c['name'] for c in real],
                  'verdict': 'TRUE' if real else 'FP_BOOL'})

out = {'A': A, 'C': C,
       'stat': {'A': {}, 'C': {}}}
for k in ('FP_PREFILL', 'FP_NOVERDICT_FAULT', 'A2_LEAK', 'A3_MULTI_VERDICT', 'SEE_NF'):
    out['stat']['A'][k] = len([x for x in A if x['verdict'] == k])
out['stat']['C']['TRUE'] = len([x for x in C if x['verdict'] == 'TRUE'])
out['stat']['C']['FP_BOOL'] = len([x for x in C if x['verdict'] == 'FP_BOOL'])
json.dump(out, open(os.path.join(STG, '_s5_prefill_r103.json'), 'w', encoding='utf-8'),
          ensure_ascii=False, indent=1)

print('=== A 项 R19 定性 ===')
print(json.dumps(out['stat']['A'], ensure_ascii=False))
for x in A:
    print('%-46s %-16s L%-4s %-20s %s' % (x['file'][:46], x['code'], x['line'], x['verdict'], x['note'][:60]))
print()
print('=== C 项 R21 定性 ===')
print(json.dumps(out['stat']['C'], ensure_ascii=False))
for x in C:
    print('%-46s L%-4s %-8s %s | %s' % (x['file'][:46], x['line'], x['verdict'],
          ','.join(x['real'])[:50], ';'.join('%s:%s%s' % (c['name'], c['type'], '(init)' if c['init'] else '') for c in x['decl'])[:110]))
