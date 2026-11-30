# -*- coding: utf-8 -*-
"""为 GATE_R95.json 追加 recheck 数组与 final 统计（保留首裁内容不动）。"""
import json, io, os

LIB = r"C:\Library"
P = os.path.join(LIB, "_Staging_Raw", "2026-11-25", "GATE_R95.json")
d = json.load(io.open(P, encoding="utf-8"))
l1 = json.load(io.open(os.path.join(LIB, "_Staging_Raw", "2026-11-25", "_r95rc_l1.json"), encoding="utf-8"))
inf = json.load(io.open(os.path.join(LIB, "_Staging_Raw", "2026-11-25", "_r95rc_inf.json"), encoding="utf-8"))
l1map = {r["name"]: r for r in l1["results"]}
infmap = {r["name"]: r for r in inf["files"]}

CHG = {
 "FC_DL_ArcCenterOffsetCalc": "Inf 双判补齐（5 入参 L41-45）+ 出口双判（L69-72）",
 "FC_DL_CornerRoundingRadiusCalc": "fJerkRatio 改用实际采用进给（L59-60）",
 "FB_DL_RtcpFiveAxisSeq": "eEnable/eInterp 补 _bCfgBad 复检（L186/L205）+ nAxisMode≠0 判组态码1（L134）",
 "FC_DL_BisectIterStep": "段0 预置 0/0 且闸后才回传（L31/L39）+ 四入参双判（L35-36）",
 "FC_DL_SecantIterStep": "fX0/fF0 补 Inf 双判（L40-41）",
 "FC_DL_IllinoisIterStep": "fA/fB/fFa/fFb 双判（L43-45）+ 闸命中出口 0/uSideOut=0",
 "FB_DL_IterSolverRunner": "超时狗武装域扩至 eEvalLo/eEvalHi/eRun（L146-149）+ nIterMax=100/tTimeout=5S 默认（L38-39）+ fXLo/fXHi/fTol 双判（L166-167）",
 "FC_DL_SevenSegBlankMaskCalc": "SHL 实参显式定型（L44-46：BYTE 源 + UINT_TO_INT 量）",
 "FC_DL_SevenSegGlyphFontCalc": "LOWER_BOUND/UPPER_BOUND 改编译期常量界（L40/L47/L48）",
 "FB_DL_SevenSegMultiplexSeq": "tonFrame.IN 改帧窗锁存 _bFrameWin（L96/L211/L225）",
 "FC_DL_SevenSegMinusFlagCalc": "新增 bCommonAnode 入参 + 极性归一域叠加（L35-39/L58-63）",
 "FB_DL_AnalyzerTwopointCalSeq": "L188 注释收尾全角）→ 半角 *)",
 "FC_DL_OrpRefOffsetCalc": "四入参 Inf 双判（L51-54）+ 出口非有限同拍写 0（L79-84）",
 "FC_DL_TurbidityNtuCalc": "六入参 Inf 双判（L45-50）",
 "FC_DL_ChlorineDpdAbsorbCalc": "三入参 Inf 双判（L48-50）",
 "FC_DL_KcellConstCalc": "四入参 Inf 双判（L48-51）+ 出口复检（L78-81）",
}
FAIL_NOTE = {"FC_DL_KcellConstCalc": "MAJOR｜温补分母只设下限 DL_KCL_DFLOOR=0.01，无谱上限（L64-65）：fTempC 为**有限但越界**（如 0.1°C 分辨率下 32767 原始码 → 3276.7°C）时 _fDen=66.03、fKcellTcorr=0.00214（偏低 66 倍）却 uErrId=0 且返回 TRUE（伪有效池常数）。S5 修法「_fDen 加谱上限（如 >10 判非法）并入 L65」未落地。最小修法：L35 后加 `DL_KCL_DHIM : REAL := 10.0;`，L65 改 `IF (_fDen <= DL_KCL_DFLOOR) OR (_fDen > DL_KCL_DHIM) THEN _bDen := TRUE; END IF`；已在副本 _r95rc_fixprobe/ 实测 L1 PASS + L2 --no-cache rc=0"}

rows = []
names = []
for i, c in enumerate(d["verdicts"], 1):
    nm = c["name"]
    names.append(nm)
    inc = infmap.get(nm)
    infcov = ("n/a（无浮点入参）" if inc is None else
              "%d/%d%s" % (inc["inf_covered"], inc["n_params"],
                           "" if inc["level"] == "full" else "（缺 " + ",".join(inc["missing_inf"]) + "）"))
    g = l1map[nm]
    changed = nm in CHG
    if nm == "FC_DL_KcellConstCalc":
        verdict, code, act = "FAIL", "GATE_DEN_NO_UPPER（MAJOR）", "交S6（1 行，附已验证修法）"
    else:
        verdict, code, act = "PASS", "", "入库"
    note = FAIL_NOTE.get(nm, "")
    if nm == "FB_DL_SevenSegMultiplexSeq":
        note = ("N2 已修：帧窗单拍置位/清位成立（仿真 400 拍/50 帧：置位 50 次、位序 0,1,2,3 循环无漏扫、uErrId=3 零次、撤使能帧窗清位）。"
                "新发现 MINOR：码 3 分支不可达——eSelect 内 `IF tonSlot.Q ... ELSIF tonFrame.Q` 优先级使狗命中拍必被 tonSlot 掩蔽，"
                "实测 tScan=1ms/8 位（实帧 8ms > 狗 2ms）仍不报码 3；建议把帧狗判据前移到 SELECT 段首或改在 BLANK 段同判")
    if nm == "FB_DL_AnalyzerTwopointCalSeq":
        note = "token 修复达成；MINOR：fTempC 仅入非有限闸（且只判 NaN），未参与任何换算＝死引脚，建议接入温补式或删引脚"
    if nm == "FC_DL_CornerRoundingRadiusCalc":
        note = "比率恒等式已破（0.0289 vs 修前 1.000000）；防除零为结构性（r=0 ⇒ 分子亦 0 ⇒ NaN 被 L61 双判落 0）；MINOR：5 入参 Inf 未闸（出口闸兜住，不失真）"
    if nm == "FC_DL_SevenSegMinusFlagCalc":
        note = "共阳输入下叠加后 g 位=0（点亮）不灭段；库内零调用方，新增入参无破坏面；MINOR：BcdDecode 侧头注未互写「须同传 bCommonAnode」（SYS-5 半闭环）"
    rows.append({
        "seq": i, "name": nm, "category": c["category"],
        "changed_by_s6": changed, "fix": CHG.get(nm, ""),
        "l1": g["verdict"].lower() if g["verdict"] != "PASS" else "pass",
        "l2": "pass", "l3": "script-pass" if inc or nm in CHG else "n/a",
        "exit_gate": "FAIL" if nm == "FC_DL_KcellConstCalc" else "pass",
        "inf_double_judge": infcov,
        "verdict": verdict, "code": code, "action": act, "note": note,
        "first_round_verdict": c["verdict"],
    })

d["recheck"] = rows
blocking = ["FC_DL_KcellConstCalc"]
ingest = [r["name"] for r in rows if r["verdict"] == "PASS"]
d["final"] = {
 "round": "R95 (recheck)",
 "ts": "2026-11-26",
 "checked": 40, "pass": 39, "fail": 1, "exempt": 0,
 "layered": {"l1": "40/40", "l2": "40/40", "l3": "工具缺失(dl_gate.py 无 --numeric)；脚本代值 32/32 一致（不计入机器闸）"},
 "l1_detail": {"block": 0, "major": 0, "minor": 43, "warn": 17,
               "codes": {"VER_HEADER": 40, "DECL_UNKNOWN_TYPE": 17, "DECL_NO_CJK": 3}},
 "l2_command": "python C:/Library/_tools/l2_check.py --no-cache --jobs 1 <40 files>",
 "l2_cache": "重建（--no-cache，未使用缓存命中结论）",
 "l2_iface": {"usable": 22, "excluded": 0},
 "jobs": 1,
 "exit_gate": {"total": 40, "pass": 39, "fail": 1, "failing": blocking,
               "out_no_assign": 0},
 "inf_double_judge": {
   "float_files": 30, "full": 11, "partial": 6, "none": 13, "no_float": 10,
   "fixed_files_float": 12, "fixed_files_full": 10,
   "partial_list": "FB_DL_AnalyzerTwopointCalSeq(1/2，fTempC)、FC_DL_RtcpPivotOffsetCalc(1/3)、FC_DL_ToolLengthCompDeltaCalc(1/2)、FC_DL_SwivelHeadTiltLimitCalc(2/4)、FC_DL_RtcpTrackingErrCalc(1/6)、FC_DL_PhAsymmPotentialCalc(1/3)",
   "none_list": "FC_DL_HelicalTurnAdvanceCalc、FC_DL_RotFeedInvTimeCalc、FC_DL_SagFeedLimitCalc、FC_DL_CornerRoundingRadiusCalc、FC_DL_RegulaFalsiIterStep、FC_DL_GoldenSectionIterStep、FC_DL_TernaryNarrowIterStep、FC_DL_ParabolaVertexIterStep、FC_DL_BrentBracketIterStep、FC_DL_PhSlopeEffCalc、FC_DL_DoSalinityPermCalc、FC_DL_SodiumPnaCalc、FC_DL_AnalyzerRecalDaysCalc"
 },
 "negative_control": {"samples": 5, "hit": 5, "rate": 1.0, "base_false_positive": 0,
   "detail": [
     {"id": "N1_miss_end_method", "l1": "BLOCK/SYN_CROSS_END@L30", "l2": "E006 Missing KeywordEndMethod", "hit": True},
     {"id": "N2_undeclared", "l1": "BLOCK/F_DECL_MISSING@L21", "l2": "E048 Could not resolve reference to _fGhost", "hit": True},
     {"id": "N3_miss_end_if", "l1": "BLOCK/SYN_CROSS_END@L30", "l2": "E006 Missing KeywordEndMethod-free: Missing KeywordEndIf", "hit": True},
     {"id": "N4_miss_end_var", "l1": "BLOCK/SYN_STRAY_END@L30+SYN_UNCLOSED@L6", "l2": "E007 expected KeywordEndVar but found VAR_OUTPUT", "hit": True},
     {"id": "N5_token_pollute", "l1": "BLOCK/SYN_UNCLOSED@L6", "l2": "E007 expected expression but found (*", "hit": True}
   ]},
 "enum_uniqueness": {"E_DL_SevSegScanPhase": 1, "E_DL_AnalyzerCalPhase": 1,
                     "E_DL_RtcpSeqPhase": 1, "E_DL_IterRunnerPhase": 1, "verdict": "各 1 处定义"},
 "fix_induced_defects": [
   {"where": "FB_DL_SevenSegMultiplexSeq", "kind": "MINOR", "detail": "码 3 分支不可达（tonSlot 优先级掩蔽），非误报、不挂死"},
   {"where": "FC_DL_KcellConstCalc", "kind": "MAJOR", "detail": "修法不完整：分母谱上限缺位 → 有限越界温度出伪有效值"}
 ],
 "verdict": "BLOCK",
 "blocking": blocking,
 "ingestable": ingest,
 "evidence": "GATE_R95.md §十一~§十八 / _r95rc_l1.json / _r95rc_l2.json / _r95rc_inf.json / _r95rc_l3.py / _r95rc_sim_ssq.py",
}
json.dump(d, io.open(P, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("written", P, "recheck rows:", len(rows), "ingestable:", len(ingest))
