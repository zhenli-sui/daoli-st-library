# -*- coding: utf-8 -*-
"""R212 登记单生成：把 8 个 written.json 合成一张 dl_register 可吃的 list.json。"""
import glob
import io
import json
import os

TODAY = "2026-12-14"
out = []
seen = set()
for wf in sorted(glob.glob(os.path.join(r"C:\Library\_Staging_Raw", TODAY, "r212_*_written.json"))):
    for it in json.load(io.open(wf, encoding="utf-8")):
        if it["name"].lower() in seen:
            continue
        seen.add(it["name"].lower())
        mode = it.get("origin") or "scenario-synth"
        if mode == "original-author":
            src = "道莅自研 clean-room 自写（自研件 original-author，按公开工程算法与行业惯例独立实现）"
        else:
            src = "道莅自研 clean-room 自写（虚拟场景生成 scenario-synth，设备与工况自设）"
        out.append(dict(name=it["name"], sub=it["cat"], type="FC", tags=it["tags"], complexity=3,
                        origin=dict(mode=mode, source=src, license="MIT", ref_tag="R212-MIXED")))
dst = os.path.join(r"C:\Library\_Staging_Raw", TODAY, "r212_all_reg.json")
json.dump(out, io.open(dst, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
nc = sum(1 for x in out if x["origin"]["mode"] == "scenario-synth")
print("登记单 %d 条（C %d / D %d）→ %s" % (len(out), nc, len(out) - nc, dst))
