(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CokeBulkDensityCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 焦炭堆密度换算（含水修正，湿基/干基互折）：
 *                         湿基堆密度 [t/m³] = 干基堆密度 × (1 - w/100)
 *                                            + (w/100) × 1.0
 *                         其中 1.0 [t/m³] 为水在堆内空隙贡献的等效密度近似。
 * 量纲说明 (Units)      : 堆密度 [t/m³]；含水率 [wt%]。
 * 典型算例 (Example)    : Dry=0.52 t/m³, w=5 %
 *                         → 0.52*0.95 + 0.05*1.0 = 0.494 + 0.050 = 0.544 t/m³
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0003 输入越域钳位
 *                         16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-B）
 *============================================================================*)
FUNCTION FC_DL_CokeBulkDensityCalc : REAL
VAR_INPUT
    fBdDryTM3    : REAL;                // 干基焦炭堆密度 [t/m³]，典型 0.45~0.60 / Dry bulk density [t/m3]
    fMoistPct    : REAL := 5.0;         // 焦炭含水率 [wt%]，典型 3~8 / Coke moisture [wt%]
END_VAR
VAR_OUTPUT
    fMoistFrac   : REAL;                // 含水率质量分数 [-] / Moisture mass fraction
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fBdLoc       : REAL;                // 干基堆密度闸后局部值 [t/m³] / Gated local dry bulk density
    fWLoc        : REAL;                // 含水率闸后局部值 [%] / Gated local moisture
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
    DL_W_MAX     : REAL := 30.0;        // 含水率合理上限 [wt%] / Reasonable upper bound of moisture
    DL_RHO_WATER : REAL := 1.0;         // 水等效堆密度贡献 [t/m³] / Water equivalent density contribution [t/m3]
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_CokeBulkDensityCalc := 0.0;
bValid                    := FALSE;
uErrorId                  := 16#0000_0000;
fMoistFrac                := 0.0;
fBdLoc                    := 0.0;
fWLoc                     := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fBdDryTM3 = fBdDryTM3) AND ((fBdDryTM3 - fBdDryTM3) = 0.0)
AND (fMoistPct = fMoistPct) AND ((fMoistPct - fMoistPct) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜输入越域收敛：干密度 ≤0 拒算；含水率钳 [0, 30] / Input range convergence *)
IF fBdDryTM3 <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0003;
    RETURN;
END_IF
fBdLoc := fBdDryTM3;
fWLoc  := LIMIT(0.0, fMoistPct, DL_W_MAX);
IF (fMoistPct < 0.0) OR (fMoistPct > DL_W_MAX) THEN
    uErrorId := 16#0001_0003;
END_IF

(* 段 4｜含水修正换算（判据与出口同源） / Moisture corrected density computation *)
fMoistFrac := fWLoc / 100.0;
FC_DL_CokeBulkDensityCalc := fBdLoc * (1.0 - fMoistFrac) + fMoistFrac * DL_RHO_WATER;

(* 段 5｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_CokeBulkDensityCalc <> FC_DL_CokeBulkDensityCalc)
OR ((FC_DL_CokeBulkDensityCalc - FC_DL_CokeBulkDensityCalc) <> 0.0) THEN
    FC_DL_CokeBulkDensityCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
