(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PermitWaitTimeoutCalc
 * 中文功能 (Summary)    : 许可等待超时时间按链长与裕度计算
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Base ｜ 族 F4 基础与重启
 * 复杂度   (Complexity) : C1 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : s 秒; 项数为无量纲计数; 结果钳在 [下限, 上限]
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_PermitWaitTimeoutCalc : REAL
VAR_INPUT
    fBaseSec : REAL := 10.0;   // 单项基准等待 [s] / base wait per item [s]
    fItemCnt : REAL := 4.0;   // 许可链项数 [项] / permit chain item count
    fMarginPct : REAL := 20.0;   // 裕度 [%] / margin percent
    fCapSec : REAL := 120.0;   // 超时上限 [s] / timeout ceiling [s]
END_VAR
VAR_OUTPUT
    fTimeoutSec : REAL;   // 超时设定 [s] / timeout setting [s]
    fRawSec : REAL;   // 未钳位超时 [s] / unclamped timeout [s]
    xClamped : BOOL;   // 触发上限钳位 / ceiling clamp active
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cHundred : REAL := 100.0;   // 百分比基准 / percent base
    cFloorSec : REAL := 0.1;   // 超时下限 [s] / timeout floor [s]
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
    fTimeoutSec := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fRawSec := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xClamped := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fBaseSec = fBaseSec) AND ((fBaseSec - fBaseSec) = 0.0) AND (fItemCnt = fItemCnt) AND ((fItemCnt - fItemCnt) = 0.0) AND (fMarginPct = fMarginPct) AND ((fMarginPct - fMarginPct) = 0.0) AND (fCapSec = fCapSec) AND ((fCapSec - fCapSec) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fTimeoutSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRawSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xClamped := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fBaseSec <= 0.0) OR (fBaseSec > 600.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fTimeoutSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRawSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xClamped := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fItemCnt < 1.0) OR (fItemCnt > 64.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fTimeoutSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRawSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xClamped := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fMarginPct < 0.0) OR (fMarginPct > 500.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fTimeoutSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRawSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xClamped := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fCapSec <= 0.0) OR (fCapSec > 3600.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fTimeoutSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRawSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xClamped := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fRawSec := fBaseSec * fItemCnt * (1.0 + (fMarginPct / cHundred));  // 基准×项数×裕度 / base times items times margin
IF fRawSec > fCapSec THEN
    fTimeoutSec := fCapSec;                      // 上限钳位 [s] / clamp to ceiling
    xClamped    := TRUE;                         // 钳位标志 / clamp flag
ELSIF fRawSec < cFloorSec THEN
    fTimeoutSec := cFloorSec;                     // 下限钳位，防零超时 / clamp to floor
    xClamped    := TRUE;                          // 钳位标志 / clamp flag
ELSE
    fTimeoutSec := fRawSec;                       // 域内直取 / inside domain
    xClamped    := FALSE;                          // 未钳位 / no clamp
END_IF

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fTimeoutSec = fTimeoutSec) AND ((fTimeoutSec - fTimeoutSec) = 0.0) AND (fRawSec = fRawSec) AND ((fRawSec - fRawSec) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fTimeoutSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRawSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xClamped := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_PermitWaitTimeoutCalc := fTimeoutSec;                            // 返回值 / return value
END_FUNCTION
