(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShaftOrbitRatioCalc
 * 中文功能 (Summary)    : 轴心轨迹 2× 与 1× 幅值比及轨迹直径计算
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Algo ｜ 族 F1 旋转机械振动
 * 复杂度   (Complexity) : C2 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : µm 微米，1 µm = 0.001 mm; 比值无量纲; 机械跳动须先扣除
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_ShaftOrbitRatioCalc : REAL
VAR_INPUT
    fAmp1xUm : REAL := 0.0;   // 1× 幅值 [µm] / 1× amplitude [µm]
    fAmp2xUm : REAL := 0.0;   // 2× 幅值 [µm] / 2× amplitude [µm]
    fRunoutUm : REAL := 0.0;   // 机械跳动「慢转读数」[µm] / slow-roll runout [µm]
END_VAR
VAR_OUTPUT
    fOrbitRatio : REAL;   // 2× 与 1× 幅值比 [-] / ratio of 2× to corrected 1×
    fOrbitDiaUm : REAL;   // 轨迹直径 [µm] / orbit diameter [µm]
    fCorr1xUm : REAL;   // 扣跳动后的 1× 幅值 [µm] / runout-compensated 1× [µm]
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cEps : REAL := 1.0E-6;   // 除零判据下限 [µm] / divide-by-zero floor [µm]
    cDiaFactor : REAL := 2.0;   // 直径与半幅之和的换算系数 / half-amplitude to diameter factor
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fOrbitRatio := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fOrbitDiaUm := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fCorr1xUm := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fAmp1xUm = fAmp1xUm) AND ((fAmp1xUm - fAmp1xUm) = 0.0) AND (fAmp2xUm = fAmp2xUm) AND ((fAmp2xUm - fAmp2xUm) = 0.0) AND (fRunoutUm = fRunoutUm) AND ((fRunoutUm - fRunoutUm) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fOrbitRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fOrbitDiaUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fCorr1xUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fAmp1xUm <= 0.0) OR (fAmp1xUm > 10000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fOrbitRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fOrbitDiaUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fCorr1xUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fAmp2xUm < 0.0) OR (fAmp2xUm > 10000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fOrbitRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fOrbitDiaUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fCorr1xUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fRunoutUm < 0.0) OR (fRunoutUm >= fAmp1xUm) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fOrbitRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fOrbitDiaUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fCorr1xUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fCorr1xUm := fAmp1xUm - fRunoutUm;              // 矢量扣跳动，量纲同为 µm / vector runout removal
fOrbitRatio := fAmp2xUm / fCorr1xUm;             // 分母已由段3 保证 > 0 / denominator proven positive
fOrbitDiaUm := cDiaFactor * (fCorr1xUm + fAmp2xUm); // 峰峰直径 = 2 × 半幅之和 [µm]

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fOrbitRatio = fOrbitRatio) AND ((fOrbitRatio - fOrbitRatio) = 0.0) AND (fOrbitDiaUm = fOrbitDiaUm) AND ((fOrbitDiaUm - fOrbitDiaUm) = 0.0) AND (fCorr1xUm = fCorr1xUm) AND ((fCorr1xUm - fCorr1xUm) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fOrbitRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fOrbitDiaUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fCorr1xUm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_ShaftOrbitRatioCalc := fOrbitRatio;                            // 返回值 / return value
END_FUNCTION
