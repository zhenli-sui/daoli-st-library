# -*- coding: utf-8 -*-
"""R96 返修复裁报告生成器：追加 GATE_R96.md「返修复裁」一节 + GATE_R96.json recheck/final。
不修改任何业务 .st。
"""
import json
import os

STG = r"C:\Library\_Staging_Raw\2026-11-29"
MD = os.path.join(STG, "GATE_R96.md")
JS = os.path.join(STG, "GATE_R96.json")

T = json.load(open(os.path.join(STG, "r96_targets.json"), encoding="utf-8"))
L1 = {r["name"]: r for r in json.load(open(os.path.join(STG, "_l1_r96_recheck.json"), encoding="utf-8"))}
L2 = {r["name"].replace(".st", ""): r for r in
      json.load(open(os.path.join(STG, "_l2_r96_recheck.json"), encoding="utf-8"))["results"]}

# name -> (l3, 综合, 错误码, 一句话定性, 建议动作)
J = {
 "FC_DL_ImpedancePosCorrCalc": ("PASS", "PASS", "—",
    "三集合：REAL 入参 4/4 直闸；中间量 _fNum/_fK 经 _fCorr 闸(L70)间接覆盖；出口单点裁定。无泄漏路径",
    "入库"),
 "FC_DL_ImpedanceParamCalc": ("PASS", "PASS", "MINOR 记账 R19-INDIRECT",
    "入参 5/5 直闸；_fC 无直接双判但 Inf 被 L90 clamp 兜底，NaN 需 0*Inf（fMass>0 已闸）不可达",
    "入库 + S6 补 _fC 双判"),
 "FC_DL_AdmittanceFilterStep": ("PASS", "PASS", "MINOR 记账 R19-INDIRECT",
    "入参 6/6 直闸；_fVelSi 闸(L95)→_fVel 即使 Inf 也被 L102-110 clamp 兜底",
    "入库 + S6 补 _fVel 双判"),
 "FC_DL_ContactDetectHystCalc": ("PASS", "PASS", "—",
    "无中间量、无实值出口；滞环方向 thrOn>thrOff 物理正确（首裁 §4.2 结论维持）",
    "入库"),
 "FC_DL_ContactStiffnessEstCalc": ("PASS", "PASS", "MINOR 记账 R19-INDIRECT",
    "入参 8 项中 fStiffMin/fStiffMax 未直闸，但 NaN 被 NOT(fMax>fMin) 覆盖、fMax=Inf 无害；_fK 直闸(L96)",
    "入库 + S6 补两阈值双判"),
 "FC_DL_ComplianceRampProfileCalc": ("**FAIL**", "**FAIL**", "**R19-NF-IN**",
    "★fInPosBand 既不在 L48-55 非有限闸内，L60 只判 <0.0；取 +Inf 时 L100 判据恒真→bInPos 恒为 TRUE（误报到位，非安全侧）",
    "**交 S6**"),
 "FC_DL_ComplianceOffsetLimitCalc": ("PASS", "PASS", "—",
    "入参 4/4 直闸；_fOffset/_fVel 经包络/限速 clamp 有界；先判后夹（R24）",
    "入库"),
 "FC_DL_ImpedanceReversalGuardCalc": ("PASS", "PASS", "—",
    "✅修复验证：fRevThr 已纳入 L63-65 双判；正常组态 fRevThr=2.0/dt=0.001 数值实证不误跳（4 组全 bTrip=FALSE）；"
    "异常阈值按保守侧跳闸（fail-safe，已注释）；_fDf 经 _fSlope 闸(L87)",
    "入库"),
 "FC_DL_AssemblyTiltFromTorqueCalc": ("PASS", "PASS", "—",
    "入参 4/4 直闸；_fRadX/_fRadY 经 _fDegX/_fDegY 闸(L75-76)；三实值出口（fTiltX/fTiltY/fTiltMag）全分支有安全值",
    "入库"),
 "FB_DL_ComplianceInsertSeq": ("PASS", "PASS", "—",
    "✅修复验证：_nAttempt 撤使能清零(L186)、tonPhase.IN:=FALSE(L188)、超时判据串 bEnable(L194)。"
    "正常运行 bEnable=TRUE 时判据等价于 tonPhase.Q，超时照常触发（真值表 4/4 验）；R19 入参 6/6 + 出口 _fForceCmd(L219) 全闸",
    "入库 + S6 记 MINOR：fPosAct-fDepthTarget 差可能溢 Inf（仅致判据漏，有看门狗兜底）"),
 "FC_DL_MsaRepeatabilityCalc": ("PASS", "PASS", "—", "三集合逐名直闸，无泄漏", "入库"),
 "FC_DL_MsaReproducibilityCalc": ("PASS", "PASS", "MINOR 记账 R19-INDIRECT",
    "入参 3/3 直闸；_fRad 直闸(L54)→_fAv=SQRT(有限非负) 数学有界；出口单点",
    "入库"),
 "FC_DL_MsaGrrRatioCalc": ("PASS", "PASS", "—", "三集合逐名直闸；TV>0 闸先于除法", "入库"),
 "FC_DL_MsaPartVariationCalc": ("PASS", "PASS", "—",
    "入参 fMeanRange 直闸；afK3Tab 元素经 _fK3 闸(L63)覆盖（机检假阴性已人工澄清）", "入库"),
 "FC_DL_MsaTotalVariationCalc": ("PASS", "PASS", "—", "三集合逐名直闸", "入库"),
 "FC_DL_MsaNdcCalc": ("PASS", "PASS", "—",
    "入参 3/3 直闸；_fV 闸(L49) 后 fNdcRaw:=_fV，出口无泄漏（机检假阴性已澄清）", "入库"),
 "FC_DL_MsaBiasCalc": ("PASS", "PASS", "MINOR 记账 R19-INDIRECT",
    "入参 5/5 直闸；_fSe 经 fTStat 闸(L61-63)；出口 fPctBias/fTStat 回安全值",
    "入库"),
 "FC_DL_MsaLinearityCalc": ("PASS", "PASS", "—",
    "✅修复验证（首裁 F1 已闭合）：L88-98 中间量闸（_fSxx/_fSxy/_fMeanX/_fMeanY）+ L109-118 出口复检（_fSlope/fIntercept/fPctLin），"
    "两处都把返回值与两实值出口写 0.0。数值实证：SLOPE=2/-2/0.01/1e-6 全部算对（无回归误判），"
    "1.84e19 溢出投毒 5 类全部回 0+bBad，NaN/Inf 零直穿",
    "入库"),
 "FC_DL_MsaStabilityChk": ("PASS", "PASS", "—",
    "入参 afMean 元素在循环内闸(L67)（机检假阴性已澄清）；_fDrift 闸(L77)", "入库"),
 "FB_DL_MsaGrrStudySeq": ("PASS", "PASS", "MINOR 记账（遗留）",
    "✅修复验证：三层号 _nPart/_nAppr/_nTrial 撤使能清(L178-180)、两看门狗 IN 复位(L182-183)、两超时判据串 bEnable(L190/L195)；"
    "正常 bEnable=TRUE 时两判据等价原式，漏采/相超时照常触发。**遗留**：_nPlan 与 nPartCnt+1-_nPart 无溢出饱和（S6 本轮未做）",
    "入库 + S6 补 _nPlan 饱和"),
 "FC_DL_OneHotEncodeWord": ("PASS", "PASS", "—", "无 REAL/LREAL，R19 N/A；位域闸齐全", "入库"),
 "FC_DL_OneHotDecodeWord": ("PASS", "PASS", "—", "无 REAL/LREAL，R19 N/A；零热/多热双出口显式报错", "入库"),
 "FC_DL_OneHotMultiChk": ("PASS", "PASS", "—", "无 REAL/LREAL，R19 N/A", "入库"),
 "FC_DL_BinaryToThermometerWord": ("PASS", "PASS", "MINOR 口径待裁",
    "✅修复验证：INT_MAX 不再走 nIdx+1 回绕（L57-63 满量程直取 nWidth）。四边界实测 nWidth=8："
    "nIdx=0→16#0001 ／ 7→16#00FF ／ 8→16#00FF+bSat ／ INT_MAX→16#00FF+bSat；nWidth=16 时 nIdx=15→16#FFFF。"
    "**「0→全0」不成立**：本族口径为 n→n+1 个 1（L5-6 明示），与 #25 解码（连续 1 个数−1）互逆自洽，非缺陷但需 S0 裁定",
    "入库 + S0 确认温度计码口径"),
 "FC_DL_ThermometerToBinaryWord": ("PASS", "PASS", "—", "无 REAL/LREAL，R19 N/A；与 #24 互逆自洽（0x0001→0）", "入库"),
 "FC_DL_ThermometerMonoChk": ("PASS", "PASS", "—", "无 REAL/LREAL，R19 N/A", "入库"),
 "FC_DL_OneHotStairPairCalc": ("PASS", "PASS", "—", "无 REAL/LREAL，R19 N/A；零热/多热闸齐全", "入库"),
 "FC_DL_OneHotStepShift": ("PASS", "PASS", "—", "无 REAL/LREAL，R19 N/A；SHL 首参为变量", "入库"),
 "FC_DL_BitDensityCalc": ("PASS", "PASS", "—",
    "宽度 1..16 闸保证 _fDen>=1 无除零；_fDen2 闸(L58) 含值域 [0,1]", "入库"),
 "FB_DL_OneHotSelectorSeq": ("**FAIL**", "**FAIL**", "**R146-LIVELOCK**",
    "★方向-区间闸**不误杀**合法降序（7→0/bDirUp=FALSE 回绕与饱和两模式均可推进、饱和可达 bDone）；"
    "MOD 归一在**顺向**组态无副作用；但**交叉区间+回绕**组态静默卡死：nWidth=16 穷举 40 组中 12 组步数=0、"
    "位号冻结在起点（升序需起点恰为 nWidth-1、降序需起点恰为 0 才可推进），且不置任何故障码。"
    "根因：L146 边界判据仍用 _nIdx > nEndBit 的线性比较，环形区间首步 start+1 即越界→立即回绕。**S6 本轮修复未生效（非新引入）**",
    "**交 S6**"),
 "FC_DL_SsiFrameParityCalc": ("PASS", "PASS", "—", "无 REAL/LREAL，R19 N/A", "入库"),
 "FC_DL_SsiFrameAssemble": ("PASS", "PASS", "—", "无 REAL/LREAL；首裁 §4.5 头部例值错（MINOR，非阻断）仍未改", "入库 + S6 改注释"),
 "FC_DL_SsiPosFieldExtract": ("PASS", "PASS", "—", "无 REAL/LREAL；移位量结构性 <32", "入库"),
 "FC_DL_SsiBitLenValidChk": ("PASS", "PASS", "—", "无 REAL/LREAL", "入库"),
 "FC_DL_SsiPosJumpChk": ("PASS", "PASS", "—", "无 REAL/LREAL；差值先归一再比阈", "入库"),
 "FC_DL_BissCrc6Calc": ("PASS", "PASS", "—", "无 REAL/LREAL；多项式常量为变量", "入库"),
 "FC_DL_BissFrameTimeCalc": ("PASS", "PASS", "—",
    "✅修复验证（首裁 F2 已闭合）：频域闸 L65-70 与五中间量闸 L77-81。数值实证：合法 BiSS 时钟 100k/200k/500k/1M/2.5M/5M/10M 全部 bOk=TRUE 且 µs 值正确（1MHz/40bit→40/60µs，与头部一致），"
    "区间闸 [1e3,1e9] 完整包含 100k~10M；投毒 0/999/1.0001e9/1e-32/1e-31/位长0/4097/ratio=0/ratio=3e38/Inf/NaN 全 11 类均拒且零非有限直穿。"
    "四时间出口只在故障分支写 T#0MS，正常路径按实算赋值，无污染",
    "入库"),
 "FC_DL_SsiTurnSplitCalc": ("PASS", "PASS", "—", "无 REAL/LREAL", "入库"),
 "FC_DL_BissAckBitChk": ("PASS", "PASS", "—", "无 REAL/LREAL；首裁 MINOR 死常量 N_BITS_MAX 仍在", "入库 + S6 清死码"),
 "FB_DL_SsiReadSeq": ("PASS", "PASS", "—", "无 REAL/LREAL；出口闸最完备（4 个 FB 之首）", "入库"),
}

KEY7 = ["FC_DL_MsaLinearityCalc", "FC_DL_BissFrameTimeCalc", "FC_DL_ImpedanceReversalGuardCalc",
        "FB_DL_ComplianceInsertSeq", "FB_DL_MsaGrrStudySeq", "FC_DL_BinaryToThermometerWord",
        "FB_DL_OneHotSelectorSeq"]

rows, npass, nfail = [], 0, 0
for x in T:
    n = x["name"]
    l1 = "PASS" if L1[n]["verdict"] == "PASS" else L1[n]["verdict"]
    l2 = "PASS" if L2[n]["pass"] else "FAIL"
    l3, v, code, note, act = J[n]
    if v == "PASS":
        npass += 1
    else:
        nfail += 1
    rows.append((x["no"], n, x["category"], l1, l2, l3, v, code, note, act))

md = []
A = md.append
A("")
A("---")
A("")
A("# 九、返修复裁（S4 第二轮 · 最终裁决）")
A("")
A("- **复裁时间**：2026-11-29（首裁之后；本节为**追加**，首裁全文保留于上）")
A("- **复裁范围**：`r96_targets.json` 全 **40 件**（不抽检、不白名单）")
A("- **触发原因**：首裁 38 PASS / 2 FAIL（#18/#37）；S5 另报 5 件 MAJOR；S6 已改 **7 件 / 7 处**")
A("- **L2 口径**：`python C:\\Library\\_tools\\l2_check.py --no-cache <40 files>`，**串行 jobs=1**，"
  "接口预筛**缓存重建**（日志实测「缓存 重建」），**无一条缓存命中被计入 PASS**")
A("- **复裁纪律**：本席**未修改任何 .st**；两处 FAIL 只报不修，最小修法已给出行号级补丁")
A("")
A("## 9.1 复裁分层统计（必须分层，禁止只给总通过率）")
A("")
A("| 层 | 结果 | 说明 |")
A("|---|---|---|")
A("| **L1** 文本机检 | **40 / 40 PASS** | BLOCK 0 ｜ MAJOR 0 ｜ MINOR 40（VER_HEADER 系统性）｜ WARN 23 |")
A("| **L2** 真编译（串行 no-cache） | **40 / 40 PASS** | 未验证（桩替代）**0** ｜ 豁免 0 ｜ 依赖补轮 0 |")
A("| **L3** 出口闸 + R19 三集合 + 量纲 | **38 / 40 PASS** | FAIL 2：#6 `R19-NF-IN` ｜ #30 `R146-LIVELOCK` |")
A("| **综合** | **PASS 38 ｜ FAIL 2 ｜ EXEMPT 0 ｜ 未验证 0** | 可入库 **38 件** |")
A("")
A("### 与首裁的差异（逐条交代，不含糊）")
A("")
A("| 件 | 首裁 | 复裁 | 差异原因 |")
A("|---|---|---|---|")
A("| #18 FC_DL_MsaLinearityCalc | FAIL `R19-NF-EXIT` | **PASS** | S6 已加中间量闸 L88-98 + 出口复检 L109-118，数值实证无回归 |")
A("| #37 FC_DL_BissFrameTimeCalc | FAIL `R19-NF-EXIT` | **PASS** | S6 已加频域闸 L65-70 + 五中间量闸 L77-81，11 类投毒全拒 |")
A("| #8 FC_DL_ImpedanceReversalGuardCalc | PASS+记账 | **PASS**（记账闭合） | fRevThr 已入闸，正常组态数值实证不误跳 |")
A("| #10 FB_DL_ComplianceInsertSeq | PASS+记账×2 | **PASS**（记账闭合） | _nAttempt 清零 + 超时判据串 bEnable |")
A("| #20 FB_DL_MsaGrrStudySeq | PASS+记账×3 | **PASS**（2 项闭合／1 项遗留） | 三层号+双看门狗已修；`_nPlan` 饱和仍未做（MINOR 记账） |")
A("| #24 FC_DL_BinaryToThermometerWord | PASS | **PASS**（+口径 MINOR 待裁） | nIdx+1 回绕已修；但「0→全0」口径不成立，需 S0 裁定 |")
A("| #30 FB_DL_OneHotSelectorSeq | PASS+记账（livelock） | **FAIL `R146-LIVELOCK`** | **记账到期未兑现**：S6 声称修 lifelock，穷举实测交叉区间+回绕 12/20 组仍静默卡死 |")
A("| #6 FC_DL_ComplianceRampProfileCalc | PASS+记账（fInPosBand） | **FAIL `R19-NF-IN`** | **记账到期未兑现**；且 R19 升级为三集合后，入参漏判不再允许挂账 |")
A("")
A("> **本席声明**：复裁把 #6/#30 从「PASS+记账」改判 FAIL，不是我改了尺子，"
  "而是 ① 首裁已签发「本轮记账、须同轮补」的承诺，S6 本轮**未执行**；"
  "② R19 口径本轮升级为「入参 ∪ 中间量 ∪ 出口」三集合，#6 正是该口径下的典型缺口；"
  "③ #30 的 livelock 在合法组态下可静默发生（不报码），属功能失效，不能以「不阻断编译」结案。")
A("")
A("## 9.2 七件返修件逐件核验（修对了没 + 有无引入新缺陷）")
A("")
A("| # | 件 | 修对了没 | 是否引入新缺陷（逐条实测） | 判定 |")
A("|---|---|---|---|---|")
A("| 18 | FC_DL_MsaLinearityCalc | **是**。中间量闸 L88-98 覆盖 `_fSxx/_fSxy/_fMeanX/_fMeanY`，出口复检 L109-118 覆盖 "
  "`_fSlope/fIntercept/fPctLin`，两处均把**返回值 + 两个实值出口**写 0.0 后 RETURN | **无**。正常量级无回归："
  "SLOPE=2.0（x=1..5,y=2x+1）→ 2.0 ／ SLOPE=-2 → -2.0 ／ 头部例值 → 0.01（截距 float32 舍入 3e-8，与 0.0 等价）／ 1e-6 级 → 1e-6 ／ 1e19 级 → 1e-19，"
  "**全部 bOk=TRUE、零误判**。投毒：1.84e19 溢出、Inf、NaN、Sxx=0、3.4e38 偏倚 → 5/5 回 0.0+bBad，**NaN/Inf 零直穿**。"
  "三出口写 0.0 只发生在 RETURN 分支，正常路径不受影响 | **PASS** |")
A("| 37 | FC_DL_BissFrameTimeCalc | **是**。频域闸 L65-70（1 kHz~1 GHz、位长 1..4096、ratio>0）+ 五中间量闸 L77-81"
  "（`_fSec/_fUs/_fMs/_fTUs/_fTMs` 全双判）| **无**。区间闸**完整包含** BiSS 合法域 100 kHz~10 MHz："
  "100k→400µs／200k→200µs／500k→80µs／1M→40µs／2.5M→16µs／5M→8µs／10M→4µs，全 bOk=TRUE；"
  "1e-31、1e-32 这两个首裁认定的爆点现被区间闸在除法**之前**拦下（eErr=0E02）。"
  "四时间出口只在故障分支写 T#0MS，正常路径按实算赋值（1MHz 下 tFrame 合法截为 T#0MS，头部 L6-7 已声明亚毫秒走 fFrameUs）→ **不污染** | **PASS** |")
A("| 8 | FC_DL_ImpedanceReversalGuardCalc | **是**。`fRevThr` 已从 L23 单点比较并入 L63-65 双判（含 NaN 自反 + Inf 差值 + `<=0`）| "
  "**无**。正常组态（thr=2.0, dt=0.001）四组实测：稳态 F5→5 不跳／翻转但幅值 1N<2N 不跳／真反冲 F8→5 bTrip=TRUE、计数+1／纯下降不跳 → "
  "**无误跳闸**。异常阈值（0.0／-1.0／NaN／Inf）一律 bTrip=TRUE 且 eErr=1102、bBad=TRUE，"
  "属**注释已声明的保守侧动作（fail-safe）**，非缺陷。`_fDf` 未直闸但经 `_fSlope` 闸(L87)后 RETURN，无泄漏 | **PASS** |")
A("| 10 | FB_DL_ComplianceInsertSeq | **是**。`_nAttempt:=0` 已进撤使能段(L186)、`tonPhase.IN:=FALSE`(L188)、"
  "超时判据改为 `(tonPhase.Q) AND bEnable`(L194) | **无**。真值表 4/4：bEnable=TRUE 时新判据 ≡ 原判据（超时照常触发，**未被时序差永久屏蔽**）；"
  "bEnable=FALSE 时一律屏蔽（虚假超时已消除）。`tonPhase.IN:=FALSE` 为**调用后字段写**，RuSTy 编译通过，且下一拍段 1 由 `tonPhase(IN:=…)` 重算，"
  "**无状态残留**（与 `_bTimerEn` 已因相迁 Idle 变 FALSE 一致，属冗余防御、无副作用） | **PASS** |")
A("| 20 | FB_DL_MsaGrrStudySeq | **是**。`_nPart/_nAppr/_nTrial` 撤使能清(L178-180)、双看门狗 IN 复位(L182-183)、"
  "两条超时判据串 bEnable(L190/L195) | **无**。同 #10 真值表：bEnable=TRUE 时两判据等价原式（漏采 1402 / 相超时 1411-1414 照常触发）。"
  "**遗留（非新引入）**：`_nPlan` 累乘无溢出饱和（L161-163）、`nPartIdx := nPartCnt+1-_nPart` 无溢出保护（L224）→ MINOR 记账 | **PASS** |")
A("| 24 | FC_DL_BinaryToThermometerWord | **是**。满量程分支 `nIdx >= nWidth → nOn := nWidth`(L57-63)，"
  "彻底切断 `nIdx+1` 在 INT_MAX 的回绕通道 | **无**，但 **口径需 S0 裁定**。四边界实测："
  "**nWidth=8**：nIdx=0→`16#0001`（1 个 1）／nIdx=7→`16#00FF`／nIdx=8→`16#00FF`+bSat／nIdx=32767→`16#00FF`+bSat（**不回绕、不空掩码**）；"
  "**nWidth=16**：nIdx=0→`16#0001`／15→`16#FFFF`／16→`16#FFFF`+bSat／32767→`16#FFFF`+bSat。"
  "→ 「满量程→全1」**满足**；**「0→全0」不满足**（实为 `16#0001`）。原因是本族口径为 **n → n+1 个 1**（L5-6 明示、L7 手算例同口径），"
  "且与 #25 解码口径（「连续 1 个数 − 1」，`16#0001`→0）**互逆自洽**，故判**非缺陷**；若 S0 裁定须用标准温度计码（n 个 1），"
  "则 #24 `nOn := nIdx + 1`→`nOn := nIdx` 并同步 #25/#26 与三处头部例值，属**跨 3 件口径变更**，不由本席擅改 | **PASS（口径待裁）** |")
A("| 30 | FB_DL_OneHotSelectorSeq | **部分**。方向-区间一致性闸（L103-110）与 MOD 归一（L140-145）**只解决了一半** | "
  "**是（功能性未生效）**。① 合法降序 `7→0, bDirUp=FALSE`：回绕与饱和两模式**均正常推进**，饱和模式可达 `bDone`（7 步到 0 后置 bDone）→ "
  "**闸不误杀**；顺向组态 MOD 无副作用。② 但**交叉区间 + 回绕**（合法组态，L86-88 组态闸放行）**静默卡死**：nWidth=16 穷举相邻 40 组，"
  "**12 组步数=0、位号冻结在起点**（`7→0 升`、`7→3 升`、`10→7 升`、`3→7 降`、`7→15 降`…），"
  "仅当升序起点恰为 `nWidth-1`、降序起点恰为 `0` 才可推进；`0→15 降` 更退化为在 0↔15 间来回。"
  "根本原因：MOD 只把序号归一进 `[0,nWidth-1]`，**L146 边界判据仍是 `_nIdx > nEndBit` 的线性比较**，"
  "交叉区间首步 `start+1` 即「越界」→ 立即回绕到起点，永不前进，**且不置任何故障码**（静默失效） | **FAIL** |")
A("")
A("## 9.3 仍 FAIL 明细（派 S6，不经 S3）")
A("")
A("### F3 · FC_DL_ComplianceRampProfileCalc — `R19-NF-IN`（入参非有限闸缺失）")
A("")
A("| 项 | 内容 |")
A("|---|---|")
A("| 文件 | `C:\\Library\\DL_Motion\\FC_DL_ComplianceRampProfileCalc.st` |")
A("| 行号 | 声明 **L25** ／ 非有限闸 **L48-55（缺 fInPosBand）** ／ 组态闸 **L60（仅 `< 0.0`）** ／ 使用点 **L100** |")
A("| 错误码 | `R19-NF-IN`（REAL 入参未做 NaN 自反 + Inf 差值双判） |")
A("| L1/L2 | 均 PASS —— 编译闸不可能捕获（语义级） |")
A("| 危害方向 | **非安全侧**：`fInPosBand = +Inf` 时 `ABS(fTarget - _fOut) <= +Inf` **恒真** → `bInPos` 恒为 TRUE，"
  "上层据到位标志可提前进入下一动作（误报到位） |")
A("| 现状 | 首裁已列「本轮记账、须同轮补」，S6 本轮**未改**（mtime 仍为 00:30:43） |")
A("")
A("**最小修法**（把 fInPosBand 并入既有 L48-55 双判，3 行）：")
A("```st")
A("(* 在 L54 之后、L55 的 THEN 之前追加两项条件 *)")
A("   OR (fInPosBand <> fInPosBand) OR ((fInPosBand - fInPosBand) <> 0.0) THEN")
A("(* 说明：L47 已是 IF 起始，L55 为 THEN，故只在 OR 序列末尾追加一行即可；")
A("   故障分支沿用现有 L56-58 的 eErr:=16#0004_0E01 / bBad:=TRUE / RETURN，出口已是 0.0 安全值 *)")
A("```")
A("")
A("### F4 · FB_DL_OneHotSelectorSeq — `R146-LIVELOCK`（交叉区间回绕静默卡死）")
A("")
A("| 项 | 内容 |")
A("|---|---|")
A("| 文件 | `C:\\Library\\DL_Base\\FB_DL_OneHotSelectorSeq.st` |")
A("| 行号 | 环形标志 **L103-110** ／ MOD 归一 **L140-145** ／ **根因：边界判据 L146** |")
A("| 错误码 | `R146-LIVELOCK`（保护/功能不可判或原地打转，且不置故障） |")
A("| L1/L2 | 均 PASS —— 纯运行时行为，编译不可见 |")
A("| 复现组态 | `nStartBit=7, nEndBit=3, nWidth=16, bWrap=TRUE, bDirUp=TRUE` → 轨迹恒定 `7,7,7,…`，`nStepCnt=0`，"
  "`wOneHot` 冻结在 bit7，`bAtBound` 每拍脉冲，`bFault=FALSE`、`uCode` 无故障码 |")
A("| 穷举结论 | nWidth=16 相邻组态 40 组中 **12 组卡死**，全部命中「交叉区间（方向与起止序相反）+ 回绕」；"
  "顺向区间与饱和模式**均正常** |")
A("| 与首裁关系 | 首裁已判为记账项「方向-区间不一致可 livelock」；S6 本轮加的 `_bRing`/MOD **未解决**该组态（不是新引入，是**修复未生效**） |")
A("")
A("**根因**：MOD 只把序号落回 `[0, nWidth-1]`，但 L146 仍用线性比较判边界。交叉区间升序时 `start+1 > nEndBit` 立刻成立 → "
  "`_nIdx := nStartBit` 立即回绕 → 永不推进。**必须在环形模式下改为「到达终点后继」才回绕**。")
A("")
A("**最小修法**（只加 1 个临时变量 + 1 个判据，不动其余逻辑；`VAR` 段加 `nStop : INT; _bBound : BOOL;`）：")
A("```st")
A("(* 替换 L146 的 IF 头，其余 CASE 分支体保持原样 *)")
A("IF _bRing THEN")
A("    IF bDirUp THEN")
A("        nStop := nEndBit + N_STEP_ONE;              // 终点后继 / successor of end bit")
A("        IF nStop > (nWidth - 1) THEN")
A("            nStop := N_BIT_MIN;                     // 环回 0 / ring back to zero")
A("        END_IF;")
A("    ELSE")
A("        nStop := nEndBit - N_STEP_ONE;")
A("        IF nStop < N_BIT_MIN THEN")
A("            nStop := nWidth - 1;                    // 环回 nWidth-1 / ring back to top")
A("        END_IF;")
A("    END_IF;")
A("    _bBound := (_nIdx = nStop);                     // 走完整环才回绕 / wrap only after full ring")
A("ELSE")
A("    _bBound := ((bDirUp) AND (_nIdx > nEndBit)) OR ((NOT bDirUp) AND (_nIdx < nEndBit));")
A("END_IF;")
A("IF _bBound THEN")
A("(* 以下沿用原 L147-158 的 bWrap 二选一分支不变 *)")
A("```")
A("> 预期：`7→3 升` 轨迹变 `7,8,…,15,0,1,2,3,7,…`；`0→15 降` 变 `0,15,14,…,1,0,…`（不再只跑 0↔15）；"
  "顺向组态与饱和模式行为**零变更**。")
A("")
A("## 9.4 R19 三集合覆盖率统计（本轮口径升级后的核心指标）")
A("")
A("> 口径：对每件把 **①REAL/LREAL 入参 ②本拍 REAL/LREAL 中间量 ③REAL/LREAL 出口（含函数返回值）** "
  "三集合**逐个列名**，确认每一名都受非有限闸覆盖，或能证明其下游通道已被闸、无泄漏路径。"
  "**只闸入参的判不完整**（S6 自述这是本轮 5/7 件的共同根因）。")
A("")
A("| 统计项 | 结果 |")
A("|---|---|")
A("| 全批件数 | 40 |")
A("| 含 REAL/LREAL（R19 适用） | **21 件**："
  "#1 #2 #3 #4 #5 #6 #7 #8 #9 #10 #11 #12 #13 #14 #15 #16 #17 #18 #19 #29 #37 |")
A("| R19 N/A（无 REAL/LREAL） | 19 件 |")
A("| **三集合无泄漏（判定做全）** | **20 / 21 件** ← **唯一不达标：#6（入参 fInPosBand 缺闸）** |")
A("| 其中「三集合逐名直闸」 | 4 / 21 件（#4 #11 #13 #15） |")
A("| 其中「结构间接覆盖」（下游闸／clamp／数学有界，无泄漏） | 16 / 21 件 |")
A("")
A("**逐件三集合底稿（仅列不满足「逐名直闸」的量及其兜底机制）**")
A("")
A("| 件 | 入参缺闸 | 中间量未直闸 → 兜底 | 出口未直闸 → 兜底 | 结论 |")
A("|---|---|---|---|---|")
A("| #1 ImpedancePosCorrCalc | — | `_fNum/_fK` → `_fCorr` 闸 L70 | — | 无泄漏 |")
A("| #2 ImpedanceParamCalc | — | `_fC` → L90 clamp（Inf→fDampMax；NaN 需 0*Inf，fMass>0 已闸不可达） | — | 无泄漏（记账） |")
A("| #3 AdmittanceFilterStep | — | `_fA/_fDen` → `_fDen<=0` 闸 L88；`_fVelPrevSi` → `_fVelSi` 闸 L95 | `_fVel` → L102-110 clamp | 无泄漏（记账） |")
A("| #4 ContactDetectHystCalc | — | 无中间量 | 无实值出口 | **全** |")
A("| #5 ContactStiffnessEstCalc | `fStiffMin/fStiffMax`（NaN 被 `NOT(fMax>fMin)` 覆盖，`fMax=Inf` 无害） | `_fDf/_fDx/_fStiff` → `_fK` 闸 L96 + 值域闸 L103 | `fStiff` ← `_fStiff`（有界加权均值） | 无泄漏（记账） |")
A("| **#6 ComplianceRampProfileCalc** | **`fInPosBand` ★缺** | `_fStepMax/_fDelta/_fOut` → `_fOut` 闸 L85 | — | **★泄漏（FAIL）** |")
A("| #7 ComplianceOffsetLimitCalc | — | `_fOffset/_fVel` → 包络/限速 clamp 有界 | — | 无泄漏 |")
A("| #8 ImpedanceReversalGuardCalc | — | `_fDf` → `_fSlope` 闸 L87 | `fSlope` ← `_fSlope` | 无泄漏 |")
A("| #9 AssemblyTiltFromTorqueCalc | — | `_fRadX/_fRadY` → `_fDegX/_fDegY` 闸 L75-76 | `fTiltX/fTiltY` ← 上；`fTiltMag` 闸 L86 | 无泄漏 |")
A("| #10 ComplianceInsertSeq | — | `K_FORCE_STEP` 为常量非闸对象 | `fForceCmd` ← `_fForceCmd` 闸 L219 | **全** |")
A("| #11 MsaRepeatabilityCalc | — | — | — | **全** |")
A("| #12 MsaReproducibilityCalc | — | `_fTerm` → `_fRad` 闸 L54；`_fAv=SQRT(有限非负)` 有界 | — | 无泄漏 |")
A("| #13 MsaGrrRatioCalc | — | — | — | **全** |")
A("| #14 MsaPartVariationCalc | `afK3Tab`（元素经 `_fK3` 闸 L63） | — | — | 无泄漏 |")
A("| #15 MsaTotalVariationCalc | — | — | — | **全** |")
A("| #16 MsaNdcCalc | — | — | `fNdcRaw` ← `_fV` 闸 L49 | 无泄漏 |")
A("| #17 MsaBiasCalc | — | `_fSe` → `fTStat` 闸 L61-63 | — | 无泄漏 |")
A("| #18 MsaLinearityCalc | `afRef/afBias`（元素逐个闸 L63-70） | `_fSumX/_fSumY/_fDx` → `_fMeanX/_fSxx/_fSxy` 闸 L88-91 | — | 无泄漏 |")
A("| #19 MsaStabilityChk | `afMean`（元素在循环内闸 L67） | `_fDrift` 闸 L77 | — | 无泄漏 |")
A("| #29 BitDensityCalc | — | `_fDen` → 宽度域闸 1..16 保证 ≥1 | `_fDen2` 闸 L58 | 无泄漏 |")
A("| #37 BissFrameTimeCalc | — | `K_*` 为常量非闸对象 | `fFrameUs/fTimeUs` ← `_fUs/_fTUs` 闸 L77-81 | **全（本轮已补齐）** |")
A("")
A("> **机检假阴性说明（透明披露）**：本席的三集合底稿先用脚本按 `(X<>X)` 文本模式粗筛，"
  "该模式**无法识别数组下标形式** `(afRef[nI] <> afRef[nI])` 与**经中间量闸的出口** `fSlope := _fSlope`，"
  "故脚本初稿会误报 #14/#18/#19（数组）与 #8/#10/#37（出口）为「未闸」。**上述表格已逐件读源码人工澄清**，"
  "脚本仅作底稿（`_r19_coverage_r96.py`），最终归类由本席人工复核认定。")
A("")
A("## 9.5 出口闸与枚举唯一性复核")
A("")
A("| 项 | 结果 |")
A("|---|---|")
A("| `OUT_NO_ASSIGN`（VAR_OUTPUT 从未赋值） | **0 件**（40/40 通过 `dl_gate` 出口交叉核对） |")
A("| 故障分支是否把实值出口改写为安全值 | **40/40 合规**。7 件返修件全部在新增故障分支里显式写 0.0（#18 L94-96/L114-116 ｜ #37 L84-87 ｜ #8 L71 ｜ #10 L220 ｜ #37 四时间出口 L84-87） |")
A("| 4 个新枚举全库唯一 | **4 / 4 DEF=1**（全库 2121 个 .st 逐文件统计）：`E_DL_ComplInsertPhase`→`FB_DL_ComplianceInsertSeq.st` ｜ `E_DL_MsaGrrStudyPhase`→`FB_DL_MsaGrrStudySeq.st` ｜ `E_DL_OneHotSelPhase`→`FB_DL_OneHotSelectorSeq.st` ｜ `E_DL_SsiReadPhase`→`FB_DL_SsiReadSeq.st` |")
A("| R23 量纲回代（7 件返修件头部手算例） | **7/7 一致**：#18 →0.01/0.0/1.0%（float32 截距 3e-8 与 0 等价）｜#37 →40µs/60µs/T#0MS ｜#8 →slope −300、bTrip=TRUE、计数+1 ｜#24 →`16#000F`/`16#F000`/`16#00FF`+bSat；#10/#20/#30 头部无算例，改由状态机轨迹核验 |")
A("")
A("## 9.6 负向对照（本轮新建 6 样本，闸有效性自证）")
A("")
A("样本置于 `_Staging_Raw/2026-11-29/_neg3`（**未触碰任何业务件**），全部走真实 L2 `--no-cache`：")
A("")
A("| # | 投毒手法 | 期望 | L1 | L2 实测 | 命中 |")
A("|---|---|---|---|---|---|")
A("| N1 | 缺 `END_METHOD` | E006/E007 | BLOCK `SYN_CROSS_END` L11 | `E006 Missing expected Token [KeywordEndMethod]` | ✅ |")
A("| N2 | 未声明符号 `_bGhost` | E048 | BLOCK `F_DECL_MISSING` | `E048 Could not resolve reference to _bGhost` | ✅ |")
A("| N3 | 缺 `END_IF` | E006 | BLOCK | `E006 Missing expected Token [KeywordEndIf, KeywordElseIf, KeywordElse]` | ✅ |")
A("| N4 | 缺 `END_VAR` | E007 | BLOCK | `E007 Unexpected token: expected KeywordEndVar but found 'VAR_OUTPUT'` | ✅ |")
A("| N5 | 单 token 污染 `FUNCTION_BLOCK`→`FUNTION_BLOCK` | E007 | BLOCK | `E007 Unexpected token: expected StartKeyword but found FUNTION_BLOCK` | ✅ |")
A("| N6 | 运行期 NaN 直穿出口（语法全合法） | — | 放行 | `PASS`（未捕获） | ⭕ **已知盲区，符合预期** |")
A("")
A("**命中率：5 / 5 = 100%**（可编译判定类）。N6 为编译器能力边界（运行期数据流语义不可静态判定），"
  "**这正是本席坚持逐件人工过 R19 三集合的理由**：L2 全绿 ≠ 安全。")
A("")
A("## 9.7 系统性发现（本轮）")
A("")
A("### ① 「记账」机制无闭环，导致 2 件带病入库（**流程性 MAJOR**）")
A("- 首裁对 9 件签发「不阻断但须同轮补」的记账，S6 只做了 7 件里的 5 件半；**#6 完全未做、#30 做了但未生效**。")
A("- 后果：若本席沿用首裁口径放行，这两件的缺陷将随「PASS」进入 registry，且此后无人再查。")
A("- **建议 S0**：把记账项写入 `_Staging_Raw` 的机器可读待办（含件名+码+行号），返修轮**以该待办为唯一验收清单**，"
  "未清项自动落 FAIL，杜绝「口头记账」。")
A("")
A("### ② R19 三集合口径下，16/21 件靠「间接覆盖」（**规范缺口，非阻断**）")
A("- 仅 4 件做到逐名直闸；16 件依赖「下游闸 / clamp / 数学有界」保证无泄漏。本轮虽判无泄漏，"
  "但**可读性与可审计性差**：审阅者必须自己推「Inf 会不会传到下一个量」。")
A("- **建议**：把「含 `*` `/` `SQRT` `MOD` 的实值出口必经一次结果双判」写进库规范，"
  "并给 `dl_gate.py` 加静态锚点（检出 `X := A * B;` 后 3 行内无 `(X<>X)` 即 WARN）。")
A("")
A("### ③ `dl_gate.py --numeric` 至今**未实现**（工具缺口，连续两轮披露）")
A("- 人格文件与本轮派单均引用 `dl_gate.py --numeric` 做 L3 数值回代，但源码 `grep -c numeric` = **0**，argparse 无此选项。")
A("- 本轮 L3 由本席自建数值台 `_l3_numeric_r96.py` 完成（用 `struct` 把每次运算量化为 binary32，"
  "忠实复现「有限但过大 → Inf」），覆盖 #18/#37/#8/#24/#30 与 6 项交叉验证，**全部可复现**。")
A("- **建议**：要么实现 `--numeric`（把本轮数值台并入），要么修正人格文件措辞，避免后续席次以「无工具」为由跳过 L3。")
A("")
A("### ④ 边界值数值回代必须成为 S6 提交前的自检项（**方法学**）")
A("- 本轮两处「看起来修好了」实为无效修复：#24 的 `nIdx+1` 回绕（修对了）／#30 的 MOD 归一（**修错了方向**，"
  "归一没有配边界判据改造）。若 S6 提交前跑一遍边界穷举（INT_MAX / 交叉区间 / 1e-31），可当场发现。")
A("- **建议**：S6 交付模板加一栏「本件边界值实算表」，与本席 L3 台对齐。")
A("")
A("## 9.8 最终可入库清单")
A("")
A("**38 / 40 可入库**（`EXEMPT` 0，`未验证` 0）。")
A("")
A("| 类别 | 件数 | 件名 |")
A("|---|---:|---|")
A("| **✅ 可入库** | **38** | FC_DL_ImpedancePosCorrCalc ｜ FC_DL_ImpedanceParamCalc ｜ FC_DL_AdmittanceFilterStep ｜ FC_DL_ContactDetectHystCalc ｜ FC_DL_ContactStiffnessEstCalc ｜ FC_DL_ComplianceOffsetLimitCalc ｜ FC_DL_ImpedanceReversalGuardCalc ｜ FC_DL_AssemblyTiltFromTorqueCalc ｜ FB_DL_ComplianceInsertSeq ｜ FC_DL_MsaRepeatabilityCalc ｜ FC_DL_MsaReproducibilityCalc ｜ FC_DL_MsaGrrRatioCalc ｜ FC_DL_MsaPartVariationCalc ｜ FC_DL_MsaTotalVariationCalc ｜ FC_DL_MsaNdcCalc ｜ FC_DL_MsaBiasCalc ｜ FC_DL_MsaLinearityCalc ｜ FC_DL_MsaStabilityChk ｜ FB_DL_MsaGrrStudySeq ｜ FC_DL_OneHotEncodeWord ｜ FC_DL_OneHotDecodeWord ｜ FC_DL_OneHotMultiChk ｜ FC_DL_BinaryToThermometerWord ｜ FC_DL_ThermometerToBinaryWord ｜ FC_DL_ThermometerMonoChk ｜ FC_DL_OneHotStairPairCalc ｜ FC_DL_OneHotStepShift ｜ FC_DL_BitDensityCalc ｜ FC_DL_SsiFrameParityCalc ｜ FC_DL_SsiFrameAssemble ｜ FC_DL_SsiPosFieldExtract ｜ FC_DL_SsiBitLenValidChk ｜ FC_DL_SsiPosJumpChk ｜ FC_DL_BissCrc6Calc ｜ FC_DL_BissFrameTimeCalc ｜ FC_DL_SsiTurnSplitCalc ｜ FC_DL_BissAckBitChk ｜ FB_DL_SsiReadSeq |")
A("| **❌ 隔离，不得写入 registry / JSONL** | **2** | **FC_DL_ComplianceRampProfileCalc**（`R19-NF-IN`，L48-55/L60/L100）｜ **FB_DL_OneHotSelectorSeq**（`R146-LIVELOCK`，L103-110/L140-145/L146） |")
A("")
A("## 9.9 复裁可复现命令（每个数字均可重跑）")
A("")
A("```bash")
A("# L1 全量（含判据回归）")
A("python C:/Library/_tools/dl_gate.py --selftest          # → SELFTEST PASS（10 反例 + 5 正例）")
A("python -c \"import sys;sys.path.insert(0,'C:/Library/_tools');import dl_gate,json,os;"
  "reg=dl_gate.load_registry_index();"
  "T=json.load(open('C:/Library/_Staging_Raw/2026-11-29/r96_targets.json',encoding='utf-8'));"
  "[print(json.dumps(dl_gate.gate_file(os.path.join('C:/Library',x['category'],x['name']+'.st'),reg),ensure_ascii=False)) "
  "for x in T]\" > _l1_r96_recheck.json")
A("")
A("# L2 串行真编译（严禁 --jobs>1；--no-cache 强制重建接口预筛）")
A("python C:/Library/_tools/l2_check.py --no-cache \\")
A("  --out C:/Library/_Staging_Raw/2026-11-29/_l2_r96_recheck.json \\")
A("  $(tr -d '\\r' < C:/Library/_Staging_Raw/2026-11-29/_l2_cmd_recheck.txt)")
A("#   实测输出：接口预筛 可用 22/排除 0 | 并行 1 进程 | 缓存 重建 → PASS=40 FAIL=0 TOTAL=40")
A("")
A("# L3 数值回代（dl_gate.py 无 --numeric，本席自建台）")
A("python C:/Library/_Staging_Raw/2026-11-29/_l3_numeric_r96.py")
A("python C:/Library/_Staging_Raw/2026-11-29/_r19_coverage_r96.py   # 三集合机检底稿")
A("")
A("# 负向对照（本轮 6 样本）")
A("python C:/Library/_tools/l2_check.py --no-cache --batch-dir C:/Library/_Staging_Raw/2026-11-29/_neg3")
A("```")
A("")
A("**本轮副产物**：`_l1_r96_recheck.json` ｜ `_l2_r96_recheck.json` ｜ `_l2_cmd_recheck.txt` ｜ "
  "`_l3_numeric_r96.py` ｜ `_r19_coverage_r96.py` ｜ `_neg3/`（6 个投毒样本）")
A("")
A("## 9.10 复裁过程中的工具调用事故（透明披露）")
A("")
A("首次 L2 复裁出现 `39 FAIL / 错误码全空 / 总耗时 7s`（首裁 15.8s）。**未采信该结果**，先做诊断：")
A("根因为**本席自身命令构造缺陷** —— 用 `open(...,'w')` 写出文件清单，Windows 换行转为 `CRLF`，"
  "`cat` 把尾随 `\\r` 带入文件名，`plc.exe` 找不到文件而返回 rc=1 且无 stderr（第 40 行无尾随换行故唯一 PASS）。")
A("修正为 `newline='\\n'` + `tr -d '\\r'` 后重跑得 **40/40 PASS**。")
A("**教训**：闸门席的输出一旦异常（耗时骤降 + 错误码为空），必须先证明工具可用，再下结论 —— "
  "否则会把工具故障误报成 39 件代码缺陷。该事故与业务代码无关，未污染任何判定。")
A("")
A("---")
A("")
A("*本节由 S4 编译闸门官复裁出具：L1/L2/L3 全部真跑，L2 串行 `--no-cache` 无一条缓存命中计入 PASS；"
  "未修改任何业务代码；两处 FAIL 只报不修。*")

with open(MD, "a", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(md) + "\n")

# ---- JSON ----
d = json.load(open(JS, encoding="utf-8"))
recheck = []
for no, name, cat, l1, l2, l3, v, code, note, act in rows:
    recheck.append({"no": no, "name": name, "category": cat, "l1": l1, "l2": l2, "l3": l3,
                    "verdict": v, "code": code, "note": note, "action": act,
                    "key7": name in KEY7})
d["recheck"] = {
    "ts": "2026-11-29",
    "scope": "全部 40 件（重点 7 件 S6 返修件 + 33 件波及面确认）",
    "l2_mode": "serial jobs=1, --no-cache (interface prescreen cache REBUILT; zero cached PASS reused)",
    "l2_cmd": "python C:/Library/_tools/l2_check.py --no-cache --out _l2_r96_recheck.json $(tr -d '\\r' < _l2_cmd_recheck.txt)",
    "l1": {"checked": 40, "pass": 40, "block": 0, "major": 0},
    "l2": {"checked": 40, "pass": 40, "fail": 0, "unverified": 0, "exempt": 0},
    "l3": {"checked": 40, "pass": 38, "fail": 2, "failing": ["FC_DL_ComplianceRampProfileCalc:R19-NF-IN",
                                                             "FB_DL_OneHotSelectorSeq:R146-LIVELOCK"]},
    "r19_three_set": {"real_files": 21, "no_leak": 20, "leak": 1, "leak_item": "FC_DL_ComplianceRampProfileCalc:fInPosBand",
                      "direct_full_gate": 4, "indirect_covered": 16, "na": 19},
    "enum_uniqueness": {"E_DL_ComplInsertPhase": 1, "E_DL_MsaGrrStudyPhase": 1,
                        "E_DL_OneHotSelPhase": 1, "E_DL_SsiReadPhase": 1},
    "out_no_assign": 0,
    "r23_header_recalc": "7/7 一致（#10/#20/#30 头部无算例，改用状态机轨迹核验）",
    "negctl": {"samples": 6, "poison_hit": 5, "hit_rate": "5/5 = 100%",
               "known_blind": "N6 运行期 NaN 直穿（编译器能力边界，符合预期）"},
    "new_defect_from_fix": {
        "introduced": [],
        "fix_ineffective": ["FB_DL_OneHotSelectorSeq: 环形 MOD 归一未配边界判据改造，交叉区间+回绕 12/20 组态静默卡死"],
        "unfulfilled_ledger": ["FC_DL_ComplianceRampProfileCalc: fInPosBand 记账未执行"],
        "verified_ok": ["FC_DL_MsaLinearityCalc", "FC_DL_BissFrameTimeCalc", "FC_DL_ImpedanceReversalGuardCalc",
                        "FB_DL_ComplianceInsertSeq", "FB_DL_MsaGrrStudySeq", "FC_DL_BinaryToThermometerWord"]},
    "tool_incident": ("首轮 L2 复裁因本席命令清单 CRLF 产生 39 假 FAIL（错误码全空、耗时 7s）；"
                      "已诊断并重跑得 40/40，未采信异常结果"),
    "results": recheck,
}
d["final"] = {
    "round": "R96", "date": "2026-11-29", "stage": "recheck(final)",
    "total": 40, "pass": npass, "fail": nfail, "exempt": 0, "unverified": 0,
    "layered": {"l1": "40/40", "l2": "40/40", "l3": "38/40"},
    "verdict": "BLOCK-PARTIAL",
    "entryable": [r[1] for r in rows if r[6] == "PASS"],
    "quarantine": [{"name": r[1], "code": r[7], "note": r[8]} for r in rows if r[6] != "PASS"],
    "next": "38 件按本表入库；2 件隔离并派 S6（不经 S3）；修完回本席 --no-cache 复裁",
}
json.dump(d, open(JS, "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=1)
print("md appended, json updated")
print("PASS=%d FAIL=%d" % (npass, nfail))
print("FAIL 件:", [r[1] for r in rows if r[6] != "PASS"])
