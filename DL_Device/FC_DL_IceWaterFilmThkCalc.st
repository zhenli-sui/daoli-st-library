(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IceWaterFilmThkCalc
 * 所属子库 (Sublibrary) : DL_Device
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 结冰水膜厚度折算：
 *                         厚度 [mm] = 结冰质量 [kg] / (换热面积 [m²] × 冰密度 [kg/m³])
 *                                     × 1000（1 m = 1000 mm，量纲已核）
 *                         冰密度默认 917 kg/m³（0 °C 纯冰）。
 * 量纲说明 (Units)      : 质量 [kg]；面积 [m²]；密度 [kg/m³]；厚度 [mm]。
 * 典型算例 (Example)    : Mass=500 kg, Area=25 m², Rho=917 kg/m³
 *                         → 500/(25*917)*1000 = 500/22925*1000 = 21.8 mm
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 面积/密度无效(≤0)
 *                         16#0001_0003 输入负值钳位 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-D）
 *============================================================================*)
FUNCTION FC_DL_IceWaterFilmThkCalc : REAL
VAR_INPUT
    fIceMassKg   : REAL;                // 结冰质量 [kg] / Frozen ice mass [kg]
    fSurfAreaM2  : REAL;                // 蒸发面换热面积 [m²] / Evaporator heat transfer area [m2]
    fRhoIceKgM3  : REAL := 917.0;       // 冰密度 [kg/m³]（0 °C 纯冰）/ Ice density [kg/m3]
END_VAR
VAR_OUTPUT
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;                // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fMassLoc     : REAL;                // 质量闸后局部值 [kg] / Gated local mass
    fAreaLoc     : REAL;                // 面积闸后局部值 [m²] / Gated local area
    fRhoLoc      : REAL;                // 密度闸后局部值 [kg/m³] / Gated local density
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
    DL_MM_PER_M  : REAL := 1000.0;      // 1 m = 1000 mm 量纲系数 / Unit conversion factor m to mm
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_IceWaterFilmThkCalc := 0.0;
bValid                    := FALSE;
uErrorId                  := 16#0000_0000;
fMassLoc                  := 0.0;
fAreaLoc                  := 0.0;
fRhoLoc                   := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fIceMassKg = fIceMassKg) AND ((fIceMassKg - fIceMassKg) = 0.0)
AND (fSurfAreaM2 = fSurfAreaM2) AND ((fSurfAreaM2 - fSurfAreaM2) = 0.0)
AND (fRhoIceKgM3 = fRhoIceKgM3) AND ((fRhoIceKgM3 - fRhoIceKgM3) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜面积与密度域闸：分母侧，≤0 拒算（除零防护） / Area and density domain gate *)
IF (fSurfAreaM2 <= DL_FLOAT_EPS) OR (fRhoIceKgM3 <= DL_FLOAT_EPS) THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜输入负值收敛（判据与出口同源） / Negative input convergence *)
fMassLoc := fIceMassKg;
fAreaLoc := fSurfAreaM2;
fRhoLoc  := fRhoIceKgM3;
IF fMassLoc < 0.0 THEN
    fMassLoc := 0.0;
    uErrorId := 16#0001_0003;
END_IF

(* 段 5｜厚度折算 / Thickness conversion *)
FC_DL_IceWaterFilmThkCalc := fMassLoc / (fAreaLoc * fRhoLoc) * DL_MM_PER_M;

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_IceWaterFilmThkCalc <> FC_DL_IceWaterFilmThkCalc)
OR ((FC_DL_IceWaterFilmThkCalc - FC_DL_IceWaterFilmThkCalc) <> 0.0) THEN
    FC_DL_IceWaterFilmThkCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
