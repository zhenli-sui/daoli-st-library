# -*- coding: utf-8 -*-
"""列出池 6/7 中尚未被任何 _r213_s*.py 使用的候选。"""
import glob, io, re, sys
sys.path.insert(0, r"C:\Library\_tools")

import _r213_pool6 as P6
import _r213_pool7 as P7

used = set()
for p in glob.glob(r"C:\Library\_tools\_r213_s*.py"):
    s = io.open(p, encoding="utf-8").read()
    used |= set(re.findall(r'S\(\s*"([A-Za-z0-9_]+)"', s))
    used |= set(re.findall(r'^\s*"([A-Za-z0-9_]+)",\s*PR', s, re.M))

out = []
for mod, tag in ((P6, "P6"), (P7, "P7")):
    left = [sp for sp in mod.SPECS if sp["n"] not in used]
    out.append((tag, left))

for tag, left in out:
    print("== %s 幸存未用 %d" % (tag, len(left)))
    for sp in left:
        print("   %-38s %-12s %s" % (sp["n"], sp["cat"], "/".join(sp["tags"])))
