# -*- coding: utf-8 -*-
"""R94 裁决表生成：合并 L2 结果 + L1 结果 → l2_verdict_R94.json"""
import json, os

LIB = r"C:\Library"
raw = json.load(open(os.path.join(LIB, r"_Staging_Raw\2026-11-25\_raw_l2_R94.json"), encoding="utf-8"))
kiln = json.load(open(os.path.join(LIB, r"_Staging_Raw\2026-11-25\_l1_kiln.json"), encoding="utf-8"))
neg = json.load(open(os.path.join(LIB, r"_Staging_Raw\2026-11-25\_neg_tmp_R94\_neg_result.json"), encoding="utf-8"))

# 清单勘误映射：任务书写的名字 -> 实际文件名
NAME_FIX = {"FC_DL_DewPointSurfaceRisk": "FC_DL_DewPointSurfaceRiskCalc"}

L1_MAJOR = {"FB_DL_CathodeKilnZoneSeq.st": [{
    "code": "R527_TON_CROSS_PHASE", "line": 176,
    "detail": "tonHeat(IN := (ePhase=PREHEAT) OR (ePhase=RAMP)) 的 IN 跨相 OR；注释未用‘累计/cumulative’字样声明为累计看门狗"}]}
L1_MINOR = {"FB_DL_CathodeKilnZoneSeq.st": [{
    "code": "VER_HEADER", "line": 0, "detail": "文件头缺 VERSION: x.y.z"}]}
L1_FALSEPOS = {"FB_DL_CathodeKilnZoneSeq.st": [
    "DECL_UNKNOWN_TYPE E_DL_KilnPhase @67 —— 该 TYPE 在本文 23 行已定义，L1 类型表未收录（假阳性）",
    "DECL_UNKNOWN_TYPE TON @78-81 / R_TRIG @82 / F_TRIG @83 —— IEC 标准件，L1 类型表未收录（假阳性）"]}

items = []
for r in raw["results"]:
    fp = r["file"].replace("\\", "/")
    name = os.path.splitext(os.path.basename(fp))[0]
    name = NAME_FIX.get(name, name)
    it = {"name": name, "file": fp, "verdict": "PASS", "errors": [],
          "l1": "PASS", "l2": "PASS"}
    if not r["pass"]:
        it["verdict"] = "FAIL"
        it["l2"] = "FAIL"
        if name == "FC_DL_WebSagCalc":
            it["errors"] = [
                {"code": "E004", "line": 24, "detail": "rSagMm: Duplicate symbol —— VAR_OUTPUT 已声明"},
                {"code": "E004", "line": 34, "detail": "rSagMm: Duplicate symbol —— VAR 段重复声明"}]
    base = os.path.basename(fp)
    if base in L1_MAJOR:
        it["l1"] = "MAJOR"
        it["debt"] = L1_MAJOR[base]
        it["errors"] = it["errors"] + [{"code": "R527_TON_CROSS_PHASE", "line": 176,
            "detail": "L1 MAJOR：TON 的 IN 跨相 OR 未注释声明为累计看门狗（L2 编译通过，行为无疑义，判挂账本轮修）"}]
        it["l1_minor"] = L1_MINOR.get(base, [])
        it["l1_false_positives"] = L1_FALSEPOS.get(base, [])
    items.append(it)

npass = sum(1 for i in items if i["verdict"] == "PASS")
nfail = sum(1 for i in items if i["verdict"] == "FAIL")
nex = sum(1 for i in items if i["verdict"] == "EXEMPT")

out = {
    "round": "R94", "serial": True, "jobs": 1, "total": len(items),
    "pass": npass, "fail": nfail, "exempt": nex,
    "pass_rate": round(npass / len(items) * 100, 1),
    "tool": {"compiler": "RuSTy plc.exe 1.0.8", "driver": "l2_check.py v1.2",
             "mode": "--check --error-format clang", "interface_stubs": 22},
    "name_corrections": [{"listed_as": "FC_DL_DewPointSurfaceRisk",
                          "actual_file": "DL_Base/FC_DL_DewPointSurfaceRiskCalc.st",
                          "note": "任务清单漏 Calc 后缀，已按实际文件裁决"}],
    "negative_control": {"mutants": len(neg),
                         "applied": sum(1 for x in neg if x.get("applied")),
                         "caught": sum(1 for x in neg if x.get("caught") is True),
                         "baseline_all_pass": all(x.get("baseline_rc") == 0 for x in neg),
                         "cases": neg},
    "type_conflict_audit": {
        "types_checked": ["E_DL_ReStageState", "E_DL_KilnPhase", "E_DL_WebGuideState",
                          "E_DL_HeatTraceState", "E_DL_WebGuideMode", "E_DL_CathodeFadeModel",
                          "E_DL_ConvMode", "E_DL_DewRisk"],
        "result": "NO_CONFLICT",
        "detail": "8 个 TYPE 全库（排除 _archive/_tools/临时副本）各仅 1 处定义，无跨文件 ENUM 重名；INDEX_REGISTRY(2001 组件) 无同名组件。",
        "definitions": {"E_DL_ReStageState": "DL_Process/FB_DL_ReMixerSettlerSeq.st:23",
                        "E_DL_KilnPhase": "DL_Process/FB_DL_CathodeKilnZoneSeq.st",
                        "E_DL_WebGuideState": "DL_Motion/FB_DL_WebGuideEpcSeq.st",
                        "E_DL_HeatTraceState": "DL_Base/FB_DL_HeatTraceCtrlSeq.st",
                        "E_DL_WebGuideMode": "DL_Motion/FC_DL_WebGuideOffsetCalc.st",
                        "E_DL_CathodeFadeModel": "DL_Process/FC_DL_CathodeCapacityFadeCalc.st",
                        "E_DL_ConvMode": "DL_Base/FC_DL_SurfaceConvectionCalc.st",
                        "E_DL_DewRisk": "DL_Base/FC_DL_DewPointSurfaceRiskCalc.st"}},
    "findings": [
        "BLOCK: DL_Motion/FC_DL_WebSagCalc.st 第 24 行 VAR_OUTPUT 与第 34 行 VAR 重复声明 rSagMm（E004），L2 编译中止。",
        "MAJOR/L1: FB_DL_CathodeKilnZoneSeq.st:176 R527 TON 跨相 OR 未在注释声明为累计看门狗；L2 编译通过，判挂账本轮修口径。",
        "L1 盲点: dl_gate.py 未检出 WebSagCalc 的重复声明（L1 PASS / L2 FAIL），L1 缺‘同名重复声明’判据。",
        "L1 判据不一致: 40 件全部缺 VERSION: 头，VER_HEADER 仅对 1 件（KilnZoneSeq）报警，判据未全覆盖。",
        "码位实测更正: 任务书称‘缺 END_VAR 报 E007’，实测为级联 E006+E007（首错 E006）；缺 END_IF/END_CASE 为 E006；缺 END_FUNCTION_BLOCK/缺分号 为 E007；类型转换元数错为 E032。"
    ],
    "verdict": "BLOCK" if nfail else "PASS",
    "blocking": [i["file"] for i in items if i["verdict"] == "FAIL"],
    "items": items,
}

p = os.path.join(LIB, r"_Staging_Raw\2026-11-25\l2_verdict_R94.json")
json.dump(out, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("written", p)
print("total=%d pass=%d fail=%d exempt=%d rate=%.1f%% verdict=%s"
      % (out["total"], npass, nfail, nex, out["pass_rate"], out["verdict"]))
