# -*- coding: utf-8 -*-
"""R104：码位表与实现一致性修整。
规则：只保留「主体内确有 _uCode := NNNN 赋值点」的码位行；无赋值点的行整行删除，
      使码位表 = 实际实现的码位集合（消除占位行与名义超时行）。"""
import re, os, json

BASE = r"C:\Library"
TARGETS = os.path.join(BASE, "_Staging_Raw", "2026-12-01", "R104_TARGETS.json")
items = json.load(open(TARGETS, encoding="utf-8"))["items"]

row_re = re.compile(r"^\s*\*\s+(9\d{3})\s")
changed = []

for it in items:
    if it["kind"] != "FB":
        continue
    p = os.path.join(BASE, it["cat"], it["name"] + ".st")
    src = open(p, encoding="utf-8").read()
    idx = src.find("*)")
    head, body = src[:idx], src[idx:]
    assigned = set(re.findall(r"_uCode\s*:=\s*(\d{4})", body))

    out, dropped = [], []
    for ln in head.split("\n"):
        m = row_re.match(ln)
        if m and m.group(1) not in assigned:
            dropped.append(m.group(1))
            continue
        out.append(ln)
    if dropped:
        open(p, "w", encoding="utf-8", newline="\n").write("\n".join(out) + body)
        changed.append((it["name"], dropped))

for n, d in changed:
    print("PRUNED %-38s %s" % (n, ",".join(d)))
print("pruned_files=%d pruned_rows=%d" % (len(changed), sum(len(d) for _, d in changed)))
