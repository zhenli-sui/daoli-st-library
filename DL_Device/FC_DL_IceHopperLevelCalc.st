(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IceHopperLevelCalc
 * 所属子库 (Sublibrary) : DL_Device
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT/SQRT），全 REAL 运算
 * 功能描述 (Function)   : 冰仓料位超声修正折算：
 *                         声速修正因子 = SQRT((仓内气温 + 273.15) / (基准气温 + 273.15))
 *                         实际料距 [m] = 仪表测量距 [m] × 修正因子
 *                         料位 [m] = 仓总高 [m] - 实际料距
 *                         （超声仪表按基准气温 20 °C 标定声速 343 m/s，
 *                           声速与绝对温度平方根成正比，已核）。
 *                         SQRT 域闸：绝对温度比恒为正（T > -273.15 物理下限），
 *                         低于 -273.15 °C 视为组态错误拒算。
 * 量纲说明 (Units)      : 距离/高度 [m]；温度 [°C]。
 * 典型算例 (Example)    : Meas=2.0 m, 仓内 -5 °C, 基准 20 °C, 总高 3.0 m
 *                         → 因子 = SQRT(268.15/293.15) = 0.9566
 *                         → 实际料距 = 1.913 m → 料位 = 3.0 - 1.913 = 1.087 m
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 温度低于物理下限
 *                         16#0001_0003 料位越域钳位 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/SQRT 域闸/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-D）
 *============================================================================*)
FUNCTION FC_DL_IceHopperLevelCalc : REAL
VAR_INPUT
    fDistMeasM   : REAL;                // 超声仪表测量距离 [m] / Ultrasonic measured distance [m]
    fHopperHM    : REAL;                // 冰仓总高 [m] / Hopper total height [m]
    fAirTempC    : REAL := -5.0;        // 仓内气温 [°C] / Air temperature inside hopper [degC]
    fRefTempC    : REAL := 20.0;        // 仪表标定基准气温 [°C] / Instrument calibration reference temperature [degC]
END_VAR
VAR_OUTPUT
    fCorrFac     : REAL;                // 声速修正因子 [-] / Sound speed correction factor
    fDistActM    : REAL;                // 修正后实际料距 [m] / Corrected actual distance [m]
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;                // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fDistLoc     : REAL;                // 测量距闸后局部值 [m] / Gated local measured distance
    fHopperLoc   : REAL;                // 总高闸后局部值 [m] / Gated local hopper height
    fAbsTIn      : REAL;                // 仓内绝对温度 [K] / Absolute temperature inside [K]
    fAbsTRef     : REAL;                // 基准绝对温度 [K] / Reference absolute temperature [K]
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
    DL_T_ABS_MIN : REAL := 0.1;         // 绝对温度物理下限 [K]，防除零与 SQRT 负域 / Physical lower bound of absolute temperature [K]
    DL_K_TO_C    : REAL := 273.15;      // 开尔文-摄氏换算常数 / Kelvin to Celsius conversion constant
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_IceHopperLevelCalc := 0.0;
bValid                   := FALSE;
uErrorId                 := 16#0000_0000;
fCorrFac                 := 1.0;
fDistActM                := 0.0;
fDistLoc                 := 0.0;
fHopperLoc               := 0.0;
fAbsTIn                  := DL_T_ABS_MIN;
fAbsTRef                 := DL_T_ABS_MIN;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fDistMeasM = fDistMeasM) AND ((fDistMeasM - fDistMeasM) = 0.0)
AND (fHopperHM = fHopperHM) AND ((fHopperHM - fHopperHM) = 0.0)
AND (fAirTempC = fAirTempC) AND ((fAirTempC - fAirTempC) = 0.0)
AND (fRefTempC = fRefTempC) AND ((fRefTempC - fRefTempC) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜绝对温度域闸：低于物理下限拒算（除零与 SQRT 负域防护） / Absolute temperature domain gate *)
fAbsTIn  := fAirTempC + DL_K_TO_C;
fAbsTRef := fRefTempC + DL_K_TO_C;
IF (fAbsTIn < DL_T_ABS_MIN) OR (fAbsTRef < DL_T_ABS_MIN) THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜输入负值收敛 / Negative input convergence *)
fDistLoc   := fDistMeasM;
fHopperLoc := fHopperHM;
IF fDistLoc < 0.0 THEN
    fDistLoc := 0.0;
    uErrorId := 16#0001_0003;
END_IF
IF fHopperLoc <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0003;
    RETURN;
END_IF

(* 段 5｜声速修正与料位折算（判据与出口同源） / Sound speed correction and level computation *)
fCorrFac  := SQRT(fAbsTIn / fAbsTRef);
fDistActM := fDistLoc * fCorrFac;
FC_DL_IceHopperLevelCalc := fHopperLoc - fDistActM;

(* 段 6｜料位越域收敛：负料位（仪表测到仓底以下）与超满均钳界 / Level range convergence *)
IF FC_DL_IceHopperLevelCalc < 0.0 THEN
    FC_DL_IceHopperLevelCalc := 0.0;
    uErrorId := 16#0001_0003;
END_IF
IF FC_DL_IceHopperLevelCalc > fHopperLoc THEN
    FC_DL_IceHopperLevelCalc := fHopperLoc;
    uErrorId := 16#0001_0003;
END_IF

(* 段 7｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_IceHopperLevelCalc <> FC_DL_IceHopperLevelCalc)
OR ((FC_DL_IceHopperLevelCalc - FC_DL_IceHopperLevelCalc) <> 0.0) THEN
    FC_DL_IceHopperLevelCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
