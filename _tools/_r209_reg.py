# -*- coding: utf-8 -*-
"""R209 登记单生成：written.json → dl_register 可吃的 list.json（origin 写真实 mode）。"""
import io
import json
import os
import sys

TODAY = "2026-12-14"
tag = sys.argv[1]
wf = os.path.join(r"C:\Library\_Staging_Raw", TODAY, "r209_%s_written.json" % tag)
items = json.load(io.open(wf, encoding="utf-8"))
out = []
for it in items:
    mode = it.get("origin") or "scenario-synth"
    if mode == "original-author":
        src = "道莅自研 clean-room 自写（自研件 original-author，按公开工程算法与行业惯例独立实现）"
    else:
        src = "道莅自研 clean-room 自写（虚拟场景生成 scenario-synth，设备与工况自设）"
    out.append(dict(name=it["name"], sub=it["cat"], type="FC", tags=it["tags"],
                    complexity=3,
                    origin=dict(mode=mode, source=src, license="MIT", ref_tag="R209-MIXED")))
dst = os.path.join(r"C:\Library\_Staging_Raw", TODAY, "r209_%s_reg.json" % tag)
json.dump(out, io.open(dst, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("登记单 %d 条 → %s" % (len(out), dst))
