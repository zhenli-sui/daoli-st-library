(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ExpellerPressPowerCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 压榨机比功耗计算（吨料电耗）：
 *                         比功耗 [kWh/t] = 电机实耗功率 [kW] / 进料速率 [t/h]
 *                         进料速率 ≤0 时拒算；比功耗超上限告警（压缩比异常/堵料）。
 * 量纲说明 (Units)      : 功率 [kW]；进料 [t/h]；比功耗 [kWh/t]，典型 25~45。
 * 典型算例 (Example)    : Power=160 kW, Feed=5.0 t/h → 160/5.0 = 32.0 kWh/t
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 进料速率无效(≤0)
 *                         16#0001_0003 比功耗超上限告警 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-C）
 *============================================================================*)
FUNCTION FC_DL_ExpellerPressPowerCalc : REAL
VAR_INPUT
    fMotorKw     : REAL;                // 压榨机实耗功率 [kW] / Expeller motor power [kW]
    fFeedTh      : REAL;                // 进料速率 [t/h] / Feed rate [t/h]
    fSpecMaxKwHt : REAL := 60.0;        // 比功耗上限 [kWh/t] / Specific power upper bound [kWh/t]
END_VAR
VAR_OUTPUT
    bHighSpec    : BOOL;                // 比功耗超上限提示 / Specific power above bound hint
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fPowerLoc    : REAL;                // 功率闸后局部值 [kW] / Gated local power
    fFeedLoc     : REAL;                // 进料闸后局部值 [t/h] / Gated local feed rate
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_ExpellerPressPowerCalc := 0.0;
bValid                       := FALSE;
uErrorId                     := 16#0000_0000;
bHighSpec                    := FALSE;
fPowerLoc                    := 0.0;
fFeedLoc                     := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fMotorKw = fMotorKw) AND ((fMotorKw - fMotorKw) = 0.0)
AND (fFeedTh = fFeedTh) AND ((fFeedTh - fFeedTh) = 0.0)
AND (fSpecMaxKwHt = fSpecMaxKwHt) AND ((fSpecMaxKwHt - fSpecMaxKwHt) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜进料速率域闸：分母侧，≤0 拒算（除零防护） / Feed rate domain gate *)
IF fFeedTh <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜输入负值收敛（判据与出口同源） / Negative input convergence *)
fPowerLoc := fMotorKw;
fFeedLoc  := fFeedTh;
IF fPowerLoc < 0.0 THEN
    fPowerLoc := 0.0;
    uErrorId  := 16#0001_0003;
END_IF

(* 段 5｜比功耗计算 / Specific power computation *)
FC_DL_ExpellerPressPowerCalc := fPowerLoc / fFeedLoc;

IF FC_DL_ExpellerPressPowerCalc > fSpecMaxKwHt THEN
    bHighSpec := TRUE;
    uErrorId  := 16#0001_0003;
END_IF

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_ExpellerPressPowerCalc <> FC_DL_ExpellerPressPowerCalc)
OR ((FC_DL_ExpellerPressPowerCalc - FC_DL_ExpellerPressPowerCalc) <> 0.0) THEN
    FC_DL_ExpellerPressPowerCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
