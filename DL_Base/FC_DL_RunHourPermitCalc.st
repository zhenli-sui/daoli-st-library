(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RunHourPermitCalc
 * 中文功能 (Summary)    : 按运行小时与保养周期给出许可与降额比例
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Base ｜ 族 F4 基础与重启
 * 复杂度   (Complexity) : C2 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : h 小时; 百分比 %; 超保养周期后线性降额至 70%
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_RunHourPermitCalc : REAL
VAR_INPUT
    fRunHours : REAL := 0.0;   // 累计运行小时 [h] / accumulated run hours [h]
    fLimitHours : REAL := 0.0;   // 保养周期上限 [h] / maintenance interval [h]
    fOverHours : REAL := 0.0;   // 允许的超期宽限 [h] / allowed overrun grace [h]
END_VAR
VAR_OUTPUT
    fRemainH : REAL;   // 距保养剩余小时 [h] / hours remaining to service [h]
    fUsedPct : REAL;   // 周期已用比例 [%] / interval used percent [%]
    fDeratePct : REAL;   // 降额后允许负荷 [%] / derated load allowance [%]
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cHundred : REAL := 100.0;   // 百分比基准 / percent base
    cDerateLo : REAL := 70.0;   // 最大降额下限 [%] / derate floor [%]
    cEps : REAL := 1.0E-6;   // 除零判据下限 / divide-by-zero floor
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    fOverFrac : REAL := 0.0;   // 超期比例 [-] / overrun fraction
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fRemainH := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fUsedPct := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fDeratePct := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fRunHours = fRunHours) AND ((fRunHours - fRunHours) = 0.0) AND (fLimitHours = fLimitHours) AND ((fLimitHours - fLimitHours) = 0.0) AND (fOverHours = fOverHours) AND ((fOverHours - fOverHours) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fRemainH := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fUsedPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDeratePct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fRunHours < 0.0) OR (fRunHours > 1000000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fRemainH := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fUsedPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDeratePct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fLimitHours <= cEps) OR (fLimitHours > 1000000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fRemainH := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fUsedPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDeratePct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fOverHours < 0.0) OR (fOverHours > 100000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fRemainH := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fUsedPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDeratePct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fRemainH  := fLimitHours - fRunHours;           // 剩余小时 [h] / remaining hours
fUsedPct   := (fRunHours / fLimitHours) * cHundred;   // 分母已判正 / denominator proven positive
IF fRunHours <= fLimitHours THEN
    fDeratePct := cHundred;                      // 周期内不降额 / no derate inside interval
ELSE
    IF fOverHours > cEps THEN
        fOverFrac := (fRunHours - fLimitHours) / fOverHours;   // 超期比例 / overrun fraction
    ELSE
        fOverFrac := 1.0;                        // 无宽限即按满超期处理 / full overrun when no grace
    END_IF
    IF fOverFrac > 1.0 THEN
        fOverFrac := 1.0;                        // 超期比例钳 1 / clamp overrun fraction
    END_IF
    fDeratePct := cHundred - (fOverFrac * (cHundred - cDerateLo));   // 线性降额至 70% / linear derate
END_IF

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fRemainH = fRemainH) AND ((fRemainH - fRemainH) = 0.0) AND (fUsedPct = fUsedPct) AND ((fUsedPct - fUsedPct) = 0.0) AND (fDeratePct = fDeratePct) AND ((fDeratePct - fDeratePct) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fRemainH := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fUsedPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDeratePct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_RunHourPermitCalc := fDeratePct;                            // 返回值 / return value
END_FUNCTION
