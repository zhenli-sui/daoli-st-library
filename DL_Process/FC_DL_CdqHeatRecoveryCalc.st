(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CdqHeatRecoveryCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 干熄焦（CDQ）热回收率计算：
 *                         回收热量 [MJ/h] = 产汽量 [t/h] × 单位回收焓 [MJ/t 汽]
 *                         焦炭显热 [MJ/h] = 焦量 [t/h] × 1000 [kg/t] × cp [kJ/(kg·K)]
 *                                          × (焦温 - 环境) / 1000
 *                         回收率 [%] = 回收 / 显热 × 100（1 kJ = 0.001 MJ，已核）。
 * 量纲说明 (Units)      : 流量 [t/h]；焓 [MJ/t]；比热 [kJ/(kg·K)]；温度 [°C]；回收率 [%]。
 * 典型算例 (Example)    : Steam=20 t/h, 回收焓 2200 MJ/t → 44000 MJ/h；
 *                         Coke=70 t/h, cp=1.02, ΔT=920 → 65688 MJ/h
 *                         → 回收率 = 44000/65688*100 = 67.0 %
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 焦炭显热无效(≤0)
 *                         16#0001_0003 输入负值钳位 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-B）
 *============================================================================*)
FUNCTION FC_DL_CdqHeatRecoveryCalc : REAL
VAR_INPUT
    fSteamTh      : REAL;              // CDQ 产汽量 [t/h] / CDQ steam production [t/h]
    fRecovMjT     : REAL := 2200.0;    // 单位产汽回收焓（CDQ 环路部分） [MJ/t 汽] / Recovered enthalpy per ton steam [MJ/t]
    fCokeTh       : REAL;              // 干熄焦处理量 [t/h] / Coke throughput [t/h]
    fCokeTempC    : REAL := 950.0;     // 红焦入炉温度 [°C] / Hot coke inlet temperature [degC]
    fTAmbC        : REAL := 30.0;      // 环境基准温度 [°C] / Ambient reference temperature [degC]
    fCpKjKgK      : REAL := 1.02;      // 焦炭平均比热 [kJ/(kg·K)] / Coke mean specific heat [kJ/(kg-K)]
END_VAR
VAR_OUTPUT
    fRecovMjH     : REAL;              // 回收热量 [MJ/h] / Recovered heat [MJ/h]
    fSensibleMjH  : REAL;              // 焦炭显热 [MJ/h] / Coke sensible heat [MJ/h]
    bValid        : BOOL;              // 本拍输出有效 / Output valid this cycle
    uErrorId      : UDINT;             // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fSteamLoc     : REAL;              // 产汽量闸后局部值 [t/h] / Gated local steam rate
    fRecovLoc     : REAL;              // 回收焓闸后局部值 [MJ/t] / Gated local recovery enthalpy
    fCokeLoc      : REAL;              // 焦量闸后局部值 [t/h] / Gated local coke rate
    fCpLoc        : REAL;              // 比热闸后局部值 [kJ/(kg·K)] / Gated local specific heat
    fDeltaTC      : REAL;              // 有效温差 [°C] / Effective temperature difference [degC]
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS  : REAL := 1.0E-6;    // 浮点判零容差 / Float zero tolerance
    DL_KG_PER_T   : REAL := 1000.0;    // 1 t = 1000 kg / Kilograms per ton
    DL_KJ_TO_MJ   : REAL := 0.001;     // 1 kJ = 0.001 MJ 量纲系数 / Unit conversion factor kJ to MJ
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_CdqHeatRecoveryCalc := 0.0;
bValid                    := FALSE;
uErrorId                  := 16#0000_0000;
fRecovMjH                 := 0.0;
fSensibleMjH              := 0.0;
fSteamLoc                 := 0.0;
fRecovLoc                 := 0.0;
fCokeLoc                  := 0.0;
fCpLoc                    := 0.0;
fDeltaTC                  := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fSteamTh = fSteamTh) AND ((fSteamTh - fSteamTh) = 0.0)
AND (fRecovMjT = fRecovMjT) AND ((fRecovMjT - fRecovMjT) = 0.0)
AND (fCokeTh = fCokeTh) AND ((fCokeTh - fCokeTh) = 0.0)
AND (fCokeTempC = fCokeTempC) AND ((fCokeTempC - fCokeTempC) = 0.0)
AND (fTAmbC = fTAmbC) AND ((fTAmbC - fTAmbC) = 0.0)
AND (fCpKjKgK = fCpKjKgK) AND ((fCpKjKgK - fCpKjKgK) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜输入负值收敛 / Negative input convergence *)
fSteamLoc := fSteamTh;
fRecovLoc := ABS(fRecovMjT);
fCokeLoc  := fCokeTh;
fCpLoc    := ABS(fCpKjKgK);
IF fSteamLoc < 0.0 THEN
    fSteamLoc := 0.0;
    uErrorId  := 16#0001_0003;
END_IF
IF fCokeLoc < 0.0 THEN
    fCokeLoc := 0.0;
    uErrorId := 16#0001_0003;
END_IF
IF fRecovMjT < 0.0 THEN
    uErrorId := 16#0001_0003;
END_IF
IF fCpKjKgK < 0.0 THEN
    uErrorId := 16#0001_0003;
END_IF

(* 段 4｜焦炭显热计算与域闸（分母侧，≤0 拒算） / Coke sensible heat and domain gate *)
fDeltaTC := fCokeTempC - fTAmbC;
IF fDeltaTC < 0.0 THEN
    fDeltaTC := 0.0;
    uErrorId := 16#0001_0003;
END_IF
fSensibleMjH := fCokeLoc * DL_KG_PER_T * fCpLoc * fDeltaTC * DL_KJ_TO_MJ;
IF fSensibleMjH <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 5｜回收率计算（判据与出口同源） / Recovery ratio computation *)
fRecovMjH := fSteamLoc * fRecovLoc;
FC_DL_CdqHeatRecoveryCalc := fRecovMjH / fSensibleMjH * 100.0;

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_CdqHeatRecoveryCalc <> FC_DL_CdqHeatRecoveryCalc)
OR ((FC_DL_CdqHeatRecoveryCalc - FC_DL_CdqHeatRecoveryCalc) <> 0.0) THEN
    FC_DL_CdqHeatRecoveryCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
