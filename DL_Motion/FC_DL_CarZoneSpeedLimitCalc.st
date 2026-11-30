(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CarZoneSpeedLimitCalc
 * 中文功能 (Summary)    : 轿厢位置分区限速与减速裕度计算
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Motion ｜ 族 F2 电梯门机
 * 复杂度   (Complexity) : C2 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : mm 毫米; m/s; 分区边界须单调「A < B」
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_CarZoneSpeedLimitCalc : REAL
VAR_INPUT
    fPosMm : REAL := 0.0;   // 轿厢位置 [mm] / car position [mm]
    fZoneAMm : REAL := 0.0;   // 减速起始位置 [mm] / deceleration start position [mm]
    fZoneBMm : REAL := 0.0;   // 停靠区边界位置 [mm] / landing zone boundary [mm]
    fLimAMps : REAL := 0.0;   // 区外限速 [m/s] / limit outside zone [m/s]
    fLimBMps : REAL := 0.0;   // 区内限速 [m/s] / limit inside zone [m/s]
END_VAR
VAR_OUTPUT
    fLimMps : REAL;   // 当前限速 [m/s] / active speed limit [m/s]
    fMarginPct : REAL;   // 限速占区外限速比例 [%] / limit as percent of outer limit [%]
    xSlowdown : BOOL;   // 已进入减速区 / inside deceleration zone
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cEps : REAL := 1.0E-6;   // 除零与容差下限 / divide and tolerance floor
    cPct : REAL := 100.0;   // 百分比换算系数 / percent scaling factor
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fLimMps := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fMarginPct := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xSlowdown := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fPosMm = fPosMm) AND ((fPosMm - fPosMm) = 0.0) AND (fZoneAMm = fZoneAMm) AND ((fZoneAMm - fZoneAMm) = 0.0) AND (fZoneBMm = fZoneBMm) AND ((fZoneBMm - fZoneBMm) = 0.0) AND (fLimAMps = fLimAMps) AND ((fLimAMps - fLimAMps) = 0.0) AND (fLimBMps = fLimBMps) AND ((fLimBMps - fLimBMps) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fLimMps := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMarginPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xSlowdown := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fZoneAMm >= fZoneBMm) OR (fZoneBMm > 100000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fLimMps := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMarginPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xSlowdown := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fLimAMps <= cEps) OR (fLimAMps > 20.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fLimMps := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMarginPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xSlowdown := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fLimBMps <= cEps) OR (fLimBMps > fLimAMps) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fLimMps := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMarginPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xSlowdown := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fPosMm < -1000.0) OR (fPosMm > 200000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fLimMps := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMarginPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xSlowdown := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
IF fPosMm >= fZoneBMm THEN
    fLimMps   := fLimBMps;                       // 停靠区内取低限速 / low limit inside landing zone
    xSlowdown := TRUE;                           // 已进入减速区 / slowdown active
ELSIF fPosMm >= fZoneAMm THEN
    fLimMps   := fLimAMps + ((fLimBMps - fLimAMps) * ((fPosMm - fZoneAMm) / (fZoneBMm - fZoneAMm)));  // A→B 线性降速：A 端取区外限速、B 端取区内限速 fLimBMps（ZoneB 自有上限，分母已由段3 域闸保证 > 0）
    xSlowdown := TRUE;                           // 减速段标志 / deceleration flagged
ELSE
    fLimMps   := fLimAMps;                       // 区外取高限速 / outer limit
    xSlowdown := FALSE;                          // 未减速 / not slowing
END_IF
fMarginPct := (fLimMps / fLimAMps) * cPct;       // 分母已判正 / denominator proven positive

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fLimMps = fLimMps) AND ((fLimMps - fLimMps) = 0.0) AND (fMarginPct = fMarginPct) AND ((fMarginPct - fMarginPct) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fLimMps := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMarginPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xSlowdown := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_CarZoneSpeedLimitCalc := fLimMps;                            // 返回值 / return value
END_FUNCTION
