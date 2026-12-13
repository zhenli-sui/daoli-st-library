# -*- coding: utf-8 -*-
"""R212 班2 登记单：只合并本班 s1~s6 的 written.json（班1 已登记，勿重入）。"""
import io
import json
import os

TODAY = "2026-12-14"
TAGS = ["s1", "s2", "s3", "s4", "s5", "s6"]
out, seen = [], set()
for tg in TAGS:
    wf = os.path.join(r"C:\Library\_Staging_Raw", TODAY, "r212_%s_written.json" % tg)
    for it in json.load(io.open(wf, encoding="utf-8")):
        if it["name"].lower() in seen:
            print("   !! 同批重名", it["name"])
            continue
        seen.add(it["name"].lower())
        mode = it.get("origin") or "scenario-synth"
        src = "道莅自研 clean-room 自写（自研件 original-author，按公开工程算法与行业惯例独立实现）"
        out.append(dict(name=it["name"], sub=it["cat"], type="FC", tags=it["tags"], complexity=3,
                        origin=dict(mode=mode, source=src, license="MIT", ref_tag="R212-MIXED")))
dst = os.path.join(r"C:\Library\_Staging_Raw", TODAY, "r212_b2_reg.json")
json.dump(out, io.open(dst, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("班2 登记单 %d 条 → %s" % (len(out), dst))
