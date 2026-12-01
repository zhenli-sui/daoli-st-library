(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IceSheetGrowthCalc
 * 所属子库 (Sublibrary) : DL_Device
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 冰层生长速率计算（斯蒂芬传导模型）：
 *                         dδ/dt [m/s] = kEff × ΔT / (ρ_ice × L_f × δ)
 *                         mm/h = dδ/dt × 3.6E6（1 m/s = 3.6E6 mm/h，已核）
 *                         ΔT = 水膜温度 - 蒸发面温度（生长驱动温差 [K]）
 *                         kEff 为有效导热系数（含界面热阻折减），冰厚为分母，
 *                         越薄生长越快，δ ≤0 拒算。
 * 量纲说明 (Units)      : 温度 [°C]/温差 [K]；冰厚 [mm]；kEff [W/(m·K)]；
 *                         密度 [kg/m³]；潜热 [kJ/kg]（1 kJ = 1000 J）；速率 [mm/h]。
 * 典型算例 (Example)    : ΔT=10 K, δ=5 mm, kEff=0.15, ρ=917, L=334 kJ/kg
 *                         → 0.15*10/(917*334000*0.005) = 1.5/1.531E6 = 9.80E-7 m/s
 *                         → 9.80E-7 * 3.6E6 = 3.52 mm/h
 * 溯源     (Origin)     : clean-room 自研（斯蒂芬模型公开经典式，系数按工程折减）
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 冰厚/潜热无效(≤0)
 *                         16#0001_0003 温差非正/越域钳位 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-D）
 *============================================================================*)
FUNCTION FC_DL_IceSheetGrowthCalc : REAL
VAR_INPUT
    fTWarmC       : REAL;              // 水膜温度 [°C]，典型 0.0 / Water film temperature [degC]
    fTColdC       : REAL;              // 蒸发面温度 [°C]，典型 -10 / Evaporator surface temperature [degC]
    fThkMm        : REAL;              // 当前冰层厚度 [mm] / Current ice thickness [mm]
    fKEffWmk      : REAL := 0.15;      // 有效导热系数 [W/(m·K)]（含界面热阻折减）/ Effective thermal conductivity [W/(m-K)]
    fRhoIceKgM3   : REAL := 917.0;     // 冰密度 [kg/m³] / Ice density [kg/m3]
    fLatentKjKg   : REAL := 334.0;     // 冰熔化潜热 [kJ/kg] / Latent heat of fusion [kJ/kg]
END_VAR
VAR_OUTPUT
    fDeltaTK      : REAL;              // 生长驱动温差 [K] / Growth driving temperature difference [K]
    fRateMs       : REAL;              // 生长速率中间值 [m/s] / Growth rate intermediate [m/s]
    bValid        : BOOL;              // 本拍输出有效 / Output valid this cycle
    uErrorId      : UDINT;             // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fThkLocM      : REAL;              // 冰厚闸后局部值 [m] / Gated local thickness [m]
    fKLoc         : REAL;              // 导热系数闸后局部值 [W/(m·K)] / Gated local conductivity
    fRhoLoc       : REAL;              // 密度闸后局部值 [kg/m³] / Gated local density
    fLLoc         : REAL;              // 潜热闸后局部值 [J/kg] / Gated local latent heat [J/kg]
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS  : REAL := 1.0E-6;    // 浮点判零容差 / Float zero tolerance
    DL_MM_PER_M_H : REAL := 3.6E6;     // 1 m/s = 3.6E6 mm/h 量纲系数 / Unit conversion factor m/s to mm/h
    DL_KJ_TO_J    : REAL := 1000.0;    // 1 kJ = 1000 J 量纲系数 / Unit conversion factor kJ to J
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_IceSheetGrowthCalc := 0.0;
bValid                   := FALSE;
uErrorId                 := 16#0000_0000;
fDeltaTK                 := 0.0;
fRateMs                  := 0.0;
fThkLocM                 := 0.0;
fKLoc                    := 0.0;
fRhoLoc                  := 0.0;
fLLoc                    := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fTWarmC = fTWarmC) AND ((fTWarmC - fTWarmC) = 0.0)
AND (fTColdC = fTColdC) AND ((fTColdC - fTColdC) = 0.0)
AND (fThkMm = fThkMm) AND ((fThkMm - fThkMm) = 0.0)
AND (fKEffWmk = fKEffWmk) AND ((fKEffWmk - fKEffWmk) = 0.0)
AND (fRhoIceKgM3 = fRhoIceKgM3) AND ((fRhoIceKgM3 - fRhoIceKgM3) = 0.0)
AND (fLatentKjKg = fLatentKjKg) AND ((fLatentKjKg - fLatentKjKg) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜分母侧域闸：冰厚 ≤0 / 密度 ≤0 / 潜热 ≤0 拒算（除零防护） / Denominator domain gates *)
IF (fThkMm <= DL_FLOAT_EPS) OR (fRhoIceKgM3 <= DL_FLOAT_EPS) OR (fLatentKjKg <= DL_FLOAT_EPS) THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜输入换算与负值收敛 / Input conversion and convergence *)
fThkLocM := LIMIT(0.0001, fThkMm / 1000.0, 1.0);   // mm→m，下限 0.1 mm 防薄冰速率发散 / mm to m with 0.1 mm floor
fKLoc    := ABS(fKEffWmk);
fRhoLoc  := fRhoIceKgM3;
fLLoc    := fLatentKjKg * DL_KJ_TO_J;
IF fKEffWmk < 0.0 THEN
    uErrorId := 16#0001_0003;
END_IF

(* 段 5｜温差判据：非正温差无生长（判据与出口同源） / Temperature difference criterion *)
fDeltaTK := fTWarmC - fTColdC;
IF fDeltaTK <= 0.0 THEN
    fDeltaTK := 0.0;
    uErrorId := 16#0001_0003;
    RETURN;
END_IF

(* 段 6｜斯蒂芬模型计算 / Stefan model computation *)
fRateMs := fKLoc * fDeltaTK / (fRhoLoc * fLLoc * fThkLocM);
FC_DL_IceSheetGrowthCalc := fRateMs * DL_MM_PER_M_H;

(* 段 7｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_IceSheetGrowthCalc <> FC_DL_IceSheetGrowthCalc)
OR ((FC_DL_IceSheetGrowthCalc - FC_DL_IceSheetGrowthCalc) <> 0.0) THEN
    FC_DL_IceSheetGrowthCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
