# -*- coding: utf-8 -*-
"""R212 探针：对指定池做三层撞名比对，打印命中与幸存。"""
import importlib
import sys

sys.path.insert(0, r"C:\Library\_tools")
import _r180_gate as GT

mod = importlib.import_module(sys.argv[1])
ok = []
for s in mod.SPECS:
    bad = GT.collide([s])
    if bad:
        print("  x %-40s %s" % (s["n"], " ; ".join(bad[0][1])[:110]))
    else:
        ok.append(s["n"])
print("候选 %d ｜ 命中 %d ｜ 幸存 %d" % (len(mod.SPECS), len(mod.SPECS) - len(ok), len(ok)))
for i in range(0, len(ok), 6):
    print("   ", " ".join(ok[i:i + 6]))
