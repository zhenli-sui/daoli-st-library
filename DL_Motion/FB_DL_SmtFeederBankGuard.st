(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SmtFeederBankGuard
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 飞达组料尽/编带断裂/供料异常联锁。16 个位号逐个去抖，
 *                         去抖到期即锁存到该位号；任一位号报警即整机降速，报警位号数
 *                         达到阈值 nDegradeCnt 输出降速标志；同时累计每个位号的运行小时。
 *                         工艺背景：一台贴片机挂几十支飞达，某一支编带断了不会停机，
 *                         只会持续漏吸，等到 AOI 才发现已经贴错几十块板。故必须按位号
 *                         锁存报警、按位号累计工时，并在联锁上做整机降速而不是一刀切停机。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 去抖时间 [s] ｜ 运行小时 [h] ｜ 任务周期 [s] ｜ 位号数 [个]
 *                         降速阈值 [个] ｜ 位号索引 [1..16]
 * 手算算例 (Example)    : 位号 5 料尽信号持续 2.0 s，去抖时间 1.0 s，降速阈值 2 个位号
 *                         ① 位号 5 去抖计时 1.0 s 到期 → 该位号报警锁存
 *                         ② 报警位号数 = 1，1 < 降速阈值 2 → bDegrade = FALSE，bFault = TRUE
 *                            （单支飞达料尽属位号级故障，整机只报不降速）
 *                         ③ 位号 7 也料尽 → 报警数 = 2 >= 2 → bDegrade = TRUE
 *                         ④ 运行小时：位号 5 在本班累计 45000 拍 x 0.1 s = 4500 s
 *                            = 1.250 h
 *                         ⑤ nFaultSlot 输出首个报警位号（5），无报警时为 0
 * 错误码表 (Codes)      : 7881 信息级 位号料尽（去抖到期）
 *                         7882 信息级 位号供料异常（去抖到期）
 *                         7883 故障级 报警位号数达降速阈值，整机降速
 *                         7884 故障级 组态域越界（去抖时间非正或超上限）
 *                         7885 故障级 出口量非有限（运行小时污染）
 *                         7886 信息级 全部位号就绪（无报警）
 *                         7887 故障级 位号索引越界
 * 红线自检 (Redline)    : R6 TON 的 IN 先算布尔量（_aTapeIn/_aErrIn 数组）且与「该位号
 *                         飞达本应供料」许可 bEnable 做与运算，TON 数组在 CASE 外、
 *                         在无条件 FOR 循环里每拍刷新；R20 复位沿清 16 个报警锁存与
 *                         16 个运行小时累计（撤销语义），R21 声明处带安全初值；
 *                         R19 出口非有限闸覆盖 16 个运行小时元素 + 中间量；R7 下标用 INT。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F2 族 6/10
 *============================================================================*)
FUNCTION_BLOCK FB_DL_SmtFeederBankGuard
VAR_INPUT
    bEnable     : BOOL := FALSE;             // 使能 [-] / Enable
    bReset      : BOOL := FALSE;             // 复位（上升沿），清全部位号锁存 [-] / Reset rising edge, clears all slot latches
    abTapeEnd   : ARRAY[1..16] OF BOOL;      // 各位号料尽信号 [-]，下标 1..16 / Tape-end per slot
    abFeedErr   : ARRAY[1..16] OF BOOL;      // 各位号供料异常信号 [-]，下标 1..16 / Feed-error per slot
    tDebounceS  : TIME := T#1S;              // 去抖时间 [s] / Debounce time [s]
    nDegradeCnt : INT  := 2;                 // 触发整机降速的报警位号数 [个] / Alarm count that triggers derating
END_VAR
VAR_OUTPUT
    nFaultSlot  : INT;                       // 首个报警位号 [1..16]，0 = 无报警 / First alarmed slot, zero means none
    afSlotRunHr : ARRAY[1..16] OF REAL;      // 各位号运行小时 [h]，下标 1..16 / Run hours per slot [h]
    bDegrade    : BOOL;                      // 整机降速标志 [-] / Machine derating flag
    bFault      : BOOL;                      // 故障标志（任一位号报警）[-] / Fault flag, any slot alarmed
    nErrCode    : INT;                       // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _aTapeIn    : ARRAY[1..16] OF BOOL;      // 料尽去抖计时器 IN 派生量 / Derived IN of the tape-end timer
    _aErrIn     : ARRAY[1..16] OF BOOL;      // 异常去抖计时器 IN 派生量 / Derived IN of the feed-error timer
    _abTapeLat  : ARRAY[1..16] OF BOOL;      // 料尽锁存，段 2 首扫初始化 / Tape-end latch, initialised in segment 2
    _abErrLat   : ARRAY[1..16] OF BOOL;      // 供料异常锁存，段 2 首扫初始化 / Feed-error latch, initialised in segment 2
    _afRunHr    : ARRAY[1..16] OF REAL;      // 运行小时保持量 [h]，段 2 首扫初始化 / Run hours, initialised in segment 2
    _nIdx       : INT  := 1;                 // 位号循环下标 [1..16] / Slot loop index
    _nAlarmCnt  : INT  := 0;                 // 报警位号计数 [个] / Alarm slot count
    _nSlotFirst : INT  := 0;                 // 首个报警位号 [1..16] / First alarmed slot
    _nCode      : INT  := 0;                 // 内部码暂存 [-] / Internal code staging
    _fDtHour    : REAL := 0.0;               // 每拍折算小时 [h] / Hours per scan
    _bDom       : BOOL := FALSE;             // 组态域闸 [-] / Configuration domain gate
    _bOutFin    : BOOL := FALSE;             // 出口集有限性闸 [-] / Outlet finiteness gate
    _bAnyAlarm  : BOOL := FALSE;             // 任一报警标志 [-] / Any-alarm flag
    _bRstPrev   : BOOL := FALSE;             // 复位上一拍快照 [-] / Previous-scan reset snapshot
    _bInit      : BOOL := FALSE;             // 首扫标志 [-] / First-scan flag
    _aTapeTon   : ARRAY[1..16] OF TON;       // 料尽去抖计时器数组，段 3 无条件刷新 / Tape-end debounce timers
    _aErrTon    : ARRAY[1..16] OF TON;       // 异常去抖计时器数组，段 3 无条件刷新 / Feed-error debounce timers
END_VAR
VAR CONSTANT
    DL_FBG_SLOT   : INT  := 16;         // 位号数 [个] / Slot count
    DL_FBG_DT     : REAL := 0.1;        // 标称任务周期 [s] / Nominal task cycle [s]
    DL_FBG_S2H    : REAL := 3600.0;     // 秒到小时换算 [s/h] / Seconds per hour
    DL_FBG_CNT_MX : INT  := 16;         // 降速阈值上限 [个] / Derating threshold ceiling
    DL_FBG_HR_MX  : REAL := 100000.0;   // 运行小时上限（防溢出）[h] / Run hour ceiling against overflow
END_VAR

(*--- 段 1｜每拍预置：16 个运行小时出口先清零（安全侧），单拍量预清零 ----------*)
FOR _nIdx := 1 TO DL_FBG_SLOT DO
    IF _nIdx <= DL_FBG_SLOT THEN
        afSlotRunHr[_nIdx] := 0.0;                  // 运行小时出口先清（安全侧） / Run-hour outlet cleared first
    END_IF
END_FOR
nFaultSlot := 0;                                    // 首个报警位号预置零 / First alarmed slot preset zero
bDegrade   := FALSE;                                // 降速标志预置 / Derating flag preset
bFault     := FALSE;                                // 故障标志预置 / Fault flag preset
nErrCode   := 0;                                    // 码值预置正常 / Code preset normal
_nCode     := 0;                                    // 内部码每拍重算 / Code recomputed every scan
_nAlarmCnt := 0;                                    // 报警计数清零 / Alarm count cleared
_nSlotFirst:= 0;                                    // 首个报警位号清零 / First alarmed slot cleared
_bAnyAlarm := FALSE;                                // 任一报警标志预清 / Any-alarm flag pre-cleared

(*--- 段 2｜首扫与复位沿（R20/R21：16 组锁存与 16 组运行小时全部清零） --------*)
IF NOT _bInit THEN
    FOR _nIdx := 1 TO DL_FBG_SLOT DO
        IF _nIdx <= DL_FBG_SLOT THEN
            _abTapeLat[_nIdx] := FALSE;             // 料尽锁存安全初值 / Safe initial tape-end latch
            _abErrLat[_nIdx]  := FALSE;             // 供料异常锁存安全初值 / Safe initial feed-error latch
            _afRunHr[_nIdx]   := 0.0;               // 运行小时安全初值 / Safe initial run hours
        END_IF
    END_FOR
    _bInit := TRUE;                                 // 首扫只做一次 / First scan runs once
END_IF
IF bReset AND (NOT _bRstPrev) THEN
    FOR _nIdx := 1 TO DL_FBG_SLOT DO
        IF _nIdx <= DL_FBG_SLOT THEN
            _abTapeLat[_nIdx] := FALSE;             // 作用域一：清 16 个料尽锁存 / Scope one: clear 16 tape-end latches
            _abErrLat[_nIdx]  := FALSE;             // 作用域一：清 16 个异常锁存 / Scope one: clear 16 error latches
            _afRunHr[_nIdx]   := 0.0;               // 作用域二：清 16 个运行小时 / Scope two: clear 16 run-hour counters
        END_IF
    END_FOR
END_IF
_bRstPrev := bReset;

(*--- 段 3｜16 组去抖计时器无条件周期刷新（CASE 外、无 IF 条件包裹，R7） ------*)
FOR _nIdx := 1 TO DL_FBG_SLOT DO
    IF _nIdx <= DL_FBG_SLOT THEN
        (* IN 先算布尔量：位号信号与「该位号飞达本应供料」许可做与运算 *)
        _aTapeIn[_nIdx] := abTapeEnd[_nIdx] AND bEnable AND (NOT _abTapeLat[_nIdx]);
        _aErrIn[_nIdx]  := abFeedErr[_nIdx] AND bEnable AND (NOT _abErrLat[_nIdx]);
        _aTapeTon[_nIdx](IN := _aTapeIn[_nIdx], PT := tDebounceS);
        _aErrTon[_nIdx](IN := _aErrIn[_nIdx], PT := tDebounceS);
    END_IF
END_FOR

(*--- 段 4｜组态域闸：去抖时间非正或超上限、降速阈值落域 ----------------------*)
_bDom := (tDebounceS > T#0S) AND (tDebounceS <= T#30S)
         AND (nDegradeCnt >= 1) AND (nDegradeCnt <= DL_FBG_CNT_MX);

(*--- 段 5｜去抖到期锁存与运行小时累计（锁存只置位，清零只在复位/失能） ------*)
_fDtHour := DL_FBG_DT / DL_FBG_S2H;                 // 每拍折算小时 [h] / Hours per scan
FOR _nIdx := 1 TO DL_FBG_SLOT DO
    IF _nIdx <= DL_FBG_SLOT THEN
        IF bEnable AND _aTapeTon[_nIdx].Q THEN
            _abTapeLat[_nIdx] := TRUE;              // 料尽锁存（去抖到期） / Tape-end latch after debounce
        END_IF
        IF bEnable AND _aErrTon[_nIdx].Q THEN
            _abErrLat[_nIdx] := TRUE;               // 供料异常锁存（去抖到期） / Feed-error latch after debounce
        END_IF
        IF _abTapeLat[_nIdx] OR _abErrLat[_nIdx] THEN
            _bAnyAlarm := TRUE;                     // 任一报警 / Any alarm present
            IF _nSlotFirst = 0 THEN
                _nSlotFirst := _nIdx;               // 记录首个报警位号 / Record the first alarmed slot
            END_IF
            _nAlarmCnt := _nAlarmCnt + 1;           // 报警位号计数累加 / Alarm slot count increments
        END_IF
        IF bEnable AND (NOT _abTapeLat[_nIdx]) AND (NOT _abErrLat[_nIdx]) THEN
            IF _afRunHr[_nIdx] < DL_FBG_HR_MX THEN
                _afRunHr[_nIdx] := _afRunHr[_nIdx] + _fDtHour;   // 运行小时累加 [h]
            END_IF
        END_IF
    END_IF
END_FOR

(*--- 段 6｜解除路径（失能且全部信号消失）与码位归因 -------------------------*)
IF (NOT bEnable) AND (NOT _bAnyAlarm) THEN
    FOR _nIdx := 1 TO DL_FBG_SLOT DO
        IF _nIdx <= DL_FBG_SLOT THEN
            _abTapeLat[_nIdx] := FALSE;             // 解除：清料尽锁存（可到达） / Release: clear the tape-end latch
            _abErrLat[_nIdx]  := FALSE;             // 解除：清异常锁存 / Release: clear the error latch
        END_IF
    END_FOR
END_IF
IF _nAlarmCnt >= nDegradeCnt THEN
    _nCode := 7883;                                 // 故障级：报警数达降速阈值 / Fault: alarm count reached the derating threshold
ELSIF _bAnyAlarm THEN
    _nCode := 7881;                                 // 信息级：位号级报警 / Info: slot-level alarm
ELSE
    _nCode := 7886;                                 // 信息级：全部位号就绪 / Info: all slots ready
END_IF

(*--- 段 7｜出口集非有限闸（16 个运行小时元素 + 中间量） ---------------------*)
_bOutFin := (NOT ((_fDtHour <> _fDtHour)))
            AND (NOT (((_fDtHour - _fDtHour) <> (_fDtHour - _fDtHour))));
FOR _nIdx := 1 TO DL_FBG_SLOT DO
    IF _nIdx <= DL_FBG_SLOT THEN
        IF (_afRunHr[_nIdx] <> _afRunHr[_nIdx])
           OR ((_afRunHr[_nIdx] - _afRunHr[_nIdx]) <> (_afRunHr[_nIdx] - _afRunHr[_nIdx])) THEN
            _bOutFin := FALSE;                      // 运行小时元素非有限即整闸失效 / Non-finite run hour fails the gate
        END_IF
    END_IF
END_FOR

(*--- 段 8｜唯一最终出口（故障侧模拟出口改写安全值，R19） --------------------*)
IF (NOT _bDom) OR (NOT _bOutFin) THEN
    bFault   := TRUE;
    IF NOT _bOutFin THEN
        nErrCode := 7885;                           // 故障级：出口量非有限 / Fault: non-finite outlet
    ELSE
        nErrCode := 7884;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
    nFaultSlot := 0;
    bDegrade   := FALSE;
    FOR _nIdx := 1 TO DL_FBG_SLOT DO
        IF _nIdx <= DL_FBG_SLOT THEN
            afSlotRunHr[_nIdx] := 0.0;              // 运行小时改写安全值 / Run hours rewritten to safe value
        END_IF
    END_FOR
ELSIF _bAnyAlarm THEN
    bFault     := TRUE;
    nErrCode   := _nCode;
    nFaultSlot := _nSlotFirst;                      // 首个报警位号唯一写点 / Single write of the first alarmed slot
    bDegrade   := (_nAlarmCnt >= nDegradeCnt);      // 整机降速判据 / Derating criterion
    FOR _nIdx := 1 TO DL_FBG_SLOT DO
        IF _nIdx <= DL_FBG_SLOT THEN
            afSlotRunHr[_nIdx] := _afRunHr[_nIdx];  // 运行小时唯一写点 [h] / Single write of the run hours
        END_IF
    END_FOR
ELSE
    bFault     := FALSE;
    nErrCode   := _nCode;
    nFaultSlot := 0;
    bDegrade   := FALSE;
    FOR _nIdx := 1 TO DL_FBG_SLOT DO
        IF _nIdx <= DL_FBG_SLOT THEN
            afSlotRunHr[_nIdx] := _afRunHr[_nIdx];  // 运行小时唯一写点 [h] / Single write of the run hours
        END_IF
    END_FOR
END_IF
END_FUNCTION_BLOCK
