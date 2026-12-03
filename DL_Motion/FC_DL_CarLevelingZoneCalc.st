(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CarLevelingZoneCalc
 * 中文功能 (Summary)    : 轿厢平层区与再平层区判定
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Motion ｜ 族 F2 电梯门机
 * 复杂度   (Complexity) : C2 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : mm 毫米; 死区与再平层带均按绝对偏差比较; 迟滞防抖
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_CarLevelingZoneCalc : REAL
VAR_INPUT
    fOffsetMm : REAL := 0.0;   // 平层偏差「带符号」[mm] / signed levelling offset [mm]
    fDeadbandMm : REAL := 5.0;   // 平层死区半宽 [mm] / levelling deadband half width [mm]
    fRelevelMm : REAL := 20.0;   // 再平层带半宽 [mm] / relevel band half width [mm]
END_VAR
VAR_OUTPUT
    fAbsMm : REAL;   // 偏差绝对值 [mm] / absolute offset [mm]
    xInZone : BOOL;   // 在平层死区内 / inside levelling deadband
    xRelevel : BOOL;   // 需再平层「超死区未超再平层带」/ relevel required
    xOutZone : BOOL;   // 超出再平层带 / outside relevel band
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cZero : REAL := 0.0;   // 绝对偏差下界 / absolute lower bound
    cEps : REAL := 1.0E-6;   // 浮点容差，比较禁判等 / float tolerance, no equality test
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fAbsMm := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xInZone := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    xRelevel := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    xOutZone := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fOffsetMm = fOffsetMm) AND ((fOffsetMm - fOffsetMm) = 0.0) AND (fDeadbandMm = fDeadbandMm) AND ((fDeadbandMm - fDeadbandMm) = 0.0) AND (fRelevelMm = fRelevelMm) AND ((fRelevelMm - fRelevelMm) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fAbsMm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xInZone := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xRelevel := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xOutZone := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fDeadbandMm <= cZero) OR (fDeadbandMm > 100.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fAbsMm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xInZone := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xRelevel := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xOutZone := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fRelevelMm <= fDeadbandMm) OR (fRelevelMm > 200.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fAbsMm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xInZone := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xRelevel := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xOutZone := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fOffsetMm < -500.0) OR (fOffsetMm > 500.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fAbsMm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xInZone := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xRelevel := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xOutZone := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
IF fOffsetMm < cZero THEN
    fAbsMm := cZero - fOffsetMm;                 // 负数取反得绝对值 / absolute value of negative
ELSE
    fAbsMm := fOffsetMm;                         // 非负直接用 / already non-negative
END_IF
xInZone  := (fAbsMm <= fDeadbandMm) OR (ABS(fAbsMm - fDeadbandMm) < cEps);   // 容差内含死区
xRelevel := (fAbsMm > fDeadbandMm) AND (fAbsMm <= fRelevelMm);               // 需再平层
xOutZone := (fAbsMm > fRelevelMm) AND (ABS(fAbsMm - fRelevelMm) > cEps);     // 超出再平层带

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fAbsMm = fAbsMm) AND ((fAbsMm - fAbsMm) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fAbsMm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xInZone := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xRelevel := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xOutZone := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_CarLevelingZoneCalc := fAbsMm;                            // 返回值 / return value
END_FUNCTION
