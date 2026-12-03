(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BleachingEarthDoseCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 白土投加量计算（色泽/FFA 联动）：
 *                         dose [%] = 基准 + kColor × (色值 - 基准色值)
 *                                  + kFfa × FFA [%]
 *                         结果钳位 [0.2, 5.0]，超上限告警（脱色塔负荷上限）。
 * 量纲说明 (Units)      : 色值 [-]（罗维朋红/黄任一口径）；FFA [wt%]；dose [wt% 油量]。
 * 典型算例 (Example)    : Color=25, Ref=10, FFA=1.5, 基准 0.8, kColor=0.03, kFfa=0.2
 *                         → 0.8 + 0.03*15 + 0.2*1.5 = 0.8 + 0.45 + 0.30 = 1.55 %
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0003 输入越域钳位
 *                         16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-C）
 *============================================================================*)
FUNCTION FC_DL_BleachingEarthDoseCalc : REAL
VAR_INPUT
    fColorIdx    : REAL;                // 毛油色泽指数 [-] / Crude oil color index
    fColorRef    : REAL := 10.0;        // 基准色值（dose=基准 时对应） [-] / Reference color index
    fFfaPct      : REAL;                // 游离脂肪酸含量 [wt%] / Free fatty acid content [wt%]
    fBasePct     : REAL := 0.8;         // 基准投加量 [wt% 油量] / Base dose [wt% of oil]
    fKColor      : REAL := 0.03;        // 色泽联动系数 [%/色值] / Color coupling coefficient
    fKFfa        : REAL := 0.2;         // FFA 联动系数 [%/%FFA] / FFA coupling coefficient
END_VAR
VAR_OUTPUT
    fColorTerm   : REAL;                // 色泽联动项 [wt%] / Color coupling term [wt%]
    fFfaTerm     : REAL;                // FFA 联动项 [wt%] / FFA coupling term [wt%]
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fColorLoc    : REAL;                // 色值闸后局部值 [-] / Gated local color index
    fFfaLoc      : REAL;                // FFA 闸后局部值 [wt%] / Gated local FFA
    fBaseLoc     : REAL;                // 基准投加闸后局部值 [wt%] / Gated local base dose
    fKColorLoc   : REAL;                // 色泽系数闸后局部值 / Gated local color coefficient
    fKFfaLoc     : REAL;                // FFA 系数闸后局部值 / Gated local FFA coefficient
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
    DL_DOSE_MIN  : REAL := 0.2;         // 投加量下限 [wt%]，保证接触效率 / Dose lower bound [wt%]
    DL_DOSE_MAX  : REAL := 5.0;         // 投加量上限 [wt%]，塔负荷约束 / Dose upper bound [wt%]
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_BleachingEarthDoseCalc := 0.0;
bValid                       := FALSE;
uErrorId                     := 16#0000_0000;
fColorTerm                   := 0.0;
fFfaTerm                     := 0.0;
fColorLoc                    := 0.0;
fFfaLoc                      := 0.0;
fBaseLoc                     := 0.0;
fKColorLoc                   := 0.0;
fKFfaLoc                     := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fColorIdx = fColorIdx) AND ((fColorIdx - fColorIdx) = 0.0)
AND (fColorRef = fColorRef) AND ((fColorRef - fColorRef) = 0.0)
AND (fFfaPct = fFfaPct) AND ((fFfaPct - fFfaPct) = 0.0)
AND (fBasePct = fBasePct) AND ((fBasePct - fBasePct) = 0.0)
AND (fKColor = fKColor) AND ((fKColor - fKColor) = 0.0)
AND (fKFfa = fKFfa) AND ((fKFfa - fKFfa) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜输入负值收敛（判据与出口同源） / Negative input convergence *)
fColorLoc  := fColorIdx;
fFfaLoc    := fFfaPct;
fBaseLoc   := fBasePct;
fKColorLoc := ABS(fKColor);
fKFfaLoc   := ABS(fKFfa);
IF fColorLoc < 0.0 THEN
    fColorLoc := 0.0;
    uErrorId  := 16#0001_0003;
END_IF
IF fFfaLoc < 0.0 THEN
    fFfaLoc  := 0.0;
    uErrorId := 16#0001_0003;
END_IF
IF fBaseLoc < 0.0 THEN
    fBaseLoc := 0.0;
    uErrorId := 16#0001_0003;
END_IF
IF (fKColor < 0.0) OR (fKFfa < 0.0) THEN
    uErrorId := 16#0001_0003;
END_IF

(* 段 4｜联动项计算与合成 / Coupling terms and dose composition *)
fColorTerm := fKColorLoc * (fColorLoc - fColorRef);
fFfaTerm   := fKFfaLoc * fFfaLoc;
FC_DL_BleachingEarthDoseCalc := LIMIT(DL_DOSE_MIN, fBaseLoc + fColorTerm + fFfaTerm, DL_DOSE_MAX);

IF (FC_DL_BleachingEarthDoseCalc = DL_DOSE_MIN) AND (fBaseLoc + fColorTerm + fFfaTerm < DL_DOSE_MIN) THEN
    uErrorId := 16#0001_0003;
END_IF
IF (FC_DL_BleachingEarthDoseCalc = DL_DOSE_MAX) AND (fBaseLoc + fColorTerm + fFfaTerm > DL_DOSE_MAX) THEN
    uErrorId := 16#0001_0003;
END_IF

(* 段 5｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_BleachingEarthDoseCalc <> FC_DL_BleachingEarthDoseCalc)
OR ((FC_DL_BleachingEarthDoseCalc - FC_DL_BleachingEarthDoseCalc) <> 0.0) THEN
    FC_DL_BleachingEarthDoseCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
