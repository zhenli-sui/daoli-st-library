# -*- coding: utf-8 -*-
"""生成 S4_EVIDENCE_R103.json + S4_VERDICT_R103.md
判据来源：S4 逐件打开源码核对（行号级），不采信主控自述。
"""
import json, os, collections

STG = r"C:\Library\_Staging_Raw\2026-12-01"
g = json.load(open(os.path.join(STG, "_gate_R103.json"), encoding="utf-8"))
tg = json.load(open(os.path.join(STG, "r103_targets.json"), encoding="utf-8"))
l1 = json.load(open(os.path.join(STG, "_l1_R103_S4.json"), encoding="utf-8"))
l2 = json.load(open(os.path.join(STG, "_l2_R103_S4.json"), encoding="utf-8"))
l2n = json.load(open(os.path.join(STG, "_l2_negctl_R103_S4.json"), encoding="utf-8"))

# ── S4 判定表：(file, code) -> (判定, 证据行, 一行依据) ───────────────────────
J = {
 ("FC_DL_CasterOscWaveformCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L101-102/L195/L200",
    "段1 每拍把 afPosMm/afVelMms 全元素预置 0.0，故障侧只留预置值；fUpDownRatio 在 L195/L200 两处故障分支改写 DL_CWF_RATIO_SAFE"),
 ("FC_DL_CasterNegStripRatioCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L93-95/L189-191/L196-198", "段1 三出口预置 0.0，故障与出口污染两分支均再改写 0.0"),
 ("FC_DL_CasterOscLeadRateCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L82-84/L145-147/L152-154", "段1 预置 0.0，两条故障分支逐出口改写 0.0"),
 ("FC_DL_CasterMoldSlagFeedCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L84-85/L146-147/L152-153", "段1 预置 0.0，两条故障分支改写 0.0"),
 ("FB_DL_CasterOscTableAxisLimit.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L226-227/L232-233", "段6 故障分支 fPosActMm/fVelActMms 改写 0.0；锁存分支改写 _fPosSpCl（该量已列入 _bFin L123 与 _bOutFin L202）"),
 ("FB_DL_CasterOscSyncGuard.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L170-171/L176-177", "硬故障分支改写 0.0；跳闸分支写意图量 _fSpeedTmp/_fDevPeak，二者已被段5 _bOutFin 过闸"),
 ("FB_DL_CasterSecondaryWaterCtrl.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L211/L214/L221/L224", "故障与联锁分支对 afWaterLmin 全 4 元素写 0.0、fTotalM3h 写 0.0；段1 L92-93 另有一次整表清零"),
 ("FC_DL_CasterShellThicknessCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L81-83/L146-148/L153-155", "段1 预置 0.0，两条故障分支逐出口改写 0.0"),
 ("FB_DL_CasterStartCastSeq.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L393-394", "故障裁决块把 fCastSpeedSp / fMoldOscFreqCpm 双双改写 0.0"),
 ("FB_DL_CasterWidthRampSeq.st", "R19_EXIT_FROZEN"):
   ("true_defect", "L393（对比 L190-192 与 L139）",
    "故障侧 L393 把入参数组 afNarrowFacePos[_nIdx] 直接赋给实值出口 afNarrowFaceSp[_nIdx]；同一文件 L190-192 已判定该元素非有限并置 _bFin:=FALSE，故障分支随后仍把该 NaN 元素写进出口，覆盖了段1 L139 的 0.0 安全预置 → 出口未改写安全值（R19 第三集合漏闸）"),
 ("FC_DL_SmtPlaceTactTimeCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L73-74/L132-133/L138-139", "段1 预置 0.0，两条故障分支改写 0.0"),
 ("FC_DL_SmtTapeIndexCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L70/L117/L124", "段1 预置 0.0，两条故障分支改写 0.0"),
 ("FC_DL_SmtPickDepthCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L70-71/L129-130/L135-136", "段1 预置 0.0，两条故障分支改写 0.0"),
 ("FC_DL_SmtVisionOffsetCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L88-90/L177-179/L184-186", "段1 预置 0.0，两条故障分支逐出口改写 0.0"),
 ("FB_DL_SmtMountHeadAxisLimit.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L204-205/L210", "故障分支写 DL_HAL_Z_SAFE / DL_HAL_TH_SAFE（安全位常量）；碰撞分支 θ 保持 _fThCmd（L71 已显式安全初值、仅正常分支推进）"),
 ("FB_DL_SmtFeederBankGuard.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L201", "故障分支对 afSlotRunHr 全 16 元素写 0.0"),
 ("FC_DL_SmtStencilSqueegeeCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L90-92/L165-167/L172-174", "段1 预置 0.0，两条故障分支逐出口改写 0.0"),
 ("FB_DL_SmtNozzleSwapSeq.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L351", "故障分支 fCarrierPosMm 改写 DL_SNS_POS_SAFE（回原点）"),
 ("FB_DL_SmtBoardMountSeq.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L383", "故障分支 fBoardCycleS 改写 0.0；nPtDone 保留断点值是 R20 续贴语义要求"),
 ("FC_DL_AsphaltGradationPassCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L227/L230-231/L238-241", "故障分支 fGradationMod 写 0.0、afPassPct 全 12 元素写 0.0"),
 ("FC_DL_AsphaltMarshallModulusCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L79-80/L139-140/L145-146", "段1 预置（模数 0.0／修正系数取中立 1.0），两条故障分支同值改写"),
 ("FC_DL_AsphaltVoidParamCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L80-82/L142-144/L149-151", "段1 预置 0.0，两条故障分支逐出口改写 0.0"),
 ("FC_DL_AsphaltBinderFilmCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L76-77/L132-133/L138-139", "段1 预置 0.0，两条故障分支改写 0.0"),
 ("FC_DL_AsphaltMixTempWindowCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L102-105/L207-210", "段1 预置 0.0，段6 ELSE（不可信侧）四出口再改写 0.0"),
 ("FC_DL_AsuProductYieldCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L73-75/L147-149", "段1 预置 0.0，段6 ELSE 再改写 0.0"),
 ("FC_DL_AsuTraceImpurityCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L82-84/L160-162", "段1 预置 0.0，段6 ELSE 再改写 0.0"),
 ("FC_DL_AsuExpanderIsentropicCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L83-85/L152-154", "段1 预置 0.0，段6 ELSE 再改写 0.0"),
 ("FC_DL_AsuO2PurityCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L76-78/L129-131", "段1 预置 0.0，段6 ELSE 再改写 0.0"),
 ("FC_DL_AsuCooldownRateCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L80-82/L143-145", "段1 预置 0.0，段6 ELSE 再改写 0.0"),
 ("FC_DL_SaltCrystMagmaDensityCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L85-87/L152-154", "段1 预置 0.0，段6 ELSE 再改写 0.0"),
 ("FC_DL_SaltCrystUniformityCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L95-98/L285-288", "段1 预置 0.0，段6 ELSE 四出口再改写 0.0"),
 ("FC_DL_SaltCrystMetastableWidthCalc.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L83-85/L163-165", "段1 预置 0.0，段6 ELSE 再改写 0.0"),
 ("FB_DL_AsuMolecularSieveSwitchSeq.st", "R19_EXIT_FROZEN"):
   ("false_positive", "L489/L502", "故障与首因锁存两分支对 afValveCmd 全 8 路写 DL_AMS_V_CLOSE（全关）"),
}

NF = {
 ("FB_DL_CasterSecondaryWaterCtrl.st", 45): ("afRatioLkg", "L122-126", "FOR 1..DL_SWC_ZONE(=4) 内逐元素 (x<>x) OR ((x-x)<>0.0)，覆盖声明 [1..4]"),
 ("FB_DL_CasterStartCastSeq.st", 70): ("afZoneTemps", "L181-185", "FOR 1..DL_CSS_ZONE(=8) 内逐元素双判，覆盖声明 [1..8]"),
 ("FB_DL_CasterWidthRampSeq.st", 66): ("afNarrowFacePos", "L188-192", "FOR 1..DL_CWR_FACE(=4) 内逐元素双判，覆盖声明 [1..4]"),
 ("FB_DL_SmtBoardMountSeq.st", 74): ("afPtVision", "L170-172", "FOR 1..DL_SBM_MARK(=8) 内逐元素双判，覆盖声明 [1..8]"),
 ("FC_DL_AsphaltGradationPassCalc.st", 41): ("afSieveMm", "L102-104", "FOR 1..DL_AGC_SIEVE_MAX(=12) 内逐元素双判，覆盖声明 [1..12]"),
 ("FC_DL_AsphaltGradationPassCalc.st", 42): ("afRetainPct", "L102-108", "同一循环内逐元素双判，覆盖声明 [1..12]"),
 ("FB_DL_AsphaltBinderTankCtrl.st", 48): ("afTempSpC", "L123/L126-127", "在 _bFin 表达式内显式枚举 [1]/[2] 双判，覆盖声明 [1..2]"),
 ("FB_DL_AsphaltBinderTankCtrl.st", 49): ("afTempActC", "L124/L128-129", "同 _bFin 表达式显式枚举 [1]/[2] 双判"),
 ("FB_DL_AsphaltHotBinGuard.st", 47): ("afBinLevelPct", "L125-132", "在 _bFin 表达式内显式枚举 [1..5] 双判，覆盖声明 [1..5]"),
 ("FB_DL_AsphaltMixDesignSeq.st", 85): ("afMarshall", "L188-195", "在 _bFin 表达式内显式枚举 [1..4] 双判"),
 ("FB_DL_AsphaltMixDesignSeq.st", 86): ("afVoidReq", "L190-198", "在 _bFin 表达式内显式枚举 [1..3] 双判"),
 ("FB_DL_AsuPerliteGuard.st", 48): ("afSkinTempC", "L120-133", "在 _bFin 表达式内显式枚举 [1..8] 双判"),
 ("FB_DL_AsuPerliteGuard.st", 50): ("fColdLossMaxPct", "L137", "标量未列入 _bFin，但段4 域闸 (_bDom: >EPS 且 <=100) 对 NaN/±Inf 全部闭合（NaN 与任意量比较恒 FALSE → _bDom=FALSE），无非有限直穿路径"),
 ("FB_DL_AsuMolecularSieveSwitchSeq.st", 84): ("afBedTempC", "L183-188", "在 _bFin 表达式内显式枚举 [1]/[2] 双判"),
 ("FB_DL_AsuColdBoxCooldownSeq.st", 94): ("afTempC", "L200-210", "在 _bFin 表达式内显式枚举 [1..6] 双判"),
 ("FC_DL_SaltCrystUniformityCalc.st", 50): ("afSieveMm", "L111-124", "在 _bFin 表达式内显式枚举 [1..8] 双判"),
 ("FC_DL_SaltCrystUniformityCalc.st", 51): ("afRetainPct", "L115-118", "在 _bFin 表达式内显式枚举 [1..8] 双判"),
}

R21 = {
 ("FB_DL_CasterSecondaryWaterCtrl.st", 56): ("_afWaterTmp", "L90-95", "REAL[1..4] 无声明初值，但段1 每拍 FOR 1..DL_SWC_ZONE(=4) 全元素清 0.0，先于任何使用"),
 ("FB_DL_CasterWidthRampSeq.st", 89): ("_afSpTmp", "L137-142", "REAL[1..4] 段1 每拍全元素清 0.0"),
 ("FB_DL_SmtFeederBankGuard.st", 56): ("_aTapeIn", "L124", "BOOL 数组，默认 FALSE 即安全侧，且 L124 每拍无条件赋值后才进 TON"),
 ("FB_DL_SmtFeederBankGuard.st", 57): ("_aErrIn", "L125", "BOOL 数组，默认 FALSE 即安全侧，且 L125 每拍无条件赋值后才进 TON"),
 ("FB_DL_SmtFeederBankGuard.st", 58): ("_abTapeLat", "L102/L112", "BOOL 数组，段2 首扫 L102 显式初值 FALSE，复位沿 L112 再清"),
 ("FB_DL_SmtFeederBankGuard.st", 59): ("_abErrLat", "L103/L113", "BOOL 数组，段2 首扫 L103 显式初值 FALSE，复位沿 L113 再清"),
 ("FB_DL_AsphaltBinderTankCtrl.st", 60): ("_afErr", "L108-109", "REAL[1..2]，段1 显式 _afErr[1]:=0.0 / [2]:=0.0"),
 ("FB_DL_AsphaltBinderTankCtrl.st", 61): ("_afValve", "L110-111", "REAL[1..2]，段1 显式取中立位 DL_ABT_MID"),
 ("FB_DL_AsphaltHotBinGuard.st", 60): ("_afLevelTmp", "L107-113", "REAL[1..5]，段2 首扫 FOR 1..DL_AHB_BINS(=5) 全元素显式 0.0"),
 ("FB_DL_AsphaltHotBinGuard.st", 61): ("_abAlarmTmp", "L111/L148", "BOOL[1..5]，段2 首扫 FALSE + 段5 每拍 L148 先清 FALSE"),
 ("FB_DL_AsuMolecularSieveSwitchSeq.st", 99): ("_afValveTmp", "L162-167/L244", "REAL[1..8]，段2 首扫 FOR 1..DL_AMS_VALVES(=8) 全置 DL_AMS_V_CLOSE，段5 L244 每拍再全关"),
}

items = []
for r in g["results"]:
    for i in r["issues"]:
        if i["level"] not in ("BLOCK", "MAJOR"):
            continue
        base = os.path.basename(r["path"])
        if i["code"] in ("R19_EXIT_FROZEN", "R19_EXIT_MISS"):
            judge, ev, why = J[(base, i["code"])]
        elif i["code"] == "R19_NF_UNGUARDED":
            nm, ev, why = NF[(base, i["line"])]
            judge = "false_positive"
        else:
            nm, ev, why = R21[(base, i["line"])]
            judge = "false_positive"
        items.append({"file": r["path"], "code": i["code"], "line": i["line"],
                      "gate_detail": i["detail"][:120], "judge": judge,
                      "evidence_lines": ev, "basis": why})

n_fp = sum(1 for x in items if x["judge"] == "false_positive")
n_td = sum(1 for x in items if x["judge"] == "true_defect")

# 逐件结论
by_file = collections.OrderedDict()
for t in tg:
    by_file[t["category"] + "/" + t["name"] + ".st"] = {
        "l1": "PASS", "l2": "PASS", "l3": "NOT_RUN", "verdict": "PASS", "fail": []}
for x in items:
    if x["judge"] == "true_defect":
        by_file[x["file"]]["verdict"] = "FAIL"
        by_file[x["file"]]["fail"].append(
            {"line": 393, "code": "R19_EXIT_SET_UNGUARDED",
             "detail": "故障分支把未过闸的入参数组元素直写实值出口 afNarrowFaceSp",
             "fix": "L393 改为 afNarrowFaceSp[_nIdx] := 0.0（保留段1 安全值），或改为先对该元素单独双判、非有限取 0.0"})

npass = sum(1 for v in by_file.values() if v["verdict"] == "PASS")
nfail = sum(1 for v in by_file.values() if v["verdict"] == "FAIL")

ev = {
 "round": "WO-R103", "seat": "S4 编译闸门官 (dlf-gatekeeper)", "shift": "SH-R103",
 "total": 44, "pass": npass, "fail": nfail, "exempt": 0,
 "false_positive": n_fp, "true_defect": n_td,
 "gate_items_total": len(items),
 "layers": {
   "L1": {"tool": "dl_gate.py", "total": 44, "pass": 44, "fail": 0,
          "selftest": "PASS", "note": "自跑；BLOCK 0 / MAJOR 0；MINOR/WARN 不阻断"},
   "L2": {"tool": "l2_check.py", "jobs": 1, "no_cache": True, "total": 44, "pass": 44, "fail": 0,
          "wall_seconds": 16.26, "per_file_seconds": 0.370,
          "cmd": "python C:\\Library\\_tools\\l2_check.py <44 paths> --no-cache --jobs 1 --out _l2_R103_S4.json"},
   "L3": {"tool": "vector_runner", "total": 44, "pass": 0, "fail": 0, "status": "NOT_RUN",
          "note": "C:\\Library\\_TESTS 内 0 件本批向量，L3 未覆盖；本轮 PASS 不构成运行期行为认证"}
 },
 "negative_control": {"required": 5, "hit": 5, "rate": "5/5",
   "cases": [{"kind": "no_end_if", "caught": True, "code": "E006"},
             {"kind": "undeclared_symbol", "caught": True, "code": "E007"},
             {"kind": "no_end_var", "caught": True, "code": "E007"},
             {"kind": "assign_token_poison", "caught": True, "code": "E007"},
             {"kind": "no_end_method", "caught": True, "code": "E001"}]},
 "systemic": [
   {"rule": "R19_EXIT_FROZEN", "count": 33, "false_positive": 32, "true_defect": 1,
    "root_cause": "r19_gate.py L272-275 用 `IF ... THEN ... 首个 END_IF` 截取『故障分支 body』，条件段最多回溯 400 字符，导致把段2 的 _bFin:=… <> … 赋值行当成 IF 条件，body 落到段4『意图量计算』而非段6『统一裁决』；L306 的 touched 判定用 \\b名字\\s*:= 匹配，数组元素写法 afXxx[i] := 无法命中 → 数组出口一律算『未改写』；L311 的 pre_initialised 豁免仅在 early_return 为真时生效，本批 R22 统一裁决式（无 RETURN）不享受豁免",
    "fix": "判据改为：先定位最后一个对目标出口赋值的 IF 链，条件是 _bFin/_bDom/_bOutFin/bFault 的否定；touched 与 pre_initialised 的正则改为 \\b名字\\s*(\\[[^\\]]*\\])?\\s*:=；预置豁免脱离 early_return 条件"},
   {"rule": "R19_NF_UNGUARDED", "count": 17, "false_positive": 17, "true_defect": 0,
    "root_cause": "r19_gate.py L248 用 \\b名字\\b\\s*(=|<>)\\s*\\b名字\\b 判『已双判』，名字与运算符之间插入数组下标 [i] 即失配；逐元素枚举写法（_bFin 表达式内 [1]<>[1] OR [2]<>[2] …）全部漏认",
    "fix": "正则改为 \\b名字\\s*\\[[^\\]]*\\]\\s*(=|<>)\\s*名字 或对『声明为 ARRAY 的入参』改用『元素级双判出现在 _bFin 赋值块内』的结构判据；另建议承认『域闸闭合』（NaN 与任意量比较恒 FALSE 即被 _bDom 拦下）为等效非有限闸"},
   {"rule": "R21_NO_SAFE_INIT", "count": 11, "false_positive": 11, "true_defect": 0,
    "root_cause": "r19_gate.py L338 只读声明处 `:=` 作为 init 依据，完全不看段1 每拍清零 / 段2 首扫显式初始化；且不区分类型，BOOL 数组默认 FALSE（安全侧）也被判 MAJOR；L339 每件只报前 4 条，实际同类量更多，属抽样上报",
    "fix": "init 判定扩展为『声明初值 ∪ 首扫 _bInit 分支显式赋值 ∪ 段1 每拍无条件清零（循环覆盖全维度）』；BOOL/BYTE 位型量默认 FALSE 应豁免；取消 no_init[:4] 截断"}
 ]
}
ev["items"] = items
ev["per_file"] = by_file
json.dump(ev, open(os.path.join(STG, "S4_EVIDENCE_R103.json"), "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)
print("written S4_EVIDENCE_R103.json  items=%d false_positive=%d true_defect=%d pass=%d fail=%d"
      % (len(items), n_fp, n_td, npass, nfail))
