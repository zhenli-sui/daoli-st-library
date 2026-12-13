# -*- coding: utf-8 -*-
"""R213 登记单（参数化）：python _r212_regN.py <输出名> <标签1> <标签2> ..."""
import io
import json
import os
import sys

TODAY = "2026-12-14"
dst_name = sys.argv[1]
tags = sys.argv[2:]
out, seen = [], set()
for tg in tags:
    wf = os.path.join(r"C:\Library\_Staging_Raw", TODAY, "r213_%s_written.json" % tg)
    for it in json.load(io.open(wf, encoding="utf-8")):
        if it["name"].lower() in seen:
            print("   !! 同批重名", it["name"])
            continue
        seen.add(it["name"].lower())
        mode = it.get("origin") or "scenario-synth"
        src = "道莅自研 clean-room 自写（自研件 original-author，按公开工程算法与行业惯例独立实现）"
        out.append(dict(name=it["name"], sub=it["cat"], type="FC", tags=it["tags"], complexity=3,
                        origin=dict(mode=mode, source=src, license="MIT", ref_tag="R213-MIXED")))
dst = os.path.join(r"C:\Library\_Staging_Raw", TODAY, dst_name)
json.dump(out, io.open(dst, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("登记单 %d 条 → %s" % (len(out), dst))
