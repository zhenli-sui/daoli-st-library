# -*- coding: utf-8 -*-
import re, os
FILES = """FB_DL_MethanolCatReductionSeq FB_DL_MethanolCrudeFlashSeq FB_DL_MethanolPurgeSeq FB_DL_MethanolRectifierSeq
FB_DL_MethanolSynGasCompressSeq FB_DL_MethanolSynthesisLoopSeq FC_DL_MethanolEquilConvCalc FC_DL_MethanolRecycleRatioCalc
FC_DL_MethanolRefluxRatioCalc FC_DL_MethanolYieldCalc FB_DL_RareEarthMixerSettlerSeq FB_DL_RareEarthOrganicRegenSeq
FB_DL_RareEarthSaponifSeq FB_DL_RareEarthStripSeq FB_DL_RareEarthSxTrainSupervisorSeq FB_DL_RareEarthWashSeq
FC_DL_RareEarthDistributionCalc FC_DL_RareEarthPhaseRatioCalc FC_DL_RareEarthSepFactorCalc FC_DL_RareEarthStageEfficiencyCalc""".split()

KW = set("""VAR VAR_INPUT VAR_OUTPUT VAR_TEMP VAR_IN_OUT END_VAR IF THEN ELSE ELSIF END_IF CASE OF END_CASE FOR TO DO END_FOR
WHILE END_WHILE REPEAT UNTIL TRUE FALSE AND OR NOT MOD RETURN FUNCTION_BLOCK FUNCTION REAL LREAL BOOL INT DINT UDINT UINT SINT USINT
DWORD WORD BYTE TIME STRING TON TOF TP R_TRIG F_TRIG CTU CTD""".split())

def strip(t):
    out = []; i = 0; n = len(t)
    while i < n:
        if t[i:i+2] == '(*':
            j = t.find('*)', i+2); j = n if j < 0 else j
            out.append(re.sub(r'[^\n]', ' ', t[i:j+2])); i = j+2
        elif t[i:i+2] == '//':
            j = t.find('\n', i); j = n if j < 0 else j
            out.append(' ' * (j-i)); i = j
        else:
            out.append(t[i]); i += 1
    return ''.join(out)

BASE = r"C:\Library\DL_Process"
for f in FILES:
    t = open(os.path.join(BASE, f + '.st'), encoding='utf-8').read()
    clean = strip(t)
    decl = {}
    blk = None
    for ln, l in enumerate(clean.split('\n'), 1):
        s = l.strip()
        if re.match(r'^(VAR_INPUT|VAR_OUTPUT|VAR_TEMP|VAR_IN_OUT|VAR)\b', s) and blk is None:
            blk = s.split()[0]; continue
        if re.match(r'^END_VAR', s):
            blk = None; continue
        if blk:
            m = re.match(r'^([A-Za-z_]\w*)\s*:', s)
            if m:
                decl[m.group(1)] = (blk, ln)
    body = []; blk = None
    for ln, l in enumerate(clean.split('\n'), 1):
        s = l.strip()
        if re.match(r'^(VAR_INPUT|VAR_OUTPUT|VAR_TEMP|VAR_IN_OUT|VAR)\b', s):
            blk = 1; continue
        if re.match(r'^END_VAR', s):
            blk = None; continue
        if not blk and s:
            body.append((ln, s))
    pou = set(re.findall(r'^(?:FUNCTION_BLOCK|FUNCTION)\s+(\w+)', t, re.M))
    first = {}
    for ln, s in body:
        s2 = re.sub(r'16#[0-9A-Fa-f_]+', 'HEX', s)
        s2 = re.sub(r'T#[0-9A-Za-z_]+\b', 'TIM', s2)
        for m in re.finditer(r'[A-Za-z_]\w*', s2):
            w = m.group(0)
            if w in KW or w in decl or w in pou or w in ('HEX', 'TIM'):
                continue
            if re.match(r'^(REAL|LREAL|BOOL|INT|DINT|UDINT|UINT|TIME|DWORD)_TO_', w):
                continue
            if re.match(r'^(ABS|SQRT|LN|LOG|EXP|EXPT|TRUNC|ROUND|MIN|MAX|LIMIT|SEL)$', w):
                continue
            first.setdefault(w, ln)
    print('##', f)
    print('   UNDECL:', dict(sorted(first.items(), key=lambda x: x[1])))
    for name, (b, ln) in sorted(decl.items(), key=lambda x: x[1][1]):
        if b != 'VAR_OUTPUT':
            continue
        assigns = [(l, s) for l, s in body if re.search(r'(?<![\w.])' + re.escape(name) + r'\s*:=', s)]
        srcs = []
        for l, s in assigns:
            m = re.search(re.escape(name) + r'\s*:=\s*([A-Za-z_]\w*)', s)
            if m:
                srcs.append(m.group(1))
        src = srcs[-1] if srcs else None
        alive = ''
        if src and src in decl:
            wr = [l for l, s in body
                  if re.search(r'(?<![\w.])' + re.escape(src) + r'\s*:=', s)
                  and not re.search(re.escape(src) + r'\s*:=\s*(0\.0|FALSE|T#0S|0|16#0000_0000);', s)]
            alive = 'DEAD(仅清零)' if not wr else 'live@' + ','.join(str(x) for x in wr[:3])
        flag = '   <<< 出口恒零' if alive == 'DEAD(仅清零)' else ''
        print('   OUT %-20s decl L%-4s 赋值%-2d 源=%-18s %s%s' % (name, ln, len(assigns), src, alive, flag))
