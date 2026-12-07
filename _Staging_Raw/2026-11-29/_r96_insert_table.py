# -*- coding: utf-8 -*-
"""把 40 行复裁逐件表插入 GATE_R96.md 的 9.2 与 9.3 之间；同时清理 JSON 里带 markdown 加粗的错误码。"""
import json
import os
import re

STG = r"C:\Library\_Staging_Raw\2026-11-29"
MD = os.path.join(STG, "GATE_R96.md")
JS = os.path.join(STG, "GATE_R96.json")

d = json.load(open(JS, encoding="utf-8"))
rows = d["recheck"]["results"]

lines = ["## 9.2b 复裁逐件表（全 40 件 · L1 / L2 / L3 / 综合）", "",
         "> L2 一律为本次 `--no-cache` 串行实跑结果；L3 = 出口闸 + R19 三集合 + R23 量纲；「关键 7」为首裁 2 FAIL + S5 报 MAJOR 的返修件。",
         "",
         "| # | 组件名 | 类 | L1 | L2 | L3 | 综合 | 错误码 | 一句话定性 | 建议动作 |",
         "|---:|---|---|---|---|---|---|---|---|---|"]
for r in rows:
    note = r["note"].replace("|", "/")
    mark = " ★关键7" if r["key7"] else ""
    lines.append("| %d | %s%s | %s | %s | %s | %s | **%s** | %s | %s | %s |"
                 % (r["no"], r["name"], mark, r["category"].replace("DL_", ""),
                    r["l1"], r["l2"], r["l3"], r["verdict"], r["code"], note, r["action"]))
lines += ["", "**分层小计**：L1 40/40 ｜ L2 40/40 ｜ L3 38/40 ｜ 综合 PASS 38 / FAIL 2 / EXEMPT 0 / 未验证 0", ""]

md = open(MD, encoding="utf-8").read()
anchor = "## 9.3 仍 FAIL 明细（派 S6，不经 S3）"
assert anchor in md, "锚点缺失"
md = md.replace(anchor, "\n".join(lines) + "\n" + anchor, 1)
open(MD, "w", encoding="utf-8", newline="\n").write(md)

# 清理 JSON 码字段
def clean(v):
    return re.sub(r"\*\*(.+?)\*\*", r"\1", v) if isinstance(v, str) else v

for r in rows:
    for k in ("l3", "verdict", "code", "action"):
        r[k] = clean(r[k])
for q in d["final"]["quarantine"]:
    q["code"] = clean(q["code"])
json.dump(d, open(JS, "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=1)
print("inserted 逐件表, cleaned json codes")
print("md lines:", md.count("\n"))
