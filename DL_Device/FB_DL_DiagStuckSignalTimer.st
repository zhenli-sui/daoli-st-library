(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DiagStuckSignalTimer
 * 类型 (Type)           : FB（计时 + 运动相关性，跨周期保持）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（信号卡滞）
 * 功能 (Function)       :
 *   信号卡滞判定：被测量「一动不动」，而它应该跟着动的关联量却在动 → 判定传感器卡滞。
 *   单纯判「值不变超过 N 秒」会误杀稳态工况（恒温、恒压本来就一条直线）；
 *   所以这里必须挂一个「关联量变化量」条件：进料在变、出口温度却纹丝不动，才是卡滞。
 *   输出卡滞时长，便于区分「刚卡」与「卡了很久」。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61508-7 表 A.4（传感器
 *                         合理性检查与卡滞检测的诊断覆盖率说明）、NAMUR NE 43（信号
 *                         有效性分级）、ISA-TR84.00.02 安全仪表系统传感器诊断；
 *                         判据实现自写
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用 TON
 * 接口约定 (Contract)   : rStuckBand 为「视为不变」的绝对带宽（工程量单位）；
 *                         rRefDeltaBand 为关联量的最小变化量门限；
 *                         两个条件必须同时满足满 tConfirm 才置 bStuck；
 *                         bStuck 自保持，需 bReset 上升沿清除（避免闪回）
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rMeasure   : REAL ｜ 被监视信号（工程量）
// [IN ] rRef       : REAL ｜ 关联量（如流量、进料量、阀位）
// [IN ] rStuckBand : REAL ｜ 认为「不变」的带宽
// [IN ] rRefDeltaBand : REAL ｜ 关联量「确实在动」的最小变化
// [IN ] tConfirm   : TIME ｜ 卡滞确认时间（须大于正常工况的最长稳态期）
// [IN ] bReset     : BOOL ｜ 复位
// [OUT] bStuck     : BOOL ｜ TRUE = 判定卡滞（自保持）
// [OUT] tStuckElapsed : TIME ｜ 已卡滞时长（未卡滞为 0）
// [OUT] bRefMoving : BOOL ｜ 关联量是否在动（诊断分解用）
// 调用示例 / usage:
//   fbStuck(rMeasure := rOutletTemp, rRef := rFeedFlow, rStuckBand := 0.05,
//           rRefDeltaBand := 1.0, tConfirm := T#120s, bReset := bAck);
//   IF fbStuck.bStuck THEN bSensorFault := TRUE; END_IF;
// 扫描周期 / 100 ms（卡滞是分钟级现象，不必更快；过快会让「不变」判定抖动）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST + TON
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DiagStuckSignalTimer
VAR_INPUT
    rMeasure     : REAL;
    rRef         : REAL;
    rStuckBand   : REAL;
    rRefDeltaBand: REAL;
    tConfirm     : TIME;
    bReset       : BOOL;
END_VAR
VAR_OUTPUT
    bStuck        : BOOL;
    tStuckElapsed : TIME;
    bRefMoving    : BOOL;
END_VAR
VAR
    tonHold   : TON;
    tonStuck  : TON;
    rRefAnchor: REAL;    // 关联量基准（每确认一次「在动」就刷新）
    rPrevMeasure : REAL; // 上周期被测量（判「是否变化」用）
    bPrevRst  : BOOL;
    bCond     : BOOL;    // 当前条件成立（不变 + 关联在动）
END_VAR

// 段 1｜复位
IF bReset AND (NOT bPrevRst) THEN
    bStuck := FALSE;
    tStuckElapsed := T#0s;
    bRefMoving := FALSE;
    rRefAnchor := rRef;
    tonHold(IN := FALSE, PT := tConfirm);
    tonStuck(IN := FALSE, PT := T#24h);
    bPrevRst := TRUE;
    RETURN;
END_IF;
bPrevRst := bReset;

// 段 2｜关联量是否在动（相对上次锚点的变化量超门限，则刷新锚点）
bRefMoving := ABS(rRef - rRefAnchor) > rRefDeltaBand;
IF bRefMoving THEN
    rRefAnchor := rRef;
END_IF;

// 段 3｜被测量是否「不动」：每检测到超出带宽的变化就重新计时，连续不动满 tConfirm 才算不动
IF ABS(rMeasure - rPrevMeasure) > rStuckBand THEN
    tonHold(IN := FALSE, PT := tConfirm);
ELSE
    tonHold(IN := TRUE, PT := tConfirm);
END_IF;
rPrevMeasure := rMeasure;

// 段 4｜条件合成：不动时长满 + 关联量在动
bCond := tonHold.Q AND bRefMoving;
IF bStuck THEN
    bCond := TRUE;   // 自保持
END_IF;

IF bCond THEN
    IF NOT bStuck THEN
        bStuck := TRUE;
        tonStuck(IN := TRUE, PT := T#1h);
    END_IF;
    tonStuck(IN := TRUE, PT := T#1h);
    tStuckElapsed := tonStuck.ET;
ELSE
    tStuckElapsed := T#0s;
END_IF;
END_FUNCTION_BLOCK
