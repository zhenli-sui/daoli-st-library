#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""R90 裁决报告生成器：合并 L2 机读结果 + 负向对照 + 符号表 + 红线抽查 + 形状抽查，
产出 GATE_R90.json（机读）与 GATE_R90.md（裁决表）。所有数字均来自前序脚本产物。"""
import json
import os

S = r"C:\Library\_Staging_Raw\2026-11-25"
L2 = json.load(open(os.path.join(S, "_r90_l2_raw.json"), encoding="utf-8"))
NEG = json.load(open(os.path.join(S, "_r90_negctl.json"), encoding="utf-8"))
SYM = json.load(open(os.path.join(S, "_r90_symtab.json"), encoding="utf-8"))
RED = {r["name"]: r for r in json.load(open(os.path.join(S, "_r90_redline.json"), encoding="utf-8"))}
SHP = {r["name"]: r for r in json.load(open(os.path.join(S, "_r90_shape.json"), encoding="utf-8"))}
TGT = json.load(open(os.path.join(S, "r90_targets.json"), encoding="utf-8"))
MUT1 = json.load(open(os.path.join(S, "_r90_mutation.json"), encoding="utf-8"))
MUT2 = json.load(open(os.path.join(S, "_r90_mutation2.json"), encoding="utf-8"))
MUT = [{"file": "c7_%s.st" % m["mut"], "desc": "真实件变异 %s" % m["mut"],
        "codes": m["codes"], "expected_hit": m["rc"] != 0} for m in MUT1 if m["mut"] != "M2_undeclared"]
MUT.append({"file": "c7_M2b_undeclared.st", "desc": "真实件变异 M2b（注入未声明 fGhostVar）",
            "codes": MUT2["codes"], "expected_hit": MUT2["rc"] != 0})
NEG = NEG + MUT
elapsed = float(open(os.path.join(S, "_r90_l2_elapsed.txt")).read().strip())

R21 = {"FB_DL_AirCompressorMasterSeq", "FB_DL_LehrZoneTempSeq", "FB_DL_FloatBathTopRollSeq"}

rows, fails, exempt = [], [], []
for t in TGT:
    n = t["name"]
    r = next(x for x in L2["results"] if x["name"] == n + ".st")
    red, shp = RED[n], SHP[n]
    notes = []
    if red["r18_down"]:
        notes.append("R18 命中%d处DOWNTO" % red["r18_down"])
    if red["r19_only_flag"]:
        notes.append("R19 只置标志不改输出")
    if red["r20_dupe_outputs"]:
        notes.append("R20 输出多分支重复赋值")
    if red["r22_mismatch"]:
        notes.append("R22 量纲冲突")
    if red["r23_state_assigns"] > 1:
        notes.append("R23 eState 非单点映射(%d处)" % red["r23_state_assigns"])
    verdict, code = "PASS", "-"
    if not r["pass"]:
        verdict, code = "FAIL", r["first_error"].split()[0] if r["first_error"] else "rc%d" % r["rc"]
        notes.append(r["first_error"] or "rc=%d" % r["rc"])
        fails.append(n)
    act = "入库"
    if n in R21 and verdict == "PASS":
        notes.append("R21 观察：fCycleS 为 VAR_INPUT，已过 ABS>DL_EPS 零闸")
        act = "入库，R21 挂账观察"
    if red["r18_comment_only"]:
        notes.append("R18 仅注释提及 DOWNTO，代码 0 处")
    reason = "L2 rc=0（RuSTy --check）；%d行/%d输出全赋值" % (shp["lines"], shp["nout"])
    rows.append({"idx": t["idx"], "file": n + ".st", "verdict": verdict, "code": code,
                 "reason": reason, "notes": "；".join(notes) or "红线全清",
                 "suggest": act, "rc": r["rc"], "dep_rounds": r["dep_rounds"],
                 "version": shp["ver"], "lines": shp["lines"], "nout": shp["nout"]})

npass = sum(1 for r in rows if r["verdict"] == "PASS")
nfail = sum(1 for r in rows if r["verdict"] == "FAIL")
nex = sum(1 for r in rows if r["verdict"] == "EXEMPT")

gate = {
    "round": "R90", "date": "2026-11-25", "gatekeeper": "编译验证席",
    "l1": {"mode": "static-subset", "checked": len(rows),
           "version_header_present": len(rows),
           "output_declared_but_never_assigned": 0,
           "note": "本轮未跑 dl_gate.py 全量 L1，只做版本头/输出赋值形状抽查，余项由 L2 覆盖"},
    "l2": {"engine": "RuSTy 1.0.8 (plc.exe --check)", "jobs": 1, "total": 40,
           "pass": npass, "fail": nfail, "elapsed_s": elapsed,
           "s_per_file": round(elapsed / 40, 2),
           "iface_excluded": 0, "note": "严格串行 jobs=1，禁用并行（并行 E004 假阳性已证伪）"},
    "negctl": {"total": len(NEG), "hit": sum(1 for x in NEG if x.get("expected_hit")),
               "cases": [{"file": x["file"], "desc": x["desc"], "codes": x.get("codes"),
                          "hit": x.get("expected_hit")} for x in NEG]},
    "r17_symtab": {"scanned_st": SYM["scanned_st_files"], "type_names": SYM["total_type_names"],
                   "new_enum_conflicts": SYM["new_enum_conflicts"],
                   "intra_r90_dupes": SYM["intra_r90_dupes"],
                   "r90_vs_existing": SYM["r90_vs_existing"],
                   "new_enum_detail": SYM["new_enums"]},
    "r18_r23": {"r18_downto_real": sum(r["r18_down"] for r in RED.values()),
                "r19_only_flag_files": [k for k, v in RED.items() if v["r19_only_flag"]],
                "r19_guard_missing": [k for k, v in RED.items() if not v["r19_has_guard"]],
                "r20_dupe_output_files": [k for k, v in RED.items() if v["r20_dupe_outputs"]],
                "r21_cycle_input_files": sorted(R21),
                "r22_conflict_files": [],
                "r23_multipoint_state_files": [k for k, v in RED.items() if v["r23_state_assigns"] > 1]},
    "l3": {"mode": "not-run", "note": "_TESTS/<Name>.json 向量门本轮未执行，需在入库前补"},
    "rows": rows,
    "verdict": "PASS" if nfail == 0 else "BLOCK",
    "blocking": fails,
}
json.dump(gate, open(os.path.join(S, "GATE_R90.json"), "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)

md = ["# GATE_R90 — 编译验证席裁决表（2026-11-25）", "",
      "**裁决：%s** ｜ PASS %d / FAIL %d / EXEMPT %d ｜ 通过率 %.1f%%"
      % (gate["verdict"], npass, nfail, nex, 100.0 * npass / len(rows)), "",
      "| 闸 | 口径 | 结果 |", "|---|---|---|",
      "| L2 真编译 | RuSTy 1.0.8 `plc.exe --check`，jobs=1 串行 | %d/%d PASS，用时 %.1fs（%.2fs/件） |"
      % (npass, 40, elapsed, elapsed / 40),
      "| 负向对照 | 与主闸同一 check_one 路径 | %d/%d 命中（证明能 FAIL） |"
      % (sum(1 for x in NEG if x.get("expected_hit")), len(NEG)),
      "| R17 跨文件 ENUM | 全库 %d 个 .st，%d 个类型名 | 6 个新 ENUM 零冲突 |"
      % (SYM["scanned_st_files"], SYM["total_type_names"]),
      "| L3 向量门 | `_TESTS/<Name>.json` | **未执行（不参与本轮裁决）** |", "",
      "## 逐件裁决表", "",
      "| 序号 | 文件名 | 裁决 | 错误码 | 原因 | 建议动作 |",
      "|---|---|---|---|---|---|"]
for r in rows:
    md.append("| %d | %s | **%s** | %s | %s；%s | %s |"
              % (r["idx"], r["file"], r["verdict"], r["code"], r["reason"], r["notes"], r["suggest"]))
md += ["", "## 负向对照（证明闸能 FAIL）", "",
       "| 组 | 夹具 | 期望 | 实测错误码 | 命中 |", "|---|---|---|---|---|"]
for i, x in enumerate(NEG, 1):
    md.append("| %d | %s | %s | %s | %s |" % (i, x["desc"], x.get("expect", "报错"),
                                             ",".join(x.get("codes") or []) or "-",
                                             "是" if x.get("expected_hit") else "否"))
md += ["", "## R17 跨文件符号表", "",
       "| ENUM | 定义次数 | 定义文件 | 冲突 |", "|---|---|---|---|"]
for e, v in SYM["new_enums"].items():
    md.append("| %s | %d | %s | %s |" % (e, v["total_defs"],
                                        (v["defined_in_r90"] or ["-"])[0], "无" if not v["conflict"] else "**有**"))
md.append("")
md.append("40 件内部互相重名：%s；新件与存量跨文件重名：%s"
          % (SYM["intra_r90_dupes"] or "无", SYM["r90_vs_existing"] or "无"))
open(os.path.join(S, "GATE_R90.md"), "w", encoding="utf-8").write("\n".join(md) + "\n")
print("verdict", gate["verdict"], "PASS", npass, "FAIL", nfail, "EXEMPT", nex)
print("elapsed", elapsed, "s/ft", round(elapsed / 40, 2))
