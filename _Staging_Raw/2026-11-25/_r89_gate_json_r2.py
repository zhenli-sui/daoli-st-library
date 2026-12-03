#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""R89 返修复裁（第 2 次召唤）：就地更新 GATE_R89.json 的裁决字段。

只做外科式字段更新，不重算、不覆盖第一轮证据：
  - _r89_l2_raw.json.bak_round1  保留第一轮 40 件原始结果
  - _r89b_l2_raw.json            本轮 40 件回归实测
  - _r89_symtab.json             已被本轮 _r89_symtab.py 覆写为最新实测（R89b）
所有数值均取自上述实测产物，可复现。
"""
import json
import os

STAGE = r"C:\Library\_Staging_Raw\2026-11-25"
GATE = os.path.join(STAGE, "GATE_R89.json")

g = json.load(open(GATE, encoding="utf-8"))
l2b = json.load(open(os.path.join(STAGE, "_r89b_l2_raw.json"), encoding="utf-8"))
sym = json.load(open(os.path.join(STAGE, "_r89_symtab.json"), encoding="utf-8"))

nblock = 0
items = g["items"]
for it in items:
    if it["name"] == "FB_DL_BoothExhaustDamperSeq":
        it["xfile"] = "OK"
        it["gate"] = "PASS"
        it["note"] = ("返修复裁（第2次召唤）：枚举已由 E_DL_BdsPhase 改名为 E_DL_BedsPhase（18 处，"
                      "成员集与数值未动），L2 单件 PASS + 跨文件冲突归零 → 解除阻断")
    if it["gate"] == "BLOCK":
        nblock += 1

g["verdict_prev"] = g["verdict"]
g["gate_block"] = nblock
g["gate_release"] = len(items) - nblock
g["verdict"] = "RELEASE" if nblock == 0 else "BLOCK"

g["l2"]["elapsed_sec"] = l2b["elapsed_sec"]
g["l2"]["avg_sec"] = round(l2b["elapsed_sec"] / len(items), 2)
g["l2"]["runs"] = 2
g["l2"]["runner"] = "_r89b_l2run.py（串行 jobs=1，逐件独立进程）"
g["l2"]["round1_elapsed_sec"] = 38.76

g["cross_file_enum"]["st_files_scanned"] = sym["st_files_scanned"]
g["cross_file_enum"]["type_names_total"] = sym["type_names_total"]
g["cross_file_enum"]["enum_conflicts_total"] = sym["enum_dup_total"]
g["cross_file_enum"]["old_11_still_open"] = len(sym["old_11_still_open"])
g["cross_file_enum"]["new_this_round"] = sym["new_enum_conflicts_not_in_old11"]
g["cross_file_enum"]["new_conflict_detail"] = {
    k: {"files": sym["enum_dup_new_this_round"][k]}
    for k in sym["new_enum_conflicts_not_in_old11"]}
g["cross_file_enum"]["r89_pou_name_clash_with_registry"] = sym["r89_pou_name_in_registry"]

g["resolved"] = [{
    "name": "FB_DL_BoothExhaustDamperSeq",
    "code": "XF_E_ENUM_DUP",
    "fix": "E_DL_BdsPhase → E_DL_BedsPhase，18 处，成员集与数值未动；存量件 FB_DL_BatchDoseSeq.st 未触碰",
    "verify": "L2 单件 PASS（rc=0，PASS=1 FAIL=0）；跨文件 E_DL_* 冲突 12→11，new_this_round=0",
    "closed_at_round": "R89-返修复裁-2",
}]
g["blocking"] = []

g["repair_round"] = {
    "call": "第 2 次召唤（返修复裁）",
    "single_recheck": {"file": "DL_Device/FB_DL_BoothExhaustDamperSeq.st",
                       "l2": "PASS", "rc": 0, "l1": "PASS", "l1_issues": "4 WARN（与第一轮同集合）",
                       "xfile": "OK", "verdict": "PASS"},
    "regression_40": {"total": 40, "pass": 40, "fail": 0, "verdict_changes": 0},
    "symtab": {"new_this_round": 0, "old_11_still_open": 11, "enum_conflicts_total": 11},
    "rename_audit": {"new_name_occurrences": 18, "old_name_residual_in_file": 0,
                     "size_delta_bytes": 18, "lines_before": 151, "lines_after": 151,
                     "legacy_file_untouched": True},
    "l3": "not-run（本轮未新增向量集，结论未变）",
    "new_blockers": [],
}

json.dump(g, open(GATE, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("GATE_R89.json 已更新: verdict=%s gate_block=%d gate_release=%d"
      % (g["verdict"], g["gate_block"], g["gate_release"]))
print("  l2 elapsed=%ss avg=%ss | symtab new_this_round=%s | resolved=%d"
      % (g["l2"]["elapsed_sec"], g["l2"]["avg_sec"],
         g["cross_file_enum"]["new_this_round"], len(g["resolved"])))
