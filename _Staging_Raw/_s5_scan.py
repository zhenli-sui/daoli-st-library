# -*- coding: utf-8 -*-
"""S5 静态扫查器（只读，不修改任何被审文件）"""
import re, sys, os, json

FILES = sys.argv[1:]

KW = set("""PROGRAM FUNCTION_BLOCK FUNCTION VAR VAR_INPUT VAR_OUTPUT VAR_IN_OUT VAR_TEMP VAR_GLOBAL
END_VAR END_FUNCTION END_FUNCTION_BLOCK END_PROGRAM IF THEN ELSE ELSIF END_IF CASE END_CASE FOR END_FOR
TO BY DO WHILE END_WHILE REPEAT UNTIL TRUE FALSE AND OR NOT XOR MOD RETURN
TON TOF TP R_TRIG F_TRIG CTU CTD CTUD SR RS
REAL LREAL BOOL INT SINT DINT UDINT UINT USINT BYTE WORD DWORD LINT ULINT TIME LTIME STRING WSTRING
ARRAY OF CONSTANT RETAIN PERSISTENT STRUCT END_STRUCT TYPE END_TYPE
ABS SQRT LN LOG EXP EXPT TRUNC ROUND CEIL FLOOR MIN MAX LIMIT SEL MUX SHL SHR ROL ROR
LOWER_BOUND UPPER_BOUND PROPERTY METHOD END_METHOD INTERFACE EXTENDS IMPLEMENTS DOWNTO
""".split())

def strip_comments(t):
    out = []
    i = 0
    n = len(t)
    while i < n:
        if t[i:i+2] == '(*':
            j = t.find('*)', i+2)
            if j < 0:
                j = n
            out.append(re.sub(r'[^\n]', ' ', t[i:j+2]))
            i = j+2
        elif t[i:i+2] == '//':
            j = t.find('\n', i)
            if j < 0: j = n
            out.append(' ' * (j-i))
            i = j
        elif t[i] == "'":
            j = t.find("'", i+1)
            if j < 0: j = n
            out.append(' ' * (j-i+1))
            i = j+1
        else:
            out.append(t[i]); i += 1
    return ''.join(out)

def parse(t):
    """returns decls {name:(type, block, line)}, bodylines, blocks"""
    raw = t.split('\n')
    clean = strip_comments(t).split('\n')
    decls = {}
    inblk = None
    for ln, line in enumerate(clean, 1):
        s = line.strip()
        if not s: continue
        m = re.match(r'^(VAR_INPUT|VAR_OUTPUT|VAR_IN_OUT|VAR_TEMP|VAR_GLOBAL|VAR)\b', s, re.I)
        if m and inblk is None:
            inblk = m.group(1).upper(); continue
        if re.match(r'^END_VAR\b', s, re.I):
            inblk = None; continue
        if inblk:
            m2 = re.match(r'^([A-Za-z_]\w*)\s*(?:,\s*([A-Za-z_]\w*))*\s*:\s*([^;:=]+)', s)
            if m2:
                name = m2.group(1); typ = m2.group(3).strip()
                decls[name] = (typ, inblk, ln)
            continue
    return decls, clean, raw

def scan(path):
    t = open(path, encoding='utf-8', errors='replace').read()
    decls, clean, raw = parse(t)
    name = os.path.basename(path)
    blines = []
    inblk = False
    for ln, line in enumerate(clean, 1):
        s = line.strip()
        if re.match(r'^(VAR_INPUT|VAR_OUTPUT|VAR_IN_OUT|VAR_TEMP|VAR_GLOBAL|VAR)\b', s, re.I):
            inblk = True; continue
        if re.match(r'^END_VAR\b', s, re.I):
            inblk = False; continue
        if not inblk and s:
            blines.append((ln, s))
    body = '\n'.join(s for _, s in blines)

    res = {'file': name}

    # --- A. 未声明标识符 ---
    used = set()
    for ln, s in blines:
        for m in re.finditer(r'[A-Za-z_]\w*', s):
            w = m.group(0)
            if w in KW: continue
            if w.startswith('16#'): continue
            used.add(w)
    declared = set(decls)
    pou = set(re.findall(r'^(?:FUNCTION_BLOCK|FUNCTION)\s+(\w+)', t, re.M))
    builtin = set()
    undecl = []
    for w in sorted(used):
        if w in declared or w in pou: continue
        if re.match(r'^(REAL|LREAL|BOOL|INT|DINT|UDINT|UINT|TIME)_TO_', w): continue
        if re.match(r'^(ABS|SQRT|LN|LOG|EXP|EXPT|TRUNC|ROUND|MIN|MAX|LIMIT|SEL|SHL|SHR|MOD)$', w): continue
        undecl.append(w)
    res['undecl'] = undecl

    # --- B. 输出赋值统计 ---
    outs0 = [(n, ty) for n, (ty, b, l) in decls.items() if b == 'VAR_OUTPUT']
    outinfo = []
    for n, ty in outs0:
        lines = [ln for ln, s in blines if re.search(r'(?<![\w.])' + re.escape(n) + r'\s*:=', s)]
        outinfo.append((n, ty, lines))
    res['outs'] = outinfo
    ins = [(n, ty, l) for n, (ty, b, l) in decls.items() if b == 'VAR_INPUT']
    res['ins'] = ins

    # --- C. R19 闸覆盖：REAL/LREAL 入参是否出现在 (x = x) 形态 ---
    gate_miss = []
    for n, ty, l in ins:
        if ty.upper().startswith(('REAL', 'LREAL')):
            pat = re.escape(n) + r'\s*=\s*' + re.escape(n)
            if not re.search(pat, body):
                gate_miss.append((n, ty, l))
    res['gate_miss'] = gate_miss

    # --- D. 禁用项 ---
    ban = {}
    for tok, pat in [('PROPERTY', r'\bPROPERTY\b'), ('DOWNTO', r'\bDOWNTO\b'),
                     ('LOWER_BOUND', r'\bLOWER_BOUND\b'), ('UPPER_BOUND', r'\bUPPER_BOUND\b'),
                     ('GVL', r'\bGVL\b'), ('%I%Q%M', r'%[IQM]'),
                     ('SHL_literal', r'\bSH[LR]\s*\(\s*\d'), ('同上', r'同上|同前|见上|ditto|idem'),
                     ('TRUNC', r'\bTRUNC\s*\('), ('AS_cast', r'\bAS\s+(REAL|LREAL|INT|DINT)\b')]:
        hits = [ln for ln, s in blines if re.search(pat, s)]
        if hits: ban[tok] = hits
    res['ban'] = ban

    # --- E. CASE ELSE / 结构 ---
    res['case_no_else'] = []
    depth = 0
    for ln, s in blines:
        if re.search(r'\bCASE\b.*\bOF\b', s): depth += 1; res.setdefault('case_lines', []).append(ln)
    # 配平
    def cnt(p): return len(re.findall(p, body, re.M))
    res['balance'] = {
        'IF/END_IF': (cnt(r'\bIF\b(?!\s*\()'), cnt(r'\bEND_IF\b')),
        'FOR/END_FOR': (cnt(r'\bFOR\b'), cnt(r'\bEND_FOR\b')),
        'WHILE/END_WHILE': (cnt(r'\bWHILE\b'), cnt(r'\bEND_WHILE\b')),
        'REPEAT/UNTIL': (cnt(r'\bREPEAT\b'), cnt(r'\bUNTIL\b')),
        'CASE/END_CASE': (cnt(r'\bCASE\b'), cnt(r'\bEND_CASE\b')),
    }
    res['else_cnt'] = cnt(r'\bELSE\b')
    res['case_cnt'] = cnt(r'\bCASE\b')

    # --- F. 定时器/沿在分支内 ---
    tmr = []
    for ln, s in blines:
        if re.match(r'^(TON|TOF|TP|R_TRIG|F_TRIG|CTU|CTD)\b', s):
            tmr.append((ln, s))
    res['tmr_direct'] = tmr
    res['tmr_all'] = [ln for ln, s in blines if re.search(r'\b(TON|TOF|TP|R_TRIG|F_TRIG)\b', s)]

    # --- G. VAR 声明行缺分号 ---
    nosemi = []
    for ln, s in blines:
        pass
    inblk = False
    for ln, line in enumerate(raw, 1):
        cl = clean[ln-1] if ln-1 < len(clean) else ''
        s = cl.strip()
        if re.match(r'^(VAR_INPUT|VAR_OUTPUT|VAR_IN_OUT|VAR_TEMP|VAR)\b', s, re.I):
            inblk = True; continue
        if re.match(r'^END_VAR\b', s, re.I):
            inblk = False; continue
        if inblk and s and not s.endswith(';'):
            nosemi.append(ln)
    res['nosemi'] = nosemi

    # --- H. 出口注释双语 ---
    nocomment = []
    for ln, line in enumerate(raw, 1):
        cl = clean[ln-1] if ln-1 < len(clean) else ''
        if re.search(r'//', line) is None and re.match(r'^\s*[A-Za-z_]\w*\s*:', cl):
            if any(nm in cl for nm, ty, _l in ins):
                nocomment.append(ln)
    res['io_nocomment'] = nocomment

    # --- I. 非有限闸形态 ---
    res['fin_gate_lines'] = [ln for ln, s in blines if re.search(r'=\s*\w+\s*\)\s*AND\s*\(\(\w+\s*-\s*\w+\)\s*=\s*0', s)]
    res['wrong_fin'] = [ln for ln, s in blines if re.search(r'\bABS\s*\(\s*\w+\s*\)\s*>=?\s*1\.[0-9]+E', s)]
    return res

for f in FILES:
    r = scan(f)
    print('='*90)
    print('FILE:', r['file'])
    print('UNDECL:', r['undecl'])
    print('GATE_MISS(REAL IN 未见 (x=x)):', [(n, ty) for n, ty, l in r['gate_miss']])
    print('OUTS:', [(n, len(ls), ls[:1] + ls[-1:]) for n, ty, ls in r['outs']])
    print('BAN:', r['ban'])
    print('BAL:', r['balance'], 'CASE=', r['case_cnt'], 'ELSE=', r['else_cnt'])
    print('TMR_all:', r['tmr_all'], 'TMR_direct:', r['tmr_direct'])
    print('NOSEMI:', r['nosemi'], 'IO_NOCOMMENT:', r['io_nocomment'])
    print('FIN_GATE_lines:', len(r['fin_gate_lines']), 'WRONG_FIN:', r['wrong_fin'])
