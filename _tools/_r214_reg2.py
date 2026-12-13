# -*- coding: utf-8 -*-
"""R214 班2 登记单：合并 s5 / s5b / s6 written -> r214_reg2.json。"""
import json

BASE = r"C:\Library\_Staging_Raw\2026-12-14"
OUT = BASE + r"\r214_reg2.json"

recs = []
seen = set()
for tag in ("s5", "s6"):
    d = json.load(open(BASE + "\\r212_%s_written.json" % tag, encoding="utf-8"))
    for it in d:
        n = it["name"]
        if n in seen:
            continue
        seen.add(n)
        mode = it.get("origin") or "scenario-synth"
        recs.append({
            "name": n,
            "sub": it["cat"],
            "type": "FC",
            "tags": it["tags"],
            "complexity": 3,
            "origin": {
                "mode": mode,
                "source": "道莅自研 clean-room 独立实现（R214 四路径·C 虚拟场景/D AUTHOR）",
                "license": "MIT",
                "ref_tag": "R214",
            },
        })
json.dump(recs, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
from collections import Counter
c = Counter(r["origin"]["mode"] for r in recs)
print("reg2 件数", len(recs), "| 分布", dict(c), "->", OUT)
