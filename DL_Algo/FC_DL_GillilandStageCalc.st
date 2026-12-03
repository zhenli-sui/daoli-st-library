(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GillilandStageCalc
 * 中文功能 (Summary)    : Gilliland 关联式由回流比求理论板数
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Algo ｜ 族 F3 精馏塔
 * 复杂度   (Complexity) : C2 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : 板数与回流比无量纲; 关联式为经验式，适用 0 < X < 1
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_GillilandStageCalc : REAL
VAR_INPUT
    fR : REAL := 0.0;   // 操作回流比 [-] / operating reflux ratio
    fRmin : REAL := 0.0;   // 最小回流比 [-] / minimum reflux ratio
    fNmin : REAL := 0.0;   // 最小理论板数 [-] / minimum stage count
END_VAR
VAR_OUTPUT
    fN : REAL;   // 理论板数 [-] / theoretical stage count
    fX : REAL;   // Gilliland 横坐标 [-] / Gilliland abscissa
    fY : REAL;   // Gilliland 纵坐标 [-] / Gilliland ordinate
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cOne : REAL := 1.0;   // 单位 1 / unity
    cEps : REAL := 1.0E-9;   // 除零判据下限 / divide-by-zero floor
    cK1 : REAL := 54.4;   // 关联式分子常数 / correlation numerator constant
    cK2 : REAL := 11.0;   // 关联式分母常数项 / correlation denominator constant
    cK3 : REAL := 117.2;   // 关联式分母系数 / correlation denominator coefficient
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    fExpArg : REAL := 0.0;   // 指数宗量 [-] / exponent argument
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fN := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fX := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fY := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fR = fR) AND ((fR - fR) = 0.0) AND (fRmin = fRmin) AND ((fRmin - fRmin) = 0.0) AND (fNmin = fNmin) AND ((fNmin - fNmin) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fN := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fX := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fY := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fRmin < 0.0) OR (fRmin > 100.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fN := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fX := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fY := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fNmin <= 0.0) OR (fNmin > 500.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fN := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fX := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fY := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fR <= fRmin) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fN := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fX := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fY := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fX := (fR - fRmin) / (fR + cOne);               // 横坐标 X / abscissa
IF (fX <= 0.0) OR (fX >= cOne) THEN
    fX := 0.5;                                   // 越界退化为中性点 / degenerate neutral point
    uCause := cDom;                              // 记录域告警 / record domain warning
END_IF
fExpArg := ((cOne + (cK1 * fX)) / (cK2 + (cK3 * fX))) * ((fX - cOne) / SQRT(fX));  // 指数宗量
fY := cOne - EXP(fExpArg);                       // 纵坐标 Y / ordinate
IF fY >= 1.0 THEN
    fY := 0.99;                                  // 纵坐标上限钳位，防除零 / clamp to avoid divide by zero
END_IF
fN := (fY + fNmin) / (cOne - fY);                // N = (Y + Nmin)/(1 - Y) / stage count

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fN = fN) AND ((fN - fN) = 0.0) AND (fX = fX) AND ((fX - fX) = 0.0) AND (fY = fY) AND ((fY - fY) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fN := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fX := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fY := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_GillilandStageCalc := fN;                            // 返回值 / return value
END_FUNCTION
