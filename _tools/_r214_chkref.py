# -*- coding: utf-8 -*-
"""检查 sec / aux 是否只引用输入量（否则 r205 回代必 NameError）。"""
import importlib
import re
import sys

sys.path.insert(0, r"C:\Library\_tools")
mod = importlib.import_module(sys.argv[1])
bad = 0
for it in mod.ITEMS:
    ins = set(x[0] for x in it["ins"])
    txt = str(it["sec"])
    for a in it["aux"] or []:
        txt += "|" + str(a[1])
    extra = set(re.findall(r"\b(r[A-Za-z]\w*)\b", txt)) - ins
    if extra:
        bad += 1
        print("  !! %-38s 引用非输入量 %s" % (it["n"], sorted(extra)))
print("检查 %d 件｜越界 %d" % (len(mod.ITEMS), bad))
