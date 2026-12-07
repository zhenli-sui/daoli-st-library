(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OrderAmplitudeNormCalc
 * 中文功能 (Summary)    : 阶次幅值按参考转速归一化
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Algo ｜ 族 F1 旋转机械振动
 * 复杂度   (Complexity) : C1 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : µm 微米; 阶次无量纲; rpm 转每分钟; 归一化按幅值与转速成正比的一阶近似
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_OrderAmplitudeNormCalc : REAL
VAR_INPUT
    fAmpOrderUm : REAL := 0.0;   // 指定阶次幅值 [µm] / amplitude at the given order [µm]
    fOrderNo : REAL := 0.0;   // 阶次「倍频数」[-] / order number
    fRefRpm : REAL := 0.0;   // 参考转速 [rpm] / reference speed [rpm]
    fActRpm : REAL := 0.0;   // 当前转速 [rpm] / actual speed [rpm]
END_VAR
VAR_OUTPUT
    fNormUm : REAL;   // 归一化幅值 [µm] / normalised amplitude [µm]
    fOrderHz : REAL;   // 该阶次对应频率 [Hz] / frequency of that order [Hz]
    fSpeedRatio : REAL;   // 当前与参考转速比 [-] / actual to reference speed ratio
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cRpmPerHz : REAL := 60.0;   // 1 r/s = 60 r/min / rpm per Hz
    cOrderMax : REAL := 100.0;   // 阶次合理上限 / plausible order ceiling
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fNormUm := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fOrderHz := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fSpeedRatio := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fAmpOrderUm = fAmpOrderUm) AND ((fAmpOrderUm - fAmpOrderUm) = 0.0) AND (fOrderNo = fOrderNo) AND ((fOrderNo - fOrderNo) = 0.0) AND (fRefRpm = fRefRpm) AND ((fRefRpm - fRefRpm) = 0.0) AND (fActRpm = fActRpm) AND ((fActRpm - fActRpm) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fNormUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fOrderHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSpeedRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fAmpOrderUm <= 0.0) OR (fAmpOrderUm > 10000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fNormUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fOrderHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSpeedRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fOrderNo <= 0.0) OR (fOrderNo > cOrderMax) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fNormUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fOrderHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSpeedRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fRefRpm <= 0.0) OR (fRefRpm > 60000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fNormUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fOrderHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSpeedRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fActRpm <= 0.0) OR (fActRpm > 60000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fNormUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fOrderHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSpeedRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fSpeedRatio := fActRpm / fRefRpm;               // 分母已判正 / denominator proven positive
fNormUm    := fAmpOrderUm * fSpeedRatio;         // 归一化到参考转速 [µm] / normalise to reference speed
fOrderHz   := fOrderNo * (fActRpm / cRpmPerHz);  // 阶次 × 转频 = 频率 [Hz] / order times shaft Hz

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fNormUm = fNormUm) AND ((fNormUm - fNormUm) = 0.0) AND (fOrderHz = fOrderHz) AND ((fOrderHz - fOrderHz) = 0.0) AND (fSpeedRatio = fSpeedRatio) AND ((fSpeedRatio - fSpeedRatio) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fNormUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fOrderHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSpeedRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_OrderAmplitudeNormCalc := fNormUm;                            // 返回值 / return value
END_FUNCTION
