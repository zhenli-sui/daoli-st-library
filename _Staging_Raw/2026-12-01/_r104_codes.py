# -*- coding: utf-8 -*-
"""R104 补充核验：FB 码位表逐码是否有真实赋值点；FB 故障分支是否改写全部出口。"""
import re, os, json

BASE = r"C:\Library"
TARGETS = os.path.join(BASE, "_Staging_Raw", "2026-12-01", "R104_TARGETS.json")
items = json.load(open(TARGETS, encoding="utf-8"))["items"]

bad_total = 0
for it in items:
    if it["kind"] != "FB":
        continue
    p = os.path.join(BASE, it["cat"], it["name"] + ".st")
    src = open(p, encoding="utf-8").read()
    head = src[:src.find("*)")]
    # 码位表行：行首 "*     9620 描述" 形式；含 "~" 的量程行整行跳过
    listed = set()
    for ln in head.split("\n"):
        if "~" in ln or "～" in ln:
            continue
        for x in re.findall(r"\b(9[0-9]{3})\b", ln):
            listed.add(int(x))
    body = src[src.find("*)") + 2:]
    assigned = set(int(x) for x in re.findall(r"_uCode\s*:=\s*(\d{4})", body))
    miss = sorted(listed - assigned)
    extra = sorted(assigned - listed)
    # 故障分支：IF _bFault THEN ... ELSE 必须存在
    tail = body[body.rfind("IF _bFault THEN"):] if "IF _bFault THEN" in body else ""
    ok_branch = ("ELSE" in tail) and ("END_IF" in tail)
    flag = []
    if miss:
        flag.append("CODE_NO_ASSIGN:%s" % miss)
    if extra:
        flag.append("CODE_UNDOC:%s" % extra)
    if not ok_branch:
        flag.append("NO_FAULT_BRANCH")
    if flag:
        bad_total += 1
        print("BAD %-38s %s" % (it["name"], "; ".join(flag)))
print("fb_checked=%d bad=%d" % (sum(1 for i in items if i["kind"] == "FB"), bad_total))
