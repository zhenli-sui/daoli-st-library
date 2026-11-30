(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShaftMisalignRatioCalc
 * 中文功能 (Summary)    : 不对中判据：2×、3× 与轴向 1× 幅值比
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Algo ｜ 族 F1 旋转机械振动
 * 复杂度   (Complexity) : C1 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : µm 微米; 比值无量纲; 判据阈值按 ISO 20816 径向幅值分档
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_ShaftMisalignRatioCalc : REAL
VAR_INPUT
    fAmp1xUm : REAL := 0.0;   // 径向 1× 幅值 [µm] / radial 1× amplitude [µm]
    fAmp2xUm : REAL := 0.0;   // 径向 2× 幅值 [µm] / radial 2× amplitude [µm]
    fAmp3xUm : REAL := 0.0;   // 径向 3× 幅值 [µm] / radial 3× amplitude [µm]
    fAxialUm : REAL := 0.0;   // 轴向 1× 幅值 [µm] / axial 1× amplitude [µm]
END_VAR
VAR_OUTPUT
    fMisRatio2 : REAL;   // 2×/1× 比值 [-] / 2× to 1× ratio
    fMisRatio3 : REAL;   // 3×/1× 比值 [-] / 3× to 1× ratio
    fAxialRatio : REAL;   // 轴向/径向比值 [-] / axial to radial ratio
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cEps : REAL := 1.0E-6;   // 除零判据下限 [µm] / divide-by-zero floor [µm]
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fMisRatio2 := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fMisRatio3 := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fAxialRatio := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fAmp1xUm = fAmp1xUm) AND ((fAmp1xUm - fAmp1xUm) = 0.0) AND (fAmp2xUm = fAmp2xUm) AND ((fAmp2xUm - fAmp2xUm) = 0.0) AND (fAmp3xUm = fAmp3xUm) AND ((fAmp3xUm - fAmp3xUm) = 0.0) AND (fAxialUm = fAxialUm) AND ((fAxialUm - fAxialUm) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fMisRatio2 := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMisRatio3 := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fAxialRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fAmp1xUm <= cEps) OR (fAmp1xUm > 10000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fMisRatio2 := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMisRatio3 := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fAxialRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fAmp2xUm < 0.0) OR (fAmp2xUm > 10000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fMisRatio2 := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMisRatio3 := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fAxialRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fAmp3xUm < 0.0) OR (fAmp3xUm > 10000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fMisRatio2 := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMisRatio3 := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fAxialRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fAxialUm < 0.0) OR (fAxialUm > 10000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fMisRatio2 := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMisRatio3 := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fAxialRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fMisRatio2 := fAmp2xUm / fAmp1xUm;              // 分母已判正 / denominator proven positive
fMisRatio3 := fAmp3xUm / fAmp1xUm;               // 3× 分量占比 / third harmonic share
fAxialRatio := fAxialUm / fAmp1xUm;              // 轴向抬升指示角不对中 / axial lift indicates angular misalignment

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fMisRatio2 = fMisRatio2) AND ((fMisRatio2 - fMisRatio2) = 0.0) AND (fMisRatio3 = fMisRatio3) AND ((fMisRatio3 - fMisRatio3) = 0.0) AND (fAxialRatio = fAxialRatio) AND ((fAxialRatio - fAxialRatio) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fMisRatio2 := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMisRatio3 := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fAxialRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_ShaftMisalignRatioCalc := fMisRatio2;                            // 返回值 / return value
END_FUNCTION
