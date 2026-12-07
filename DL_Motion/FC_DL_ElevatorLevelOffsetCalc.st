(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ElevatorLevelOffsetCalc
 * 中文功能 (Summary)    : 编码器计数换算平层偏差
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Motion ｜ 族 F2 电梯门机
 * 复杂度   (Complexity) : C1 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : mm 毫米; µm 微米，1 mm = 1000 µm; counts 增量计数; pitch 每转位移 mm
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_ElevatorLevelOffsetCalc : REAL
VAR_INPUT
    fCounts : REAL := 0.0;   // 平层位置编码器计数增量 [pcs] / levelling encoder count delta
    fPitchMm : REAL := 0.0;   // 丝杠或曳引轮每转位移 [mm/rev] / travel per revolution [mm/rev]
    fPulsesRev : REAL := 0.0;   // 编码器每转脉冲数 [pcs/rev] / encoder pulses per revolution
END_VAR
VAR_OUTPUT
    fOffsetMm : REAL;   // 平层偏差 [mm] / levelling offset [mm]
    fOffsetUm : REAL;   // 平层偏差 [µm] / levelling offset [µm]
    fCountsRev : REAL;   // 等效转数 [rev] / equivalent revolutions [rev]
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cMmToUm : REAL := 1000.0;   // 1 mm = 1000 µm / millimetre to micrometre
    cEps : REAL := 1.0E-6;   // 除零判据下限 / divide-by-zero floor
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fOffsetMm := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fOffsetUm := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fCountsRev := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fCounts = fCounts) AND ((fCounts - fCounts) = 0.0) AND (fPitchMm = fPitchMm) AND ((fPitchMm - fPitchMm) = 0.0) AND (fPulsesRev = fPulsesRev) AND ((fPulsesRev - fPulsesRev) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fOffsetMm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fOffsetUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fCountsRev := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fPitchMm <= cEps) OR (fPitchMm > 1000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fOffsetMm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fOffsetUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fCountsRev := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fPulsesRev <= cEps) OR (fPulsesRev > 1000000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fOffsetMm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fOffsetUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fCountsRev := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fCounts < -1000000.0) OR (fCounts > 1000000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fOffsetMm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fOffsetUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fCountsRev := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fCountsRev := fCounts / fPulsesRev;             // 计数除每转脉冲 = 转数 / counts over pulses per rev
fOffsetMm  := fCountsRev * fPitchMm;             // 转数乘每转位移 = mm / revolutions times pitch
fOffsetUm  := fOffsetMm * cMmToUm;               // mm 乘 1000 得 µm / millimetre to micrometre

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fOffsetMm = fOffsetMm) AND ((fOffsetMm - fOffsetMm) = 0.0) AND (fOffsetUm = fOffsetUm) AND ((fOffsetUm - fOffsetUm) = 0.0) AND (fCountsRev = fCountsRev) AND ((fCountsRev - fCountsRev) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fOffsetMm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fOffsetUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fCountsRev := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_ElevatorLevelOffsetCalc := fOffsetMm;                            // 返回值 / return value
END_FUNCTION
