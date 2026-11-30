(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrestFactorCalc
 * 中文功能 (Summary)    : 峰值因数与分贝值计算
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Algo ｜ 族 F1 旋转机械振动
 * 复杂度   (Complexity) : C1 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : 幅值同量纲「µm 或 g」; 峰值因数无量纲; dB 为 20·lg 定义
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_CrestFactorCalc : REAL
VAR_INPUT
    fPeakAbs : REAL := 0.0;   // 峰值绝对值 [µm] / absolute peak [µm]
    fRms : REAL := 0.0;   // 有效值 [µm] / RMS value [µm]
END_VAR
VAR_OUTPUT
    fCrest : REAL;   // 峰值因数 = 峰值 ÷ 有效值 [-] / crest factor
    fCrestDb : REAL;   // 峰值因数分贝值 [dB] / crest factor in dB
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cEps : REAL := 1.0E-9;   // 除零判据下限 / divide-by-zero floor
    cLn10 : REAL := 2.302585;   // 自然对数 10，用于 dB 换算 / ln of 10 for dB conversion
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fCrest := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fCrestDb := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fPeakAbs = fPeakAbs) AND ((fPeakAbs - fPeakAbs) = 0.0) AND (fRms = fRms) AND ((fRms - fRms) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fCrest := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fCrestDb := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fPeakAbs <= cEps) OR (fPeakAbs > 1000000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fCrest := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fCrestDb := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fRms <= cEps) OR (fRms > 1000000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fCrest := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fCrestDb := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fCrest := fPeakAbs / fRms;                       // 分母已判正 / denominator proven positive
IF fCrest > cEps THEN
    fCrestDb := 20.0 * (LN(fCrest) / cLn10);     // 20·lg(x) = 20·ln(x)/ln(10) / dB conversion
ELSE
    fCrestDb := 0.0;                             // 退化防御：保持安全侧 0 dB / degenerate guard
END_IF

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fCrest = fCrest) AND ((fCrest - fCrest) = 0.0) AND (fCrestDb = fCrestDb) AND ((fCrestDb - fCrestDb) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fCrest := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fCrestDb := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_CrestFactorCalc := fCrest;                            // 返回值 / return value
END_FUNCTION
