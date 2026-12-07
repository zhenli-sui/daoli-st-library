(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmFirstOutPick
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警诊断·首出故障
 * 功能 (Function)       :
 *   首出故障定位：跳闸瞬间多路保护同时动作时，用各路上跳时间戳取最早者为主因，
 *      时间差 ≤ 2 ms（同一扫描周期）判并列并提示。
 *      为什么必须按时间戳而不是按通道号：并行动作里"先动的"才是根因，
 *      按通道号取会固定偏袒小编号，历史故障报告因此长期错指。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61508 附录故障诊断、ISA-18.2 首出（first-out）约定、IEC 61131-3 时间戳语义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT
 * 接口约定 (Contract)   : 输入四路跳闸位与各自上跳时间戳（ms），输出首出通道、首出时标、并列标志
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] bT1            : BOOL     ｜ 第1路跳闸
// [IN  ] bT2            : BOOL     ｜ 第2路跳闸
// [IN  ] bT3            : BOOL     ｜ 第3路跳闸
// [IN  ] bT4            : BOOL     ｜ 第4路跳闸
// [IN  ] fTs1           : REAL     ｜ 第1路上跳时标 ms
// [IN  ] fTs2           : REAL     ｜ 第2路上跳时标 ms
// [IN  ] fTs3           : REAL     ｜ 第3路上跳时标 ms
// [IN  ] fTs4           : REAL     ｜ 第4路上跳时标 ms
// [OUT ] nFirstIdx      : INT      ｜ 首出通道号 0=无
// [OUT ] fFirstTs       : REAL     ｜ 首出时标 ms
// [OUT ] bTie           : BOOL     ｜ 并列
// [OUT ] bAny           : BOOL     ｜ 有跳闸
// [LOC ] fBestTs        : REAL     ｜ 当前最早时标
// 计算口径 / formula:
//   首出 = argmin(时间戳, 通道号) 于已动集；并列 = |ts(i)−ts(best)| ≤ 2 ms
// 调用示例 / usage:
//   bV := FC_DL_AlarmFirstOutPick(bT1 := FALSE, bT2 := TRUE, bT3 := TRUE,
//                 bT4 := FALSE, fTs1 := 0.0, fTs2 := 120.0,
//                 fTs3 := 118.0, fTs4 := 0.0, nFirstIdx => 3,
//                 fFirstTs => 118.0, bTie => TRUE, bAny => TRUE);
//         // 通道 3 早 2 ms，通道 2 落在并列阈值内：首出 3、并列 TRUE：nFirstIdx=3；fFirstTs=118.0；bTie=TRUE；bAny=TRUE
// 扫描周期 / scan:  跳闸事件触发或 10~50 ms 快任务调用；时间戳由调用方在上升沿用 R_TRIG 记录
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmFirstOutPick : BOOL
VAR_INPUT
    bT1            : BOOL                    ;  // 第1路跳闸 / Trip 1
    bT2            : BOOL                    ;  // 第2路跳闸 / Trip 2
    bT3            : BOOL                    ;  // 第3路跳闸 / Trip 3
    bT4            : BOOL                    ;  // 第4路跳闸 / Trip 4
    fTs1           : REAL                    ;  // 第1路上跳时标 ms / Timestamp 1
    fTs2           : REAL                    ;  // 第2路上跳时标 ms / Timestamp 2
    fTs3           : REAL                    ;  // 第3路上跳时标 ms / Timestamp 3
    fTs4           : REAL                    ;  // 第4路上跳时标 ms / Timestamp 4
END_VAR
VAR_OUTPUT
    nFirstIdx      : INT                     ;  // 首出通道号 0=无 / First-out channel
    fFirstTs       : REAL                    ;  // 首出时标 ms / First-out timestamp
    bTie           : BOOL                    ;  // 并列 / Tie
    bAny           : BOOL                    ;  // 有跳闸 / Any trip
END_VAR
VAR
    fBestTs        : REAL                    ;  // 当前最早时标 / Earliest timestamp
END_VAR
VAR CONSTANT
    DL_B5_TIE_MS              : REAL     := 2.0              ;  // 并列时差阈值 ms / Tie window
    DL_B5_TS_MAX_MS           : REAL     := 86400000.0       ;  // 时标硬上限（24 h） / Timestamp cap
END_VAR
(* 段 0：出口预置 *)
FC_DL_AlarmFirstOutPick := FALSE;
nFirstIdx := 0; fFirstTs := 0.0; bTie := FALSE; bAny := FALSE;
fBestTs := DL_B5_TS_MAX_MS + 1.0;

(* 段 1：逐路比较时间戳，最早者胜，同刻取通道号小者 *)
IF bT1 AND (fTs1 > 0.0) AND (fTs1 <= DL_B5_TS_MAX_MS) THEN
    bAny := TRUE;
    IF fTs1 < fBestTs THEN fBestTs := fTs1; nFirstIdx := 1; END_IF;
END_IF;
IF bT2 AND (fTs2 > 0.0) AND (fTs2 <= DL_B5_TS_MAX_MS) THEN
    bAny := TRUE;
    IF fTs2 < fBestTs THEN fBestTs := fTs2; nFirstIdx := 2; END_IF;
END_IF;
IF bT3 AND (fTs3 > 0.0) AND (fTs3 <= DL_B5_TS_MAX_MS) THEN
    bAny := TRUE;
    IF fTs3 < fBestTs THEN fBestTs := fTs3; nFirstIdx := 3; END_IF;
END_IF;
IF bT4 AND (fTs4 > 0.0) AND (fTs4 <= DL_B5_TS_MAX_MS) THEN
    bAny := TRUE;
    IF fTs4 < fBestTs THEN fBestTs := fTs4; nFirstIdx := 4; END_IF;
END_IF;

(* 段 2：并列检测（时差在阈值内且非首出通道） *)
IF bAny THEN
    fFirstTs := fBestTs;
    IF (nFirstIdx <> 1) AND bT1 AND (fTs1 > 0.0) AND ((fTs1 - fBestTs) <= DL_B5_TIE_MS) THEN bTie := TRUE; END_IF;
    IF (nFirstIdx <> 2) AND bT2 AND (fTs2 > 0.0) AND ((fTs2 - fBestTs) <= DL_B5_TIE_MS) THEN bTie := TRUE; END_IF;
    IF (nFirstIdx <> 3) AND bT3 AND (fTs3 > 0.0) AND ((fTs3 - fBestTs) <= DL_B5_TIE_MS) THEN bTie := TRUE; END_IF;
    IF (nFirstIdx <> 4) AND bT4 AND (fTs4 > 0.0) AND ((fTs4 - fBestTs) <= DL_B5_TIE_MS) THEN bTie := TRUE; END_IF;
END_IF;

FC_DL_AlarmFirstOutPick := bAny;
END_FUNCTION
