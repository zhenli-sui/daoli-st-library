(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FenskeStageCalc
 * 中文功能 (Summary)    : Fenske 全回流最小理论板数与向上取整
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Algo ｜ 族 F3 精馏塔
 * 复杂度   (Complexity) : C1 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : 摩尔分数无量纲; 板数取整按「先截断后按余量进位」
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_FenskeStageCalc : REAL
VAR_INPUT
    fXdist : REAL := 0.0;   // 塔顶轻组分摩尔分数 [-] / distillate light mole fraction
    fXbot : REAL := 0.0;   // 塔底轻组分摩尔分数 [-] / bottoms light mole fraction
    fAlphaTop : REAL := 0.0;   // 塔顶相对挥发度 [-] / top relative volatility
    fAlphaBot : REAL := 0.0;   // 塔底相对挥发度 [-] / bottom relative volatility
END_VAR
VAR_OUTPUT
    fNmin : REAL;   // 最小理论板数「含再沸器」[-] / minimum stages including reboiler
    fAlphaGeo : REAL;   // 几何平均挥发度 [-] / geometric mean volatility
    fNminCeil : REAL;   // 向上取整板数 [-] / ceiling stage count
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cOne : REAL := 1.0;   // 单位 1 / unity
    cEps : REAL := 1.0E-9;   // 除零与余量判据下限 / divide and remainder floor
    cAlphaMin : REAL := 1.0001;   // 挥发度须大于 1 / volatility must exceed unity
    cNmaxPlate : REAL := 200.0;   // 理论板数上限 [块]，板数不可能超过 200 / stage count ceiling
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    nCeil : INT := 0;   // 截断后的整数板数 [-] / truncated integer stage count
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fNmin := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fAlphaGeo := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fNminCeil := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fXdist = fXdist) AND ((fXdist - fXdist) = 0.0) AND (fXbot = fXbot) AND ((fXbot - fXbot) = 0.0) AND (fAlphaTop = fAlphaTop) AND ((fAlphaTop - fAlphaTop) = 0.0) AND (fAlphaBot = fAlphaBot) AND ((fAlphaBot - fAlphaBot) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fNmin := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fAlphaGeo := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fNminCeil := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fXdist <= 0.0) OR (fXdist >= cOne) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fNmin := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fAlphaGeo := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fNminCeil := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fXbot <= 0.0) OR (fXbot >= cOne) OR (fXbot >= fXdist) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fNmin := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fAlphaGeo := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fNminCeil := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fAlphaTop <= cAlphaMin) OR (fAlphaBot <= cAlphaMin) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fNmin := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fAlphaGeo := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fNminCeil := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fAlphaGeo := SQRT(fAlphaTop * fAlphaBot);       // 几何平均挥发度 / geometric mean volatility
fNmin := LN((fXdist / (cOne - fXdist)) * ((cOne - fXbot) / fXbot)) / LN(fAlphaGeo);  // Fenske 式
// R151：实数转整数前先做域钳制，防 REAL_TO_INT 回绕成负板数
IF fNmin > cNmaxPlate THEN
    uCause := cDom;                              // 成因落码：板数越可表域 / cause: stage count out of domain
    fNmin := cNmaxPlate;                         // 钳顶后再截断 / clamp ceiling before truncation
END_IF
IF fNmin < cOne THEN
    fNmin := cOne;                               // 下限钳到 1 块板 / clamp floor to one stage
END_IF
nCeil := REAL_TO_INT(fNmin);                     // 先截断，禁写 TRUNC+1 / truncate first, never plus one
IF (fNmin - INT_TO_REAL(nCeil)) > cEps THEN
    nCeil := nCeil + 1;                          // 有余量才进位 / increment only with remainder
END_IF
fNminCeil := INT_TO_REAL(nCeil);                 // 转回实型出口 / back to real for output

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fNmin = fNmin) AND ((fNmin - fNmin) = 0.0) AND (fAlphaGeo = fAlphaGeo) AND ((fAlphaGeo - fAlphaGeo) = 0.0) AND (fNminCeil = fNminCeil) AND ((fNminCeil - fNminCeil) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fNmin := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fAlphaGeo := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fNminCeil := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_FenskeStageCalc := fNmin;                            // 返回值 / return value
END_FUNCTION
