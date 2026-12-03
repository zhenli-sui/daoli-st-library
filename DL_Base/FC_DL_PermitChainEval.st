(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PermitChainEval
 * 中文功能 (Summary)    : 许可链逐项评估与剩余等待时间计算
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Base ｜ 族 F4 基础与重启
 * 复杂度   (Complexity) : C2 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : s 秒; 许可项 0/1 无量纲; 评分百分比 %
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_PermitChainEval : REAL
VAR_INPUT
    bP1 : BOOL := FALSE;   // 许可项 1 [-] / permit item 1
    bP2 : BOOL := FALSE;   // 许可项 2 [-] / permit item 2
    bP3 : BOOL := FALSE;   // 许可项 3 [-] / permit item 3
    bP4 : BOOL := FALSE;   // 许可项 4 [-] / permit item 4
    fWaitSec : REAL := 0.0;   // 已等待时长 [s] / elapsed wait [s]
    fLimitSec : REAL := 30.0;   // 许可等待上限 [s] / permit wait ceiling [s]
END_VAR
VAR_OUTPUT
    fScorePct : REAL;   // 许可满足率 [%] / permit satisfaction percent
    xAllOk : BOOL;   // 全部许可满足 / all permits satisfied
    fRemainSec : REAL;   // 剩余等待时间 [s]，为负表示已超时 / remaining wait, negative means overrun
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cPct : REAL := 100.0;   // 百分比换算 / percent scaling
    cItems : REAL := 4.0;   // 许可项总数 / permit item count
    cEps : REAL := 1.0E-6;   // 比较容差 / comparison tolerance
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    nOk : INT := 0;   // 已满足项数 / satisfied item count
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fScorePct := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xAllOk := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    fRemainSec := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fWaitSec = fWaitSec) AND ((fWaitSec - fWaitSec) = 0.0) AND (fLimitSec = fLimitSec) AND ((fLimitSec - fLimitSec) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fScorePct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xAllOk := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    fRemainSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fWaitSec < 0.0) OR (fWaitSec > 100000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fScorePct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xAllOk := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    fRemainSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fLimitSec <= 0.0) OR (fLimitSec > 3600.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fScorePct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xAllOk := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    fRemainSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
nOk := 0;                                       // 满足计数预置 / satisfied counter preset
IF bP1 THEN
    nOk := nOk + 1;                              // 许可 1 满足 / item 1 satisfied
END_IF
IF bP2 THEN
    nOk := nOk + 1;                              // 许可 2 满足 / item 2 satisfied
END_IF
IF bP3 THEN
    nOk := nOk + 1;                              // 许可 3 满足 / item 3 satisfied
END_IF
IF bP4 THEN
    nOk := nOk + 1;                              // 许可 4 满足 / item 4 satisfied
END_IF
fScorePct := (INT_TO_REAL(nOk) / cItems) * cPct; // 满足率百分数 / satisfaction percent
xAllOk    := (nOk = 4);                          // 四项全满足 / all four satisfied
fRemainSec := fLimitSec - fWaitSec;              // 剩余等待时间 [s] / remaining wait

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fScorePct = fScorePct) AND ((fScorePct - fScorePct) = 0.0) AND (fRemainSec = fRemainSec) AND ((fRemainSec - fRemainSec) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fScorePct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xAllOk := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    fRemainSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_PermitChainEval := fScorePct;                            // 返回值 / return value
END_FUNCTION
