# -*- coding: utf-8 -*-
"""R178 三方对账：registry 条目 / 唯一 file_path / 磁盘实际 .st。"""
import io, json, os
from collections import Counter

LIB = r"C:\Library"
d = json.load(io.open(os.path.join(LIB, "INDEX_REGISTRY.json"), encoding="utf-8"))
comps = [c for c in d["components"] if isinstance(c, dict)]
paths = set(c["file_path"] for c in comps)
disk = []
for dd in os.listdir(LIB):
    p = os.path.join(LIB, dd)
    if dd.startswith("DL_") and os.path.isdir(p):
        for f in os.listdir(p):
            if f.endswith(".st"):
                disk.append(os.path.join(p, f))
names = Counter(c["name"] for c in comps)
dups = [(k, v) for k, v in names.items() if v > 1]
unreg = [x for x in disk if x not in paths]
missing = [x for x in paths if not os.path.exists(x)]

print("registry 条目      :", len(comps))
print("唯一 file_path     :", len(paths))
print("磁盘 .st           :", len(disk))
print("registry 内重名    :", len(dups), dups[:5])
print("磁盘未登记         :", len(unreg))
print("登记但文件缺失     :", len(missing))
print("R178 本轮贡献未登记:", len([x for x in unreg if "SodaAsh" in x or "H2Station" in x or "Forging" in x or "Laser" in x or "J1939" in x]))
