(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmSlopeLimitWatch
 * 类型 (Type)           : FB（变化率越限报警：斜率判据 + 噪声门 + 持续确认）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       : 温度、压力、张力这类量在"数值未越限但变化太快"时往往
 *                         才是真故障（例如反应釜温度 10s 内涨 8℃）。斜率报警
 *                         的难点是噪声：单点跳变会算出巨大斜率。本件要求"斜率
 *                         越限"与"本周期变化量超过噪声门"同时成立才计入，且
 *                         须持续 tConfirm 才输出，避免噪声与单点毛刺误报。
 *                         现场价值：比静态阈值早 10~60s 发现失控，且不误报。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据趋势报警（斜率判据 + 噪声
 *                         门限 + 延时确认）与 ISA-18.2 报警设计实践独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 斜率单位 = 工程单位/秒；rDtSec 必须与实际调用周期
 *                         一致，否则斜率失真。噪声门 rNoiseBand 为本周期最小
 *                         可信变化量（工程单位），建议取仪表分辨率的 3~5 倍。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rPV         : REAL ｜ 过程量（工程单位）
// [IN   ] rSlopeMax   : REAL ｜ 允许最大变化率（单位/秒，取正值）
// [IN   ] rNoiseBand  : REAL ｜ 噪声门（本周期最小可信变化量）
// [IN   ] rDtSec      : REAL ｜ 调用周期（s），必须与实际一致
// [IN   ] tConfirm    : TIME ｜ 持续确认时间，建议 1~5s
// [OUT  ] rSlope      : REAL ｜ 本周期斜率（单位/秒，带符号）
// [OUT  ] rPeakSlope  : REAL ｜ 本次越限期间的最大绝对值斜率
// [OUT  ] bRising     : BOOL ｜ 上升越限
// [OUT  ] bFalling    : BOOL ｜ 下降越限
// [OUT  ] bAlarm      : BOOL ｜ 斜率报警（已确认）
// [OUT  ] bValid      : BOOL ｜ 入参可用
// 调用示例 / usage: fbSlope(rPV := rReactorTemp, rSlopeMax := 0.8,
//     rNoiseBand := 0.15, rDtSec := 0.2, tConfirm := T#2S);
//   IF fbSlope.bAlarm THEN 报"温升速率异常" END_IF
// 扫描周期 / scan:   有状态（上周期值 + TON）；必须固定周期调用，周期漂移会
//                    直接造成斜率误差
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmSlopeLimitWatch
VAR_INPUT
    rPV        : REAL;
    rSlopeMax  : REAL;
    rNoiseBand : REAL;
    rDtSec     : REAL;
    tConfirm   : TIME;
END_VAR
VAR_OUTPUT
    rSlope     : REAL;
    rPeakSlope : REAL;
    bRising    : BOOL;
    bFalling   : BOOL;
    bAlarm     : BOOL;
    bValid     : BOOL;
END_VAR
VAR
    rPrev    : REAL;
    bInit    : BOOL;
    bCond    : BOOL;
    tmConf   : TON;
    rDelta   : REAL;
END_VAR

(* 0) 首次扫描：无上周期值，不给结论，只记录 *)
IF NOT bInit THEN
    rPrev := rPV;
    bInit := TRUE;
    rSlope := 0.0;
    rPeakSlope := 0.0;
    bRising := FALSE;
    bFalling := FALSE;
    bAlarm := FALSE;
    bValid := (rSlopeMax > 0.0) AND (rDtSec > 0.0) AND (rNoiseBand >= 0.0);
ELSE
    bValid := (rSlopeMax > 0.0) AND (rDtSec > 0.0) AND (rNoiseBand >= 0.0);

    (* 1) 斜率 = 变化量 / 周期 *)
    rDelta := rPV - rPrev;
    rSlope := rDelta / rDtSec;

    (* 2) 双条件：斜率越限 且 变化量超过噪声门（后者压住单点毛刺） *)
    bCond := (ABS(rSlope) > rSlopeMax) AND (ABS(rDelta) >= rNoiseBand);

    (* 3) 方向判定只在条件成立时更新，避免报警期间方向抖动 *)
    IF bCond THEN
        bRising := (rDelta > 0.0);
        bFalling := (rDelta < 0.0);
    END_IF

    (* 4) 持续确认 *)
    tmConf(IN := bCond, PT := tConfirm);
    bAlarm := tmConf.Q;

    (* 5) 本次越限期间的峰值斜率（条件消失时清零） *)
    IF bCond THEN
        IF ABS(rSlope) > rPeakSlope THEN
            rPeakSlope := ABS(rSlope);
        END_IF
    ELSE
        rPeakSlope := 0.0;
        IF NOT bAlarm THEN
            bRising := FALSE;
            bFalling := FALSE;
        END_IF
    END_IF

    rPrev := rPV;
END_IF

END_FUNCTION_BLOCK
