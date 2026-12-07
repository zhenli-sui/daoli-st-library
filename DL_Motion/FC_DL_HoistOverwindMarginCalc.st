(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HoistOverwindMarginCalc
 * 中文功能 (Summary)    : 提升机过卷余量与限位裕度计算
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Motion ｜ 族 F5 提升机
 * 复杂度   (Complexity) : C1 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : m 米; mm = 0.001 m; 余量为负表示已越限
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_HoistOverwindMarginCalc : REAL
VAR_INPUT
    fHookPosM : REAL := 0.0;   // 吊钩当前位置 [m] / hook position [m]
    fOverTopM : REAL := 0.0;   // 过卷限位位置 [m] / overwind limit position [m]
    fSlowdownM : REAL := 0.0;   // 减速起始距离 [m] / slowdown start distance [m]
END_VAR
VAR_OUTPUT
    fMarginM : REAL;   // 过卷余量 [m] / overwind margin [m]
    fMarginMm : REAL;   // 过卷余量 [mm] / overwind margin [mm]
    xSlowReq : BOOL;   // 需减速 / slowdown required
    xOverLimit : BOOL;   // 已越过卷限位 / overwind limit crossed
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cMmPerM : REAL := 1000.0;   // 1 m = 1000 mm / millimetre per metre
    cEps : REAL := 1.0E-6;   // 比较容差 / comparison tolerance
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fMarginM := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fMarginMm := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xSlowReq := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    xOverLimit := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fHookPosM = fHookPosM) AND ((fHookPosM - fHookPosM) = 0.0) AND (fOverTopM = fOverTopM) AND ((fOverTopM - fOverTopM) = 0.0) AND (fSlowdownM = fSlowdownM) AND ((fSlowdownM - fSlowdownM) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fMarginM := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMarginMm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xSlowReq := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xOverLimit := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fOverTopM <= 0.0) OR (fOverTopM > 10000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fMarginM := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMarginMm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xSlowReq := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xOverLimit := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fSlowdownM <= 0.0) OR (fSlowdownM >= fOverTopM) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fMarginM := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMarginMm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xSlowReq := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xOverLimit := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fHookPosM < -1000.0) OR (fHookPosM > 12000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fMarginM := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMarginMm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xSlowReq := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xOverLimit := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fMarginM   := fOverTopM - fHookPosM;            // 余量 = 限位 - 当前位置 [m] / margin to limit
fMarginMm  := fMarginM * cMmPerM;                // m 乘 1000 得 mm / metre to millimetre
xOverLimit := (fMarginM <= cEps);                // 余量非正即越限 / non-positive margin means over limit
xSlowReq   := (fMarginM <= fSlowdownM) AND (NOT xOverLimit);   // 进入减速带但未越限 / inside slowdown band

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fMarginM = fMarginM) AND ((fMarginM - fMarginM) = 0.0) AND (fMarginMm = fMarginMm) AND ((fMarginMm - fMarginMm) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fMarginM := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fMarginMm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xSlowReq := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xOverLimit := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_HoistOverwindMarginCalc := fMarginM;                            // 返回值 / return value
END_FUNCTION
