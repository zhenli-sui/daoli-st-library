(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WinterizationTempCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 冬化结晶目标温度计算（冷却速率联动）：
 *                         目标温度 [°C] = 浊点 - 安全裕度 [K] - kRate × 冷却速率 [°C/h]
 *                         冷却速率越快、蜡结晶越粗糙，目标温度需更深以补偿
 *                         结晶滞后；结果钳位 [fTempMinC, 浊点]，低于下限告警。
 * 量纲说明 (Units)      : 温度/浊点 [°C]；冷却速率 [°C/h]；裕度 [K]；目标温度 [°C]。
 * 典型算例 (Example)    : Cloud=25 °C, Margin=8 K, Rate=3 °C/h, kRate=1.2
 *                         → 25 - 8 - 1.2*3 = 13.4 °C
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
FUNCTION FC_DL_WinterizationTempCalc : REAL
VAR_INPUT
    fCloudPntC   : REAL;                // 油品浊点 [°C]，典型 20~30 / Oil cloud point [degC]
    fCoolRateCh  : REAL;                // 冷却速率 [°C/h]，典型 2~6 / Cooling rate [degC per h]
    fMarginK     : REAL := 8.0;         // 结晶安全裕度 [K] / Crystal safety margin [K]
    fKRate       : REAL := 1.2;         // 冷却速率联动系数 [-] / Cooling rate coupling coefficient
    fTempMinC    : REAL := 5.0;         // 目标温度下限 [°C]，防过冷冻堵 / Target temperature lower bound [degC]
END_VAR
VAR_OUTPUT
    fRateTerm    : REAL;                // 冷却速率联动项 [°C] / Cooling rate coupling term [degC]
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fCloudLoc    : REAL;                // 浊点闸后局部值 [°C] / Gated local cloud point
    fRateLoc     : REAL;                // 冷却速率闸后局部值 [°C/h] / Gated local cooling rate
    fMarginLoc   : REAL;                // 裕度闸后局部值 [K] / Gated local margin
    fKLoc        : REAL;                // 系数闸后局部值 [-] / Gated local coefficient
    fRawTargetC  : REAL;                // 未钳位原始目标温度 [°C] / Raw unclamped target temperature [degC]
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
    DL_RATE_MAX  : REAL := 15.0;        // 冷却速率合理上限 [°C/h] / Reasonable upper bound of cooling rate
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_WinterizationTempCalc := 0.0;
bValid                      := FALSE;
uErrorId                    := 16#0000_0000;
fRateTerm                   := 0.0;
fCloudLoc                   := 0.0;
fRateLoc                    := 0.0;
fMarginLoc                  := 0.0;
fKLoc                       := 0.0;
fRawTargetC                 := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fCloudPntC = fCloudPntC) AND ((fCloudPntC - fCloudPntC) = 0.0)
AND (fCoolRateCh = fCoolRateCh) AND ((fCoolRateCh - fCoolRateCh) = 0.0)
AND (fMarginK = fMarginK) AND ((fMarginK - fMarginK) = 0.0)
AND (fKRate = fKRate) AND ((fKRate - fKRate) = 0.0)
AND (fTempMinC = fTempMinC) AND ((fTempMinC - fTempMinC) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜输入越域收敛（判据与出口同源） / Input range convergence *)
fCloudLoc  := fCloudPntC;
fRateLoc   := LIMIT(0.0, fCoolRateCh, DL_RATE_MAX);
fMarginLoc := ABS(fMarginK);
fKLoc      := ABS(fKRate);
IF (fCoolRateCh < 0.0) OR (fCoolRateCh > DL_RATE_MAX) THEN
    uErrorId := 16#0001_0003;
END_IF
IF (fMarginK < 0.0) OR (fKRate < 0.0) THEN
    uErrorId := 16#0001_0003;
END_IF

(* 段 4｜目标温度计算：先取原始值再判越限（判据与出口同源） / Target computation, raw value first *)
fRateTerm   := fKLoc * fRateLoc;
fRawTargetC := fCloudLoc - fMarginLoc - fRateTerm;

(* 段 5｜越限收敛：低于下限钳位并告警（过冷冻堵防护） / Range convergence with freeze protection *)
IF fRawTargetC < fTempMinC THEN
    FC_DL_WinterizationTempCalc := fTempMinC;
    uErrorId := 16#0001_0003;
ELSE
    FC_DL_WinterizationTempCalc := fRawTargetC;
END_IF

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_WinterizationTempCalc <> FC_DL_WinterizationTempCalc)
OR ((FC_DL_WinterizationTempCalc - FC_DL_WinterizationTempCalc) <> 0.0) THEN
    FC_DL_WinterizationTempCalc := fTempMinC;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
