(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MistEliminatorDpCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 除雾器压差结垢趋势折算 [%]：
 *                         trend = (DpAct - DpClean) / (DpFoul - DpClean) * 100
 *                         0 % = 干净基准压差，100 % = 达到清洗判据压差，
 *                         超出 100 % 表示已超过清洗判据，钳位保留并告警。
 * 量纲说明 (Units)      : 压差 [Pa]；趋势 [%]。
 * 典型算例 (Example)    : Act=375, Clean=150, Foul=600
 *                         → (375-150)/(600-150)*100 = 225/450*100 = 50.0 %
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0002_0001 压差组态无效
 *                         （Clean≥Foul 或 Foul≤Clean，区间为零/负）｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-A）
 *============================================================================*)
FUNCTION FC_DL_MistEliminatorDpCalc : REAL
VAR_INPUT
    fDpActPa     : REAL;                // 实测除雾器压差 [Pa] / Measured mist eliminator differential pressure [Pa]
    fDpCleanPa   : REAL := 150.0;       // 干净基准压差 [Pa] / Clean baseline differential pressure [Pa]
    fDpFoulPa    : REAL := 600.0;       // 清洗判据压差 [Pa] / Wash-trigger differential pressure [Pa]
END_VAR
VAR_OUTPUT
    fDpRisePa    : REAL;                // 压差升幅 Act-Clean [Pa] / Pressure rise above baseline [Pa]
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fActLoc      : REAL;                // 实测压差闸后局部值 [Pa] / Gated local measured pressure
    fSpanPa      : REAL;                // 标定压差区间 Foul-Clean [Pa] / Calibration span [Pa]
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_MistEliminatorDpCalc := 0.0;
bValid                     := FALSE;
uErrorId                   := 16#0000_0000;
fDpRisePa                  := 0.0;
fActLoc                    := 0.0;
fSpanPa                    := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fDpActPa = fDpActPa) AND ((fDpActPa - fDpActPa) = 0.0)
AND (fDpCleanPa = fDpCleanPa) AND ((fDpCleanPa - fDpCleanPa) = 0.0)
AND (fDpFoulPa = fDpFoulPa) AND ((fDpFoulPa - fDpFoulPa) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜标定区间域闸：Foul-Clean ≤0 时折算无意义，拒算（除零防护） / Span domain gate *)
fSpanPa := fDpFoulPa - fDpCleanPa;
IF fSpanPa <= DL_FLOAT_EPS THEN
    uErrorId := 16#0002_0001;
    RETURN;
END_IF

(* 段 4｜压差升幅与趋势折算（判据与出口同源 fActLoc） / Rise and trend computation *)
fActLoc   := fDpActPa;
fDpRisePa := fActLoc - fDpCleanPa;
FC_DL_MistEliminatorDpCalc := fDpRisePa / fSpanPa * 100.0;

(* 段 5｜越界收敛：低于基准归 0（低于干净状态按 0 报），超过清洗判据钳 100 并告警 / Range convergence *)
IF FC_DL_MistEliminatorDpCalc < 0.0 THEN
    FC_DL_MistEliminatorDpCalc := 0.0;
END_IF
IF FC_DL_MistEliminatorDpCalc > 100.0 THEN
    FC_DL_MistEliminatorDpCalc := 100.0;
    uErrorId := 16#0001_0003;
END_IF

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_MistEliminatorDpCalc <> FC_DL_MistEliminatorDpCalc)
OR ((FC_DL_MistEliminatorDpCalc - FC_DL_MistEliminatorDpCalc) <> 0.0) THEN
    FC_DL_MistEliminatorDpCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
