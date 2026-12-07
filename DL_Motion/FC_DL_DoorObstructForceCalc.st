(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DoorObstructForceCalc
 * 中文功能 (Summary)    : 门阻挡力换算与安全限值余量
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Motion ｜ 族 F2 电梯门机
 * 复杂度   (Complexity) : C2 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : N 牛顿; Nm 牛米; mm→m 取 0.001; 1 kgf = 9.80665 N; 限值 150 N
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_DoorObstructForceCalc : REAL
VAR_INPUT
    fTorqueNm : REAL := 0.0;   // 门机输出转矩 [Nm] / door motor torque [Nm]
    fRadiusMm : REAL := 0.0;   // 作用半径 [mm] / effective radius [mm]
    fEffPct : REAL := 100.0;   // 传动效率 [%] / transmission efficiency [%]
END_VAR
VAR_OUTPUT
    fForceN : REAL;   // 阻挡力 [N] / obstruction force [N]
    fForceKgf : REAL;   // 阻挡力千克力当量 [kgf] / force in kgf
    fMarginN : REAL;   // 相对 150 N 限值的余量 [N] / margin to the 150 N limit [N]
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cMmToM : REAL := 0.001;   // 1 mm = 0.001 m / millimetre to metre
    cKgfPerN : REAL := 0.101972;   // 1 N = 0.101972 kgf，由 1 kgf = 9.80665 N 反算 / kgf per newton
    cLimitN : REAL := 150.0;   // 门阻挡力安全限值 [N] / obstruction force limit [N]
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    fRadiusM : REAL := 0.0;   // 作用半径 [m] / effective radius [m]
    fEffFrac : REAL := 0.0;   // 效率分数 [-] / efficiency fraction
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fForceN := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fForceKgf := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fMarginN := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fTorqueNm = fTorqueNm) AND ((fTorqueNm - fTorqueNm) = 0.0) AND (fRadiusMm = fRadiusMm) AND ((fRadiusMm - fRadiusMm) = 0.0) AND (fEffPct = fEffPct) AND ((fEffPct - fEffPct) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fForceN := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fForceKgf := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMarginN := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fTorqueNm < 0.0) OR (fTorqueNm > 1000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fForceN := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fForceKgf := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMarginN := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fRadiusMm <= cMmToM) OR (fRadiusMm > 1000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fForceN := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fForceKgf := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMarginN := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fEffPct <= 1.0) OR (fEffPct > 100.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fForceN := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fForceKgf := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMarginN := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fRadiusM := fRadiusMm * cMmToM;                 // mm 乘 0.001 得 m / millimetre to metre
fEffFrac := fEffPct / 100.0;                     // 百分比转分数 / percent to fraction
fForceN  := (fTorqueNm / fRadiusM) * fEffFrac;   // F = T/r × η，Nm/m = N / torque over radius
fForceKgf := fForceN * cKgfPerN;                 // N 乘 0.101972 得 kgf / newton to kgf
fMarginN := cLimitN - fForceN;                   // 余量可为负，表示超限 / negative means over limit

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fForceN = fForceN) AND ((fForceN - fForceN) = 0.0) AND (fForceKgf = fForceKgf) AND ((fForceKgf - fForceKgf) = 0.0) AND (fMarginN = fMarginN) AND ((fMarginN - fMarginN) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fForceN := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fForceKgf := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMarginN := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_DoorObstructForceCalc := fForceN;                            // 返回值 / return value
END_FUNCTION
