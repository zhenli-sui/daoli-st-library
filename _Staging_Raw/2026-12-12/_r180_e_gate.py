# -*- coding: utf-8 -*-
"""班3 逐件闸：读清单 → 逐件 check → 汇总。"""
import io
import os
import sys

sys.path.insert(0, r"C:\Library\_tools")
import _r180_gate as GT

lst = [l.strip() for l in io.open(r"C:\Library\_Staging_Raw\2026-12-12\_e_all.txt",
                                 encoding="utf-8") if l.strip()]
print("清单 %d 件" % len(lst))
bad = []
for i, p in enumerate(lst, 1):
    r = GT.check(p)
    if not r["ok"]:
        bad.append(r)
        print("FAIL %-42s %s" % (os.path.basename(p), r["why"]))
        for e in r["errs"]:
            print("      ", e)
        for l in r["locs"]:
            print("      ", l)
print("== --gate: %d/%d PASS" % (len(lst) - len(bad), len(lst)))
