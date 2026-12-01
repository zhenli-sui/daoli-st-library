(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OilSeedExtractionYieldCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 浸出出油率计算（由入料含油与粕残油反算）：
 *                         出油率（占料） [%] = 入料含油 - 粕残油
 *                         浸出回收率   [%] = (含油 - 残油) / 含油 × 100
 *                         残油 > 含油 时数据倒挂，出油率归 0 并告警。
 * 量纲说明 (Units)      : 含油/残油 [wt% 干基]；出油率 [wt%]；回收率 [%]。
 * 典型算例 (Example)    : 含油 40 %, 残油 1.0 %
 *                         → 出油率 = 39.0 %；回收率 = 39/40*100 = 97.5 %
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 含油无效(≤0)
 *                         16#0001_0003 残油>含油倒挂钳位 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-C）
 *============================================================================*)
FUNCTION FC_DL_OilSeedExtractionYieldCalc : REAL
VAR_INPUT
    fOilInPct    : REAL;                // 入料含油率 [wt% 干基]，典型 18~45 / Feed oil content [wt%]
    fResOilPct   : REAL;                // 粕残油率 [wt% 干基]，典型 0.5~1.5 / Residual oil in meal [wt%]
END_VAR
VAR_OUTPUT
    fRecoveryPct : REAL;                // 浸出回收率 [%] / Extraction recovery [%]
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fOilLoc      : REAL;                // 含油率闸后局部值 [wt%] / Gated local oil content
    fResLoc      : REAL;                // 残油率闸后局部值 [wt%] / Gated local residual oil
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_OilSeedExtractionYieldCalc := 0.0;
bValid                           := FALSE;
uErrorId                         := 16#0000_0000;
fRecoveryPct                     := 0.0;
fOilLoc                          := 0.0;
fResLoc                          := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fOilInPct = fOilInPct) AND ((fOilInPct - fOilInPct) = 0.0)
AND (fResOilPct = fResOilPct) AND ((fResOilPct - fResOilPct) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜含油率域闸：分母侧，≤0 拒算（除零防护） / Oil content domain gate *)
IF fOilInPct <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜输入负值收敛（判据与出口同源） / Negative input convergence *)
fOilLoc := fOilInPct;
fResLoc := fResOilPct;
IF fResLoc < 0.0 THEN
    fResLoc  := 0.0;
    uErrorId := 16#0001_0003;
END_IF

(* 段 5｜出油率与回收率计算 / Yield and recovery computation *)
FC_DL_OilSeedExtractionYieldCalc := fOilLoc - fResLoc;

IF FC_DL_OilSeedExtractionYieldCalc < 0.0 THEN
    FC_DL_OilSeedExtractionYieldCalc := 0.0;
    uErrorId := 16#0001_0003;
END_IF

fRecoveryPct := FC_DL_OilSeedExtractionYieldCalc / fOilLoc * 100.0;

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_OilSeedExtractionYieldCalc <> FC_DL_OilSeedExtractionYieldCalc)
OR ((FC_DL_OilSeedExtractionYieldCalc - FC_DL_OilSeedExtractionYieldCalc) <> 0.0) THEN
    FC_DL_OilSeedExtractionYieldCalc := 0.0;
    fRecoveryPct := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
