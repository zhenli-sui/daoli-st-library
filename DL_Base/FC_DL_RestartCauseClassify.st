(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RestartCauseClassify
 * 中文功能 (Summary)    : 按优先级对重启起因分类并给出置信度
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Base ｜ 族 F4 基础与重启
 * 复杂度   (Complexity) : C2 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : 置信度百分比 %; 分类码为整数，优先级 看门狗 > 掉电 > 通讯 > 人工
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_RestartCauseClassify : REAL
VAR_INPUT
    bWatchdog : BOOL := FALSE;   // 看门狗复位记录 [-] / watchdog reset recorded
    bPowerLoss : BOOL := FALSE;   // 掉电保持记录 [-] / power loss recorded
    bCommLoss : BOOL := FALSE;   // 通讯中断记录 [-] / communication loss recorded
    bOperStop : BOOL := FALSE;   // 人工停机记录 [-] / operator stop recorded
    fDownSec : REAL := 0.0;   // 停机时长 [s] / downtime [s]
END_VAR
VAR_OUTPUT
    nCauseCode : INT;   // 分类码 1..4，0 表示未知 / class code
    fConfidence : REAL;   // 置信度 [%] / confidence [%]
    nHitCnt : INT;   // 同时命中的起因项数 / simultaneously matched cause count
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cCodeUnknown : INT := 0;   // 未知起因 / unknown cause
    cCodeWatchdog : INT := 1;   // 看门狗起因 / watchdog cause
    cCodePower : INT := 2;   // 掉电起因 / power loss cause
    cCodeComm : INT := 3;   // 通讯起因 / communication cause
    cCodeOper : INT := 4;   // 人工起因 / operator cause
    cPct : REAL := 100.0;   // 百分比换算 / percent scaling
    cFull : REAL := 4.0;   // 命中项数满值 / full hit count
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    nTmp : INT := 0;   // 临时命中计数 / temporary hit counter
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    nCauseCode := 0;                                     // 计数出口清零 / counter output zeroed
    fConfidence := 0.0;                                 // 实值出口安全预置 / real output safe preset
    nHitCnt := 0;                                     // 计数出口清零 / counter output zeroed
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fDownSec = fDownSec) AND ((fDownSec - fDownSec) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    nCauseCode := 0;                                     // 计数出口改写安全值 / counter output forced safe
    fConfidence := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    nHitCnt := 0;                                     // 计数出口改写安全值 / counter output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fDownSec < 0.0) OR (fDownSec > 100000000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    nCauseCode := 0;                                     // 计数出口改写安全值 / counter output forced safe
    fConfidence := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    nHitCnt := 0;                                     // 计数出口改写安全值 / counter output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
nTmp := 0;                                     // 命中计数预置 / hit counter preset
IF bWatchdog THEN
    nTmp := nTmp + 1;                            // 命中看门狗 / watchdog hit
END_IF
IF bPowerLoss THEN
    nTmp := nTmp + 1;                            // 命中掉电 / power hit
END_IF
IF bCommLoss THEN
    nTmp := nTmp + 1;                            // 命中通讯 / comm hit
END_IF
IF bOperStop THEN
    nTmp := nTmp + 1;                            // 命中人工 / operator hit
END_IF
nHitCnt := nTmp;                                 // 命中项数出口 / hit count output
IF bWatchdog THEN
    nCauseCode := cCodeWatchdog;                 // 最高优先级 / highest priority
ELSIF bPowerLoss THEN
    nCauseCode := cCodePower;                    // 次高优先级 / next priority
ELSIF bCommLoss THEN
    nCauseCode := cCodeComm;                     // 第三优先级 / third priority
ELSIF bOperStop THEN
    nCauseCode := cCodeOper;                     // 最低优先级 / lowest priority
ELSE
    nCauseCode := cCodeUnknown;                  // 无记录 / nothing recorded
END_IF
fConfidence := (INT_TO_REAL(nTmp) / cFull) * cPct;   // 命中比例转百分数 / hit ratio in percent

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fConfidence = fConfidence) AND ((fConfidence - fConfidence) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    nCauseCode := 0;                                     // 计数出口改写安全值 / counter output forced safe
    fConfidence := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    nHitCnt := 0;                                     // 计数出口改写安全值 / counter output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_RestartCauseClassify := fConfidence;                            // 返回值 / return value
END_FUNCTION
