(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SidebandIndexCalc
 * 中文功能 (Summary)    : 边带调制比与调制阶次指数计算
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Algo ｜ 族 F1 旋转机械振动
 * 复杂度   (Complexity) : C2 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : Hz 次每秒; 比值无量纲; 注：边带间距恒等于调制频率
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_SidebandIndexCalc : REAL
VAR_INPUT
    fCarrierHz : REAL := 0.0;   // 载波「啮合」频率 [Hz] / carrier frequency [Hz]
    fModHz : REAL := 0.0;   // 调制「故障」频率 [Hz] / modulation frequency [Hz]
    fSpanHz : REAL := 0.0;   // 分析带宽 [Hz] / analysis span [Hz]
END_VAR
VAR_OUTPUT
    fSideRatio : REAL;   // 调制比 = 调制频 ÷ 载波频 [-] / modulation ratio
    fIndexCnt : REAL;   // 带宽内可见边带条数 [-] / visible sideband count in span
    fSpacingHz : REAL;   // 边带间距 [Hz] / sideband spacing [Hz]
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cEps : REAL := 1.0E-9;   // 除零判据下限 / divide-by-zero floor
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fSideRatio := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fIndexCnt := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fSpacingHz := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fCarrierHz = fCarrierHz) AND ((fCarrierHz - fCarrierHz) = 0.0) AND (fModHz = fModHz) AND ((fModHz - fModHz) = 0.0) AND (fSpanHz = fSpanHz) AND ((fSpanHz - fSpanHz) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fSideRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fIndexCnt := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSpacingHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fCarrierHz <= cEps) OR (fCarrierHz > 100000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fSideRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fIndexCnt := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSpacingHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fModHz <= cEps) OR (fModHz > 100000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fSideRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fIndexCnt := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSpacingHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fSpanHz <= 0.0) OR (fSpanHz > 100000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fSideRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fIndexCnt := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSpacingHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fSpacingHz := fModHz;                            // 边带间距即调制频率 [Hz] / spacing equals mod Hz
fSideRatio := fModHz / fCarrierHz;               // 分母已在段3 判正 / denominator proven positive
fIndexCnt  := fSpanHz / fModHz;                  // 带宽内条数「含双侧共 N 条」/ count inside span

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fSideRatio = fSideRatio) AND ((fSideRatio - fSideRatio) = 0.0) AND (fIndexCnt = fIndexCnt) AND ((fIndexCnt - fIndexCnt) = 0.0) AND (fSpacingHz = fSpacingHz) AND ((fSpacingHz - fSpacingHz) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fSideRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fIndexCnt := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSpacingHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_SidebandIndexCalc := fSideRatio;                            // 返回值 / return value
END_FUNCTION
