(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmShiftHandover
 * 类型 (Type)           : FB（有状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·班次交接
 * 功能 (Function)       :
 *   班次交接：统计未确认报警、其中高优先级条数、最久未确认时长，供交接班
 *   一键生成"待跟进清单"。未确认报警跨班丢失是实际生产中最常见的责任真空，
 *   本组件把"最久未确认分钟数"作为显式输出，交班时不看条数只看它。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2-2016 第 11.2 节
 *                         （shift handover 与未确认报警处理要求）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数
 * 接口约定 (Contract)   : 最多跟踪 24 条未确认报警；超出计 nOverflow
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   bNewAlarm : 新报警上升沿 ；nCode 报警码 ；nSev 1..4
//   bAckAll   : 本拍执行"全部确认"（交接前确认已完成处理的）
//   bShiftEnd : 交班时刻（输出一次快照就绪）
//   nNowMin   : 当前分钟计数
// 计算口径 / formula: 未确认时长 = nNowMin - 入队时刻
// 调用示例 / usage:
//   fbHand(bNewAlarm := bNew, nCode := 305, nSev := 2, nNowMin := nMin,
//          bShiftEnd := bEnd, nPending => nPend, bReady => bRdy,
//          nOldestAgeMin => nAge);
// 扫描周期 / 每 100 ms
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmShiftHandover
VAR_INPUT
    bNewAlarm : BOOL;
    nCode     : INT;
    nSev      : INT;
    bAckAll   : BOOL;
    bShiftEnd : BOOL;
    nNowMin   : DINT;
END_VAR
VAR_OUTPUT
    nPending     : INT;    // 未确认条数
    nHighPending : INT;    // 未确认且 1..2 级
    nOldestAgeMin: DINT;   // 最久未确认分钟数
    bReady       : BOOL;   // 交接快照就绪（交班沿置一，读后由上层清）
    nOverflow    : INT;    // 因容量溢出未纳入跟踪的条数
END_VAR
VAR
    aCode : ARRAY[1..24] OF DINT;
    aSev  : ARRAY[1..24] OF DINT;
    aTime : ARRAY[1..24] OF DINT;
    aUsed : ARRAY[1..24] OF DINT;
    i : INT;
    bPrevNew : BOOL;
    bPrevEnd : BOOL;
END_VAR

// 段 1｜写入（找第一个空位）
IF bNewAlarm AND (NOT bPrevNew) THEN
    i := 0;
    IF (nSev >= 1) AND (nSev <= 4) AND (nCode >= 0) THEN
        FOR i := 1 TO 24 DO
            IF aUsed[i] = 0 THEN
                aCode[i] := nCode;
                aSev[i] := nSev;
                aTime[i] := nNowMin;
                aUsed[i] := 1;
                EXIT;
            END_IF;
        END_FOR;
        IF i > 24 THEN
            nOverflow := nOverflow + 1;
        END_IF;
    END_IF;
END_IF;
bPrevNew := bNewAlarm;

// 段 2｜全部确认
IF bAckAll THEN
    FOR i := 1 TO 24 DO
        aUsed[i] := 0;
        aCode[i] := 0;
        aTime[i] := 0;
    END_FOR;
END_IF;

// 段 3｜统计
nPending := 0;
nHighPending := 0;
nOldestAgeMin := 0;
FOR i := 1 TO 24 DO
    IF aUsed[i] = 1 THEN
        nPending := nPending + 1;
        IF (aSev[i] = 1) OR (aSev[i] = 2) THEN
            nHighPending := nHighPending + 1;
        END_IF;
        IF (nNowMin - aTime[i]) > nOldestAgeMin THEN
            nOldestAgeMin := nNowMin - aTime[i];
        END_IF;
    END_IF;
END_FOR;

// 段 4｜交班沿
IF bShiftEnd AND (NOT bPrevEnd) THEN
    bReady := TRUE;
END_IF;
bPrevEnd := bShiftEnd;
END_FUNCTION_BLOCK
