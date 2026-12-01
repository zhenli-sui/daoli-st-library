(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CokingTimeEstimateCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 结焦时间估算（炉宽平方/火道温差回归模型）：
 *                         t [h] = fKReg × (炉宽 [mm])² / (火道温度 [°C] - 基准温度 [°C])
 *                         模型系数 fKReg 单位 [h·°C/mm²]，默认 0.0222
 *                         （由 450 mm 炉宽、ΔT=250 °C、结焦 18 h 反算标定）。
 * 量纲说明 (Units)      : 炉宽 [mm]；温度 [°C]；时间 [h]。
 * 典型算例 (Example)    : Width=450, Flue=1250, Tref=1000, K=0.0222
 *                         → 0.0222*202500/250 = 17.98 h
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 温差无效(≤10 °C)
 *                         16#0001_0003 输入越域钳位 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-B）
 *============================================================================*)
FUNCTION FC_DL_CokingTimeEstimateCalc : REAL
VAR_INPUT
    fWidthMm     : REAL;                // 炭化室有效炉宽 [mm]，典型 420~520 / Effective oven width [mm]
    fFlueTempC   : REAL;                // 火道平均温度 [°C]，典型 1200~1350 / Flue average temperature [degC]
    fTrefC       : REAL := 1000.0;      // 回归基准温度 [°C] / Regression reference temperature [degC]
    fKReg        : REAL := 0.0222;      // 回归系数 [h·°C/mm²] / Regression coefficient [h-degC per mm2]
END_VAR
VAR_OUTPUT
    fDeltaTC     : REAL;                // 有效温差 Flue-Tref [°C] / Effective temperature difference [degC]
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fWidthLoc    : REAL;                // 炉宽闸后局部值 [mm] / Gated local width
    fFlueLoc     : REAL;                // 火道温度闸后局部值 [°C] / Gated local flue temperature
    fKLoc        : REAL;                // 系数闸后局部值 [h·°C/mm²] / Gated local coefficient
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
    DL_DT_MIN    : REAL := 10.0;        // 有效温差下限 [°C]，防回归发散 / Minimum effective temperature difference
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_CokingTimeEstimateCalc := 0.0;
bValid                       := FALSE;
uErrorId                     := 16#0000_0000;
fDeltaTC                     := 0.0;
fWidthLoc                    := 0.0;
fFlueLoc                     := 0.0;
fKLoc                        := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fWidthMm = fWidthMm) AND ((fWidthMm - fWidthMm) = 0.0)
AND (fFlueTempC = fFlueTempC) AND ((fFlueTempC - fFlueTempC) = 0.0)
AND (fTrefC = fTrefC) AND ((fTrefC - fTrefC) = 0.0)
AND (fKReg = fKReg) AND ((fKReg - fKReg) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜温差域闸：分母侧，≤10 °C 拒算（除零与回归发散防护） / Temperature difference domain gate *)
fDeltaTC := fFlueTempC - fTrefC;
IF fDeltaTC <= DL_DT_MIN THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜输入越域收敛 / Input range convergence *)
fWidthLoc := fWidthMm;
fFlueLoc  := fFlueTempC;
fKLoc     := ABS(fKReg);
IF fWidthLoc < 0.0 THEN
    fWidthLoc := 0.0;
    uErrorId  := 16#0001_0003;
END_IF
IF fKReg < 0.0 THEN
    uErrorId := 16#0001_0003;
END_IF

(* 段 5｜回归计算（判据与出口同源） / Regression computation *)
FC_DL_CokingTimeEstimateCalc := fKLoc * fWidthLoc * fWidthLoc / fDeltaTC;

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_CokingTimeEstimateCalc <> FC_DL_CokingTimeEstimateCalc)
OR ((FC_DL_CokingTimeEstimateCalc - FC_DL_CokingTimeEstimateCalc) <> 0.0) THEN
    FC_DL_CokingTimeEstimateCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
