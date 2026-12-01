# -*- coding: utf-8 -*-
"""对剩余 EXIT_FROZEN 件，直接打印最终裁决 IF/ELSE 块（含故障侧赋值）。"""
import os, re, sys

LIB = r"C:\Library"
FILES = [
    ("DL_Algo", "FC_DL_AsphaltMixTempWindowCalc"),
    ("DL_Process", "FC_DL_AsuCooldownRateCalc"),
    ("DL_Process", "FC_DL_AsuExpanderIsentropicCalc"),
    ("DL_Process", "FC_DL_AsuO2PurityCalc"),
    ("DL_Process", "FC_DL_AsuTraceImpurityCalc"),
]
for cat, nm in FILES:
    p = os.path.join(LIB, cat, nm + ".st")
    L = open(p, encoding="utf-8", errors="replace").read().split("\n")
    print("=" * 100)
    print("%s/%s.st" % (cat, nm))
    # 找最后一个顶层 IF 块
    last = None
    for k, ln in enumerate(L, 1):
        if re.match(r"^IF\b", ln.strip()) and not ln.startswith((" ", "\t")):
            last = k
    if last is None:
        print("  未找到顶层 IF")
        continue
    depth = 0
    for k in range(last, len(L) + 1):
        s = re.sub(r"//.*$", "", L[k - 1])
        print("  L%-4d %s" % (k, L[k - 1].rstrip()[:118]))
        depth += len(re.findall(r"\bIF\b", s)) - len(re.findall(r"\bEND_IF\b", s))
        if depth <= 0:
            break
    # 段1 预置
    print("  --- 段1 预置（出口赋值）---")
    for k, ln in enumerate(L, 1):
        s = re.sub(r"//.*$", "", ln)
        if re.match(r"^\s*[A-Za-z_]\w*\s*:=\s*[-0-9.]+\s*;", s) and k < last:
            if re.search(r"f[A-Z]\w+", s):
                print("  L%-4d %s" % (k, ln.strip()[:100]))
