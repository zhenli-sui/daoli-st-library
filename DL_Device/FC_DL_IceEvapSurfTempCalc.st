(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IceEvapSurfTempCalc
 * 所属子库 (Sublibrary) : DL_Device
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 蒸发器表面温度折算（防冰堵裕度）：
 *                         表面温度 [°C] = 蒸发温度 [°C] + 热流密度 [W/m²]
 *                                        × 冰厚 [m] / 有效导热系数 [W/(m·K)]
 *                         （稳态单层导热 ΔT = q·δ/k，量纲已核）
 *                         防冰堵裕度 [K] = 0 °C - 表面温度（越大越安全）；
 *                         裕度为负即表面结冰堵塞风险。
 * 量纲说明 (Units)      : 温度 [°C]；热流密度 [W/m²]；冰厚 [mm]（内部换算 1 mm
 *                         = 0.001 m，已核）；导热系数 [W/(m·K)]；裕度 [K]。
 * 典型算例 (Example)    : Tevap=-15 °C, q=800 W/m², δ=2 mm, k=2.2 W/(m·K)
 *                         → -15 + 800*0.002/2.2 = -15 + 0.727 = -14.27 °C
 *                         → 裕度 = 0 - (-14.27) = 14.27 K
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 导热系数无效(≤0)
 *                         16#0001_0003 输入越域钳位 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-D）
 *============================================================================*)
FUNCTION FC_DL_IceEvapSurfTempCalc : REAL
VAR_INPUT
    fTEvapC      : REAL;                // 蒸发温度 [°C] / Evaporating temperature [degC]
    fHeatFluxWm2 : REAL;                // 热流密度 [W/m²] / Heat flux density [W/m2]
    fThkMm       : REAL;                // 冰层厚度 [mm] / Ice layer thickness [mm]
    fKEffWmk     : REAL := 2.2;         // 有效导热系数 [W/(m·K)] / Effective thermal conductivity [W/(m-K)]
END_VAR
VAR_OUTPUT
    fSurfTC      : REAL;                // 表面温度中间值 [°C] / Surface temperature intermediate [degC]
    fSubzeroMarginK: REAL;              // 防冰堵裕度 [K]，负值即冰堵风险 / Anti-blocking margin [K]
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;                // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fTEvapLoc    : REAL;                // 蒸发温度闸后局部值 [°C] / Gated local evaporating temperature
    fFluxLoc     : REAL;                // 热流密度闸后局部值 [W/m²] / Gated local heat flux
    fThkLocM     : REAL;                // 冰厚闸后局部值 [m] / Gated local thickness [m]
    fKLoc        : REAL;                // 导热系数闸后局部值 [W/(m·K)] / Gated local conductivity
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
    DL_MM_TO_M   : REAL := 0.001;       // 1 mm = 0.001 m 量纲系数 / Unit conversion factor mm to m
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_IceEvapSurfTempCalc := 0.0;
bValid                    := FALSE;
uErrorId                  := 16#0000_0000;
fSurfTC                   := 0.0;
fSubzeroMarginK           := 0.0;
fTEvapLoc                 := 0.0;
fFluxLoc                  := 0.0;
fThkLocM                  := 0.0;
fKLoc                     := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fTEvapC = fTEvapC) AND ((fTEvapC - fTEvapC) = 0.0)
AND (fHeatFluxWm2 = fHeatFluxWm2) AND ((fHeatFluxWm2 - fHeatFluxWm2) = 0.0)
AND (fThkMm = fThkMm) AND ((fThkMm - fThkMm) = 0.0)
AND (fKEffWmk = fKEffWmk) AND ((fKEffWmk - fKEffWmk) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜导热系数域闸：分母侧，≤0 拒算（除零防护） / Conductivity domain gate *)
IF fKEffWmk <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜输入换算与负值收敛 / Input conversion and convergence *)
fTEvapLoc := fTEvapC;
fFluxLoc  := LIMIT(0.0, fHeatFluxWm2, 50000.0);
fThkLocM  := LIMIT(0.0, fThkMm, 100.0) * DL_MM_TO_M;
fKLoc     := fKEffWmk;
IF fHeatFluxWm2 < 0.0 THEN
    uErrorId := 16#0001_0003;
END_IF
IF (fThkMm < 0.0) OR (fThkMm > 100.0) THEN
    uErrorId := 16#0001_0003;
END_IF

(* 段 5｜表面温度折算与防冰堵裕度（判据与出口同源） / Surface temperature and margin computation *)
fSurfTC := fTEvapLoc + fFluxLoc * fThkLocM / fKLoc;
FC_DL_IceEvapSurfTempCalc := fSurfTC;
fSubzeroMarginK := 0.0 - fSurfTC;

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_IceEvapSurfTempCalc <> FC_DL_IceEvapSurfTempCalc)
OR ((FC_DL_IceEvapSurfTempCalc - FC_DL_IceEvapSurfTempCalc) <> 0.0) THEN
    FC_DL_IceEvapSurfTempCalc := fTEvapLoc;
    fSubzeroMarginK := 0.0 - fTEvapLoc;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
