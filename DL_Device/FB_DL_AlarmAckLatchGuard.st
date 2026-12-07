(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmAckLatchGuard
 * 类型 (Type)           : FB（组确认锁存：确认不覆盖确认之后的新报警）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       : "一键确认"最常见的缺陷是把确认动作做成了"全清"：操作员
 *                         按下确认的瞬间，若同时有新报警进来，新报警会被这次
 *                         确认一并抹掉，且没有任何记录。正确语义是：确认只对
 *                         "按下那一刻已存在且条件已消失"的报警生效；条件仍在的
 *                         保持锁存；确认之后新出现的报警必须重新点亮。
 *                         本件按快照实现该语义，并输出"确认后新增"计数，供上层
 *                         判断是否需要二次确认。
 *                         现场价值：消除"报警被吃掉"的隐性失效，且行为可审计。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2 报警确认语义
 *                         （ack 不等于 clear）独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 位数组长度 16（可按项目扩展）。锁存规则：报警位为
 *                         TRUE 即置锁存；确认只清除"锁存且当前条件已消失"的位。
 *                         确认后新增 = 锁存中不属于本次确认快照的位。
 *                         bReset 清全部锁存（仅限调试，不应接入操作面板）。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aAlarm  : ARRAY[0..15] OF BOOL ｜ 实时报警位
// [IN   ] bAck    : BOOL ｜ 组确认（上升沿有效）
// [IN   ] bReset  : BOOL ｜ 全清（调试用）
// [OUT  ] aLatched: ARRAY[0..15] OF BOOL ｜ 锁存位（面板显示用）
// [OUT  ] nLatched: INT  ｜ 当前锁存位数
// [OUT  ] nUnacked: INT  ｜ 锁存中条件仍存在的位数（未消除）
// [OUT  ] nNewAfterAck : INT ｜ 确认后新增的锁存位数
// [OUT  ] bValid  : BOOL ｜ 入参可用
// 调用示例 / usage: fbAck(aAlarm := aAlarmBits, bAck := bAckBtn, bReset := FALSE);
//   FOR i := 0 TO 15 DO 面板灯[i] := fbAck.aLatched[i]; END_FOR
// 扫描周期 / scan:   有状态（锁存位 + 快照 + 边沿）；每周期调用，周期 100~500ms
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmAckLatchGuard
VAR_INPUT
    aAlarm : ARRAY[0..15] OF BOOL;
    bAck   : BOOL;
    bReset : BOOL;
END_VAR
VAR_OUTPUT
    aLatched    : ARRAY[0..15] OF BOOL;
    nLatched    : INT;
    nUnacked    : INT;
    nNewAfterAck: INT;
    bValid      : BOOL;
END_VAR
VAR
    aSnap     : ARRAY[0..15] OF BOOL;
    i         : INT;
    bAckPrev  : BOOL;
    bAckEdge  : BOOL;
END_VAR

bValid := TRUE;
bAckEdge := bAck AND NOT bAckPrev;
bAckPrev := bAck;

(* 1) 全清（仅调试） *)
IF bReset THEN
    FOR i := 0 TO 15 DO
        aLatched[i] := FALSE;
        aSnap[i] := FALSE;
    END_FOR
END_IF

(* 2) 置锁存：报警位为 TRUE 即锁存 *)
FOR i := 0 TO 15 DO
    IF aAlarm[i] THEN
        aLatched[i] := TRUE;
    END_IF
END_FOR

(* 3) 确认：先快照当前锁存集合，再只清除"条件已消失"的位 *)
IF bAckEdge THEN
    FOR i := 0 TO 15 DO
        aSnap[i] := aLatched[i];
        IF aLatched[i] AND NOT aAlarm[i] THEN
            aLatched[i] := FALSE;
        END_IF
    END_FOR
END_IF

(* 4) 统计：锁存数、未消除数、确认后新增数 *)
nLatched := 0;
nUnacked := 0;
nNewAfterAck := 0;
FOR i := 0 TO 15 DO
    IF aLatched[i] THEN
        nLatched := nLatched + 1;
        IF aAlarm[i] THEN
            nUnacked := nUnacked + 1;
        END_IF
        (* 属于锁存但不在最近一次确认快照内 → 确认之后新增 *)
        IF NOT aSnap[i] THEN
            nNewAfterAck := nNewAfterAck + 1;
        END_IF
    END_IF
END_FOR

END_FUNCTION_BLOCK
