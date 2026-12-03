(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GearMeshFreqCalc
 * 中文功能 (Summary)    : 齿轮啮合频率及其上下边带频率计算
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Algo ｜ 族 F1 旋转机械振动
 * 复杂度   (Complexity) : C1 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : rpm 转每分钟; Hz 次每秒; 1 Hz = 1 次/s; 1 min = 60 s
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_GearMeshFreqCalc : REAL
VAR_INPUT
    fShaftRpm : REAL := 0.0;   // 轴转速 [rpm] / shaft speed [rpm]
    fTeeth : REAL := 0.0;   // 齿数「无量纲，须 >= 1」/ tooth count, dimensionless, >= 1
END_VAR
VAR_OUTPUT
    fGmfHz : REAL;   // 啮合频率 [Hz] / gear mesh frequency [Hz]
    fShaftHz : REAL;   // 轴转频 [Hz] / shaft rotational frequency [Hz]
    fSideLoHz : REAL;   // 下边带 = 啮合 - 转频 [Hz] / lower sideband [Hz]
    fSideHiHz : REAL;   // 上边带 = 啮合 + 转频 [Hz] / upper sideband [Hz]
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cRpmPerHz : REAL := 60.0;   // rpm 与 Hz 换算：1 r/s = 60 r/min / rpm per Hz conversion
    cTeethMax : REAL := 500.0;   // 齿数合理上限 / plausible tooth-count ceiling
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fGmfHz := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fShaftHz := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fSideLoHz := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fSideHiHz := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fShaftRpm = fShaftRpm) AND ((fShaftRpm - fShaftRpm) = 0.0) AND (fTeeth = fTeeth) AND ((fTeeth - fTeeth) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fGmfHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fShaftHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSideLoHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSideHiHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fShaftRpm <= 0.0) OR (fShaftRpm > 60000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fGmfHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fShaftHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSideLoHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSideHiHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fTeeth < 1.0) OR (fTeeth > cTeethMax) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fGmfHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fShaftHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSideLoHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSideHiHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fShaftHz  := fShaftRpm / cRpmPerHz;              // 量纲：rpm ÷ 60 = Hz / rpm over 60 gives Hz
fGmfHz    := fTeeth * fShaftHz;                  // 齿数 × 转频 = 啮合频率 / teeth times shaft Hz
fSideLoHz := fGmfHz - fShaftHz;                  // 下边带 / lower sideband
fSideHiHz := fGmfHz + fShaftHz;                  // 上边带 / upper sideband

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fGmfHz = fGmfHz) AND ((fGmfHz - fGmfHz) = 0.0) AND (fShaftHz = fShaftHz) AND ((fShaftHz - fShaftHz) = 0.0) AND (fSideLoHz = fSideLoHz) AND ((fSideLoHz - fSideLoHz) = 0.0) AND (fSideHiHz = fSideHiHz) AND ((fSideHiHz - fSideHiHz) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fGmfHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fShaftHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSideLoHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSideHiHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_GearMeshFreqCalc := fGmfHz;                            // 返回值 / return value
END_FUNCTION
