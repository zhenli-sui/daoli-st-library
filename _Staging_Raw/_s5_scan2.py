# -*- coding: utf-8 -*-
"""S5 静态扫查器 v2（只读）"""
import re, sys, os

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
    out, i, n = [], 0, len(t)
    while i < n:
        if t[i:i+2] == '(*':
            j = t.find('*)', i+2); j = n if j < 0 else j
            out.append(re.sub(r'[^\n]', ' ', t[i:j+2])); i = j+2
        elif t[i:i+2] == '//':
            j = t.find('\n', i); j = n if j < 0 else j
            out.append(' ' * (j-i)); i = j
        elif t[i] == "'":
            j = t.find("'", i+1); j = n if j < 0 else j
            out.append(' ' * (j-i+1)); i = j+1
        else:
            out.append(t[i]); i += 1
    return ''.join(out)

CJK = re.compile(r'[\u4e00-\u9fff]')

def scan(path):
    t = open(path, encoding='utf-8', errors='replace').read()
    raw = t.split('\n')
    clean = strip_comments(t).split('\n')
    name = os.path.basename(path)

    decls, blk = {}, None
    for ln, line in enumerate(clean, 1):
        s = line.strip()
        if not s: continue
        m = re.match(r'^(VAR_INPUT|VAR_OUTPUT|VAR_IN_OUT|VAR_TEMP|VAR_GLOBAL|VAR)\b', s, re.I)
        if m and blk is None:
            blk = m.group(1).upper(); continue
        if re.match(r'^END_VAR\b', s, re.I):
            blk = None; continue
        if blk:
            m2 = re.match(r'^([A-Za-z_]\w*)\s*:\s*([^;:=]+)', s)
            if m2: decls[m2.group(1)] = (m2.group(2).strip(), blk, ln)
    blines, blk = [], False
    for ln, line in enumerate(clean, 1):
        s = line.strip()
        if re.match(r'^(VAR_INPUT|VAR_OUTPUT|VAR_IN_OUT|VAR_TEMP|VAR_GLOBAL|VAR)\b', s, re.I):
            blk = True; continue
        if re.match(r'^END_VAR\b', s, re.I):
            blk = False; continue
        if not blk and s: blines.append((ln, s))
    body = '\n'.join(s for _, s in blines)

    res = {'file': name, 'nlines': len(raw)}

    io = [(n, ty, l) for n, (ty, b, l) in decls.items() if b in ('VAR_INPUT', 'VAR_OUTPUT')]
    bad_cmt = []
    for n, ty, l in io:
        line = raw[l-1]
        tail = line.split('//', 1)[1] if '//' in line else ''
        has_en = re.search(r'[A-Za-z]{3,}', tail)
        if '//' not in line or not CJK.search(line) or not has_en:
            bad_cmt.append((l, n))
    res['io_bad_comment'] = bad_cmt
    res['var_nocomment'] = [(l, n) for n, (ty, b, l) in decls.items() if b in ('VAR', 'VAR_TEMP') and '//' not in raw[l-1]]

    used = set()
    for ln, s in blines:
        for m in re.finditer(r'[A-Za-z_]\w*', s): used.add(m.group(0))
    pou = set(re.findall(r'^(?:FUNCTION_BLOCK|FUNCTION)\s+(\w+)', t, re.M))
    undecl = []
    for w in sorted(used):
        if w in KW or w in decls or w in pou: continue
        if re.match(r'^(REAL|LREAL|BOOL|INT|DINT|UDINT|UINT|TIME|DWORD|WORD)_TO_', w): continue
        undecl.append(w)
    res['undecl'] = undecl

    outs = [(n, ty, [ln for ln, s in blines if re.search(r'(?<![\w.])' + re.escape(n) + r'\s*:=', s)])
            for n, (ty, b, l) in decls.items() if b == 'VAR_OUTPUT']
    res['outs'] = outs
    res['n_in'] = len([1 for n, (ty, b, l) in decls.items() if b == 'VAR_INPUT'])
    res['n_out'] = len(outs)
    hm = re.search(r'入参\s*(\d+)\s*个\s*.*?出参\s*(\d+)\s*个', t)
    res['hdr_io'] = (int(hm.group(1)), int(hm.group(2))) if hm else None

    divs = [(ln, s) for ln, s in blines if re.search(r'/', s)]
    res['divs'] = divs

    ban = {}
    for tok, pat in [('PROPERTY', r'\bPROPERTY\b'), ('DOWNTO', r'\bDOWNTO\b'),
                     ('LOWER_BOUND', r'\bLOWER_BOUND\b'), ('UPPER_BOUND', r'\bUPPER_BOUND\b'),
                     ('GVL', r'\bGVL\b'), ('PHYS_ADDR', r'%[IQM]'),
                     ('SHL_literal', r'\bSH[LR]\s*\(\s*\d'), ('DUITTO', r'同上|同前|见上|ditto|idem'),
                     ('TRUNC', r'\bTRUNC\s*\('), ('AS_cast', r'\bAS\s+(REAL|LREAL|INT|DINT)\b'),
                     ('FULLWIDTH_PAREN', r'[（）]'), ('CONTINUE_EXIT', r'\bCONTINUE\b|\bEXIT\b')]:
        hits = [ln for ln, s in blines if re.search(pat, s)]
        if hits: ban[tok] = hits
    res['ban'] = ban

    b2 = re.sub(r'\bEND_IF\b', '', body)
    res['bal'] = {'IF': len(re.findall(r'\bIF\b', b2)), 'END_IF': len(re.findall(r'\bEND_IF\b', body)),
                  'CASE': len(re.findall(r'\bCASE\b', body)), 'END_CASE': len(re.findall(r'\bEND_CASE\b', body)),
                  'ELSE': len(re.findall(r'\bELSE\b', body)),
                  'FOR': len(re.findall(r'\bFOR\b', body)), 'END_FOR': len(re.findall(r'\bEND_FOR\b', body)),
                  'WHILE': len(re.findall(r'\bWHILE\b', body)), 'END_WHILE': len(re.findall(r'\bEND_WHILE\b', body))}

    depth, tmrhits = 0, []
    for ln, s in blines:
        if re.match(r'^END_(IF|CASE)\b', s): depth -= 1
        if re.search(r'\b(TON|TOF|TP|R_TRIG|F_TRIG|CTU)\b', s):
            tmrhits.append((ln, depth, s[:70]))
        if re.search(r'\bIF\b.*\bTHEN\b', s) or re.match(r'^ELSE\b', s) or re.search(r'\bCASE\b.*\bOF\b', s):
            depth += 1
    res['tmr'] = tmrhits
    res['returns'] = [ln for ln, s in blines if re.match(r'^RETURN\b', s)]
    return res

for f in sys.argv[1:]:
    r = scan(f)
    print('=' * 96)
    print('FILE %-42s lines=%d in=%d out=%d hdr=%s' % (r['file'], r['nlines'], r['n_in'], r['n_out'], r['hdr_io']))
    print(' UNDECL     :', r['undecl'])
    print(' OUT_assign :', [(n, len(ls)) for n, ty, ls in r['outs']])
    print(' IO_cmt_bad :', r['io_bad_comment'])
    print(' VAR_nocmt  :', r['var_nocomment'])
    print(' BAN        :', r['ban'])
    print(' BAL        :', r['bal'])
    print(' TMR        :', r['tmr'])
    print(' RETURN     :', r['returns'])
    print(' DIV n      :', len(r['divs']))
