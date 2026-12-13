# -*- coding: utf-8 -*-
"""R213 收尾统计：按 written.json 统计分路径件数与本班桶增量。"""
import glob
import io
import json
import os
import sys

sys.path.insert(0, r"C:\Library\_tools")
import unit_audit as UA

DAY = r"C:\Library\_Staging_Raw\2026-12-14"
groups = [("班1", ["b1s1", "b1s2", "b1s3", "b1s4", "b1s5"]),
          ("班2", ["b2s6", "b2s7", "b2s8", "b2s9"]),
          ("班3", ["b3s10", "b3s11", "b3s12"])]

fn = getattr(UA, "bucket_of", None)
print("bucket_of:", fn)

allb = {}
for gname, tags in groups:
    c = d = n = 0
    bcnt = {}
    for t in tags:
        p = os.path.join(DAY, "r213_%s_written.json" % t)
        if not os.path.exists(p):
            print("  !! missing", p)
            continue
        for x in json.load(io.open(p, encoding="utf-8")):
            n += 1
            if x["origin"] == "scenario-synth":
                c += 1
            else:
                d += 1
            bk = fn(dict(name=os.path.basename(x["path"])[:-3], category=x["cat"],
                         function_tags=x.get("tags", []))) if fn else "?"
            bcnt[bk] = bcnt.get(bk, 0) + 1
            allb[bk] = allb.get(bk, 0) + 1
    print("%s 共 %d 件 ｜ C %d ｜ D %d ｜ 桶 %s" % (gname, n, c, d,
          " ".join("%s+%d" % (k, v) for k, v in sorted(bcnt.items()))))
print("合计 桶增量:", " ".join("%s+%d" % (k, v) for k, v in sorted(allb.items())))
