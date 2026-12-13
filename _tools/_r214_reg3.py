# -*- coding: utf-8 -*-
"""R214 班3 登记单：合并 s10 / s11 / s12 / s13 -> r214_reg3.json。"""
import json
from collections import Counter

BASE = r"C:\Library\_Staging_Raw\2026-12-14"
OUT = BASE + r"\r214_reg3.json"
recs, seen = [], set()
for tag in ("s10", "s11", "s12", "s13"):
    for it in json.load(open(BASE + "\\r212_%s_written.json" % tag, encoding="utf-8")):
        n = it["name"]
        if n in seen:
            continue
        seen.add(n)
        recs.append({
            "name": n, "sub": it["cat"], "type": "FC", "tags": it["tags"], "complexity": 3,
            "origin": {
                "mode": it.get("origin") or "scenario-synth",
                "source": "道莅自研 clean-room 独立实现（R214 四路径·C 虚拟场景/D AUTHOR）",
                "license": "MIT", "ref_tag": "R214",
            },
        })
json.dump(recs, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("reg3 件数", len(recs), "| 分布", dict(Counter(r["origin"]["mode"] for r in recs)))
print("分路径 C", sum(1 for r in recs if r["sub"] in ("DL_Process", "DL_Device")),
      "| D", sum(1 for r in recs if r["sub"] not in ("DL_Process", "DL_Device")))
