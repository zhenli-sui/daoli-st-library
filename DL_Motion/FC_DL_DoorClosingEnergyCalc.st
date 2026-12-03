(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DoorClosingEnergyCalc
 * 中文功能 (Summary)    : 门关闭动能与 EN 81 限速反算
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Motion ｜ 族 F2 电梯门机
 * 复杂度   (Complexity) : C1 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : kg 千克; m/s; J 焦耳，1 J = 1 kg·m²/s²; 限值 10 J
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_DoorClosingEnergyCalc : REAL
VAR_INPUT
    fMassKg : REAL := 0.0;   // 门扇等效质量 [kg] / equivalent door mass [kg]
    fSpeedMps : REAL := 0.0;   // 关门速度 [m/s] / closing speed [m/s]
END_VAR
VAR_OUTPUT
    fEnergyJ : REAL;   // 关门动能 [J] / closing kinetic energy [J]
    fMarginJ : REAL;   // 相对 10 J 限值余量 [J] / margin to the 10 J limit [J]
    fSpeedLimMps : REAL;   // 由 10 J 反算的限速 [m/s] / speed limit from 10 J [m/s]
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cLimitJ : REAL := 10.0;   // EN 81 关门动能限值 [J] / closing kinetic energy limit [J]
    cHalf : REAL := 0.5;   // 动能系数 1/2 / kinetic energy factor
    cEps : REAL := 1.0E-6;   // 除零与开方下限 / divide and sqrt floor
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    fTwo : REAL := 2.0;   // 开方内系数 2 / factor two inside sqrt
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fEnergyJ := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fMarginJ := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fSpeedLimMps := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fMassKg = fMassKg) AND ((fMassKg - fMassKg) = 0.0) AND (fSpeedMps = fSpeedMps) AND ((fSpeedMps - fSpeedMps) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fEnergyJ := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMarginJ := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSpeedLimMps := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fMassKg <= cEps) OR (fMassKg > 5000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fEnergyJ := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMarginJ := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSpeedLimMps := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fSpeedMps <= cEps) OR (fSpeedMps > 5.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fEnergyJ := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMarginJ := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSpeedLimMps := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fEnergyJ := cHalf * fMassKg * fSpeedMps * fSpeedMps;   // E = ½mv²，得 J / kinetic energy
fMarginJ  := cLimitJ - fEnergyJ;                          // 余量可为负 / margin may be negative
fSpeedLimMps := SQRT((fTwo * cLimitJ) / fMassKg);         // 由 10 J 反算限速 / speed limit from energy

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fEnergyJ = fEnergyJ) AND ((fEnergyJ - fEnergyJ) = 0.0) AND (fMarginJ = fMarginJ) AND ((fMarginJ - fMarginJ) = 0.0) AND (fSpeedLimMps = fSpeedLimMps) AND ((fSpeedLimMps - fSpeedLimMps) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fEnergyJ := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMarginJ := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSpeedLimMps := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_DoorClosingEnergyCalc := fEnergyJ;                            // 返回值 / return value
END_FUNCTION
