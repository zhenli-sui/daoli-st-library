# -*- coding: utf-8 -*-
"""R214 本轮三班分桶增量：用 unit_audit.bucket_of 对登记单逐件归桶。"""
import json
import sys
from collections import Counter

sys.path.insert(0, r"C:\Library\_tools")
import unit_audit as UA

BASE = r"C:\Library\_Staging_Raw\2026-12-14"
tot = Counter()
for tag, f in (("班1", "r214_reg.json"), ("班2", "r214_reg2.json"), ("班3", "r214_reg3.json")):
    recs = json.load(open(BASE + "\\" + f, encoding="utf-8"))
    c = Counter()
    for r in recs:
        c[UA.bucket_of({"category": r["sub"], "name": r["name"], "function_tags": r["tags"]})] += 1
    tot.update(c)
    print(tag, len(recs), "｜", " ".join("%s+%d" % (k, v) for k, v in sorted(c.items())))
print("合计", sum(tot.values()), "｜", " ".join("%s+%d" % (k, v) for k, v in sorted(tot.items())))
