(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CokeOvenHeatBalanceCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 焦炉供热热平衡余量计算（吨焦基准）：
 *                         供热 = 煤气耗 [Nm³/t] × 低位热值 [MJ/Nm³]
 *                         余量 = 供热 - 结焦需热 - 炉体散热 - 窜漏损失 [MJ/t]
 *                         余量 < 0 表示供热不足；> 0 表示有余量（供调节）。
 * 量纲说明 (Units)      : 煤气耗 [Nm³/t 焦]；热值/热量 [MJ/Nm³] 与 [MJ/t]。
 * 典型算例 (Example)    : Gas=800 Nm³/t（高炉煤气）, Qnet=4.0 MJ/Nm³
 *                         → 供热 3200；需热 2300、散热 150、窜漏 80
 *                         → 余量 = 3200 - 2530 = 670 MJ/t
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0003 输入负值钳位
 *                         16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-B）
 *============================================================================*)
FUNCTION FC_DL_CokeOvenHeatBalanceCalc : REAL
VAR_INPUT
    fGasNm3T      : REAL;               // 吨焦煤气耗量 [Nm³/t] / Coke oven gas consumption per ton coke [Nm3/t]
    fQnetMjNm3    : REAL;               // 煤气低位热值 [MJ/Nm³] / Net calorific value [MJ/Nm3]
    fDemandMjT    : REAL;               // 吨焦结焦需热 [MJ/t] / Coking heat demand per ton [MJ/t]
    fWallLossMjT  : REAL := 150.0;      // 吨焦炉体散热损失 [MJ/t] / Wall heat loss per ton [MJ/t]
    fLeakLossMjT  : REAL := 80.0;       // 吨焦窜漏损失 [MJ/t] / Leakage loss per ton [MJ/t]
END_VAR
VAR_OUTPUT
    fSupplyMjT    : REAL;               // 吨焦供热量 [MJ/t] / Heat supply per ton [MJ/t]
    fTotalLossMjT : REAL;               // 吨焦总损失 [MJ/t] / Total loss per ton [MJ/t]
    bValid        : BOOL;               // 本拍输出有效 / Output valid this cycle
    uErrorId      : UDINT;              // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fGasLoc       : REAL;               // 煤气耗闸后局部值 [Nm³/t] / Gated local gas consumption
    fQnetLoc      : REAL;               // 热值闸后局部值 [MJ/Nm³] / Gated local calorific value
    fDemandLoc    : REAL;               // 需热闸后局部值 [MJ/t] / Gated local heat demand
    fWallLoc      : REAL;               // 散热闸后局部值 [MJ/t] / Gated local wall loss
    fLeakLoc      : REAL;               // 窜漏闸后局部值 [MJ/t] / Gated local leakage loss
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_CokeOvenHeatBalanceCalc := 0.0;
bValid                        := FALSE;
uErrorId                      := 16#0000_0000;
fSupplyMjT                    := 0.0;
fTotalLossMjT                 := 0.0;
fGasLoc                       := 0.0;
fQnetLoc                      := 0.0;
fDemandLoc                    := 0.0;
fWallLoc                      := 0.0;
fLeakLoc                      := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fGasNm3T = fGasNm3T) AND ((fGasNm3T - fGasNm3T) = 0.0)
AND (fQnetMjNm3 = fQnetMjNm3) AND ((fQnetMjNm3 - fQnetMjNm3) = 0.0)
AND (fDemandMjT = fDemandMjT) AND ((fDemandMjT - fDemandMjT) = 0.0)
AND (fWallLossMjT = fWallLossMjT) AND ((fWallLossMjT - fWallLossMjT) = 0.0)
AND (fLeakLossMjT = fLeakLossMjT) AND ((fLeakLossMjT - fLeakLossMjT) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜输入负值收敛（负热值/负耗量无物理意义，归 0 告警） / Negative input convergence *)
fGasLoc    := fGasNm3T;
fQnetLoc   := fQnetMjNm3;
fDemandLoc := fDemandMjT;
fWallLoc   := fWallLossMjT;
fLeakLoc   := fLeakLossMjT;
IF fGasLoc < 0.0 THEN
    fGasLoc  := 0.0;
    uErrorId := 16#0001_0003;
END_IF
IF fQnetLoc < 0.0 THEN
    fQnetLoc := 0.0;
    uErrorId := 16#0001_0003;
END_IF
IF fDemandLoc < 0.0 THEN
    fDemandLoc := 0.0;
    uErrorId   := 16#0001_0003;
END_IF
IF fWallLoc < 0.0 THEN
    fWallLoc := 0.0;
    uErrorId := 16#0001_0003;
END_IF
IF fLeakLoc < 0.0 THEN
    fLeakLoc := 0.0;
    uErrorId := 16#0001_0003;
END_IF

(* 段 4｜热平衡计算（判据与出口同源） / Heat balance computation *)
fSupplyMjT    := fGasLoc * fQnetLoc;
fTotalLossMjT := fDemandLoc + fWallLoc + fLeakLoc;
FC_DL_CokeOvenHeatBalanceCalc := fSupplyMjT - fTotalLossMjT;

(* 段 5｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_CokeOvenHeatBalanceCalc <> FC_DL_CokeOvenHeatBalanceCalc)
OR ((FC_DL_CokeOvenHeatBalanceCalc - FC_DL_CokeOvenHeatBalanceCalc) <> 0.0) THEN
    FC_DL_CokeOvenHeatBalanceCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
