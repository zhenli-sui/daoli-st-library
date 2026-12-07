(*==============================================================================
 * 组件名称 (Component)  : FB_DL_FgdAbsorberLevelSeq
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（TON/R_TRIG/ABS），全 REAL 运算
 * 功能描述 (Function)   : 吸收塔液位与石膏排浆顺控（单状态机四相 + 故障相）：
 *                         eFgdLvlIdle  → 空闲，双出阀关，等待启动沿；
 *                         eFgdLvlFill  → 进浆建液位（进浆阀开），至高液位转保持；
 *                         eFgdLvlHold  → 液位达标保持，等待排浆许可；tHoldTimeout 内
 *                                        许可未到达 → 故障相（R98 eWait 相第二出口）；
 *                         eFgdLvlDrain → 石膏排浆（泵开），液位至低位且回最短
 *                                        运行时间到后回空闲并出完成脉冲；
 *                         eFgdLvlFault → 液位建立超时 / 排浆泵反馈丢失 / 保持相许可
 *                                        超时 / 非法状态兜底，双出阀关，故障码锁存
 *                                        至复位沿。
 *                       组态闸口径（R151）：液位两个设定值并入非有限双判，且配比
 *                       fLvlLowM < fLvlFillDoneM 不成立即进故障相；正常组态零行为
 *                       变更（缺省 2.0 m < 3.5 m 合规）。
 *                       同拍竞态口径：本拍合法事件（液位到达/许可沿）先于超时
 *                       迁移消化——到达判定写在超时判定之前。
 *                       bDone 语义：单拍脉冲，内部 _bDoneI 置位 → 统一出口映射。
 * 量纲说明 (Units)      : 液位 [m]；时间 [TIME]；典型 tLvlTimeout=30m、tDischMin=5m、
 *                       tHoldTimeout=10m。
 *                       同件双窗配比约束：tLvlTimeout > tDischMin（液位建立总时长
 *                       必须大于一次最短排浆时间，否则排浆窗无法在建立窗内完成）；
 *                       tHoldTimeout > tPumpFbDelay（许可等待窗须宽于泵反馈确认
 *                       延时，否则保持相先报许可超时）；液位判据配比
 *                       fLvlLowM < fLvlFillDoneM（运行时组态闸校验，见错误码 04C0）。
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0301 液位建立超时 ｜ 16#0001_0302 排浆泵反馈丢失
 *                         16#0001_0303 液位信号非有限 ｜ 16#0001_0304 非法状态兜底
 *                         16#0001_04BF 保持相排浆许可超时 ｜ 16#0001_04C0 液位组态非法
 *                         故障码锁存回放（_uFaultCode），清除沿：bReset 上升沿。
 *                         新增两码的反证（R90）：04BF 场景发生时双出阀已关、泵已停、
 *                         与「相=空闲」的正常静默态输出逐位相同，唯一可观测差异是
 *                         故障相驻留；0301 只在 Fill 相计时、0302 只在 Drain 相计时、
 *                         0303 是测量非有限，三者触发集合都不含「液位已达标且许可
 *                         未到」这一段，复用即把许可缺失误报成液位未建立/泵反馈丢失。
 *                         04C0 场景（设定值非有限或配比不成立）全部指令输出与正常
 *                         静默态相同，复用 0303 会把组态错报成现场仪表故障、把维护
 *                         引向仪表更换。
 *                         派号口径：0001_ 段 03xx 子带实扫 0300~03FF 无空槽，故按
 *                         实战规则 13「子带耗尽开新子带」占用 04BF/04C0 起的新槽；
 *                         属临时派号，随本轮 4 件整体码位重排由 S0 收口。
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 非有限闸覆盖液位入参 + 两个液位设定值 ｜ R5 ✓ 全变量双语注释
 *                         R6 ✓ ENUM+CASE+ELSE 兜底（每个成员独立标签）
 *                         R7 ✓ TON/R_TRIG 主体无条件刷新，禁入 CASE 段
 *                         R20 ✓ 停车/复位/撤使能清计数器并复位 TON.IN
 *                         R21 ✓ 保持量（_uFaultCode/nCycleCnt/_ePhase）显式初值
 *                         R98 ✓ eWait 类相（Hold）退出条件 2 条：许可成立 + 许可超时
 *                         R151 ✓ 参与判据的设定值（fLvlFillDoneM/fLvlLowM）全入组态域闸
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-A）
 *   2026-12-01  v1.0.0  R100 S6 定点修复（入库前）：相量声明对齐（_ePhase 内部量 +
 *                       ePhase 出口单点映射）、设定值并入非有限闸并加配比校验、
 *                       保持相增许可超时 TON；版本号随入库定，未另升。
 *============================================================================*)
TYPE E_DL_FgdLvlPhase :
(
    eFgdLvlIdle  := 0,                  // 空闲相 / Idle phase
    eFgdLvlFill  := 1,                  // 进浆建液位相 / Fill phase
    eFgdLvlHold  := 2,                  // 液位达标保持相 / Level hold phase
    eFgdLvlDrain := 3,                  // 石膏排浆相 / Slurry discharge phase
    eFgdLvlFault := 4                   // 故障相 / Fault phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_FgdAbsorberLevelSeq
VAR_INPUT
    bEnable      : BOOL;                // 使能，撤使能即安全停机 / Enable, dropping stops safely
    bStart       : BOOL;                // 启动指令（上升沿有效） / Start command (rising edge)
    bReset       : BOOL;                // 故障复位（上升沿有效） / Fault reset (rising edge)
    bDischEn     : BOOL;                // 排浆许可（下游允许） / Discharge permission from downstream
    fLevelM      : REAL;                // 吸收塔液位 [m] / Absorber level [m]
    fLvlFillDoneM: REAL := 3.5;         // 建液位完成判据 [m] / Fill-done level [m]
    fLvlLowM     : REAL := 2.0;         // 排浆结束低液位判据 [m] / Low level at drain end [m]
    bPumpRunFb   : BOOL;                // 排浆泵运行反馈 / Slurry pump running feedback
    tLvlTimeout  : TIME := T#30M;       // 液位建立超时窗 / Level build-up timeout window
    tDischMin    : TIME := T#5M;        // 排浆最短运行时间 / Minimum discharge run time
    tHoldTimeout : TIME := T#10M;       // 保持相许可等待超时窗 / Hold-phase permit timeout window
    tPumpFbDelay : TIME := T#10S;       // 泵反馈丢失确认延时 / Pump feedback loss confirm delay
END_VAR
VAR_OUTPUT
    ePhase       : E_DL_FgdLvlPhase := eFgdLvlIdle;  // 当前相（R21 安全侧初值）/ Current phase
    bCmdFeedValve: BOOL;                // 进浆阀指令 / Feed valve command
    bCmdPump     : BOOL;                // 排浆泵指令 / Slurry pump command
    bDone        : BOOL;                // 排浆完成单拍脉冲 / Discharge done one-shot pulse
    bError       : BOOL;                // 故障标志（与 _uFaultCode 同源） / Fault flag
    uErrorId     : UDINT;               // 故障码（锁存回放） / Latched fault code
    nCycleCnt    : UDINT := 0;          // 完成循环计数 [次]（R21 初值 0）/ Completed cycle count
END_VAR
VAR
    _uFaultCode  : UDINT := 0;          // 故障码锁存槽（R21 初值 0，复位沿清）/ Latched fault code slot
    _bDoneI      : BOOL := FALSE;       // 完成脉冲内部槽（R21 初值 FALSE）/ Internal done slot
    _bFaultLatch : BOOL := FALSE;       // 故障锁存位（R21 初值 FALSE）/ Fault latch bit
    _ePhase      : E_DL_FgdLvlPhase := eFgdLvlIdle;  // 相内部量（R21 安全侧初值，出口单点映射）/ Internal phase state
END_VAR
VAR
    tonLvlTo     : TON;                 // 液位建立超时定时器 / Level build-up timeout timer
    tonDischMin  : TON;                 // 排浆最短运行定时器 / Minimum discharge run timer
    tonHoldTo    : TON;                 // 保持相许可超时定时器 / Hold-phase permit timeout timer
    tonPumpFb    : TON;                 // 泵反馈丢失确认定时器 / Pump feedback confirm timer
    rtStart      : R_TRIG;              // 启动沿检测 / Start edge detector
    rtReset      : R_TRIG;              // 复位沿检测 / Reset edge detector
    bLvlFin      : BOOL;                // 液位信号有限性闸结果 / Level finiteness gate result
    bCfgFin      : BOOL;                // 液位设定值合法闸结果（有限 + 配比）/ Set-point validity gate result
END_VAR

(* 段 1｜非有限闸（R19 三集合并集：入参 ∪ 设定值 ∪ 本拍中间量）：故障安全，双出阀关
 *        / Non-finite gate over the level input and both level set-points *)
bLvlFin := (fLevelM = fLevelM) AND ((fLevelM - fLevelM) = 0.0);
(* 设定值双判 + 配比校验（R151）：低液位判据必须严格低于建液位判据 *)
bCfgFin := (fLvlFillDoneM = fLvlFillDoneM) AND ((fLvlFillDoneM - fLvlFillDoneM) = 0.0)
       AND (fLvlLowM = fLvlLowM) AND ((fLvlLowM - fLvlLowM) = 0.0)
       AND (fLvlLowM < fLvlFillDoneM);

(* 段 2｜定时器与边沿实例无条件周期刷新（R7，禁入 CASE 段） / Unconditional timer and edge refresh *)
tonLvlTo   (IN := (_ePhase = eFgdLvlFill) AND bEnable AND NOT _bFaultLatch, PT := tLvlTimeout);
tonDischMin(IN := (_ePhase = eFgdLvlDrain) AND bEnable AND NOT _bFaultLatch, PT := tDischMin);
tonHoldTo  (IN := (_ePhase = eFgdLvlHold) AND bEnable AND NOT _bFaultLatch, PT := tHoldTimeout);
tonPumpFb  (IN := bCmdPump AND (NOT bPumpRunFb) AND bEnable AND NOT _bFaultLatch, PT := tPumpFbDelay);
rtStart    (CLK := bStart);
rtReset    (CLK := bReset);

(* 段 3｜完成脉冲统一出口映射（两段式：本拍先映射后撤销） / Done pulse exit mapping *)
bDone := _bDoneI;
IF _bDoneI THEN
    _bDoneI := FALSE;
END_IF

(* 段 4｜复位沿处理（R20 作用域：清故障锁存 + 迁相回空闲 + 清计数 + 四只 TON.IN 同拍撤除
 *      （相离 Fill/Hold/Drain 且 _bFaultLatch 落 → IN=FALSE，ET 同拍清零）；不清快照类保持量，本件无） *)
IF rtReset.Q THEN
    _uFaultCode  := 0;
    _bFaultLatch := FALSE;
    bError       := FALSE;
    nCycleCnt    := 0;
    IF _ePhase = eFgdLvlFault THEN
        _ePhase := eFgdLvlIdle;
    END_IF
END_IF

(* 段 5｜撤使能安全停机（R20）：清计数与计时锁存、迁相回空闲；bEnable=FALSE 直入四只
 *      TON.IN，撤使能同拍撤计时（含 tonHoldTo）/ Disable safe stop *)
IF NOT bEnable THEN
    IF (_ePhase = eFgdLvlFill) OR (_ePhase = eFgdLvlDrain) THEN
        nCycleCnt := 0;
    END_IF
    IF _ePhase <> eFgdLvlFault THEN
        _ePhase := eFgdLvlIdle;
    END_IF
END_IF

(* 段 6｜状态机主体 / State machine body *)
CASE _ePhase OF

    eFgdLvlIdle:                        (* 空闲相：等待启动沿 / Idle: wait for start edge *)
        bCmdFeedValve := FALSE;
        bCmdPump      := FALSE;
        IF rtStart.Q AND bEnable AND bLvlFin AND bCfgFin AND (NOT _bFaultLatch) THEN
            _ePhase := eFgdLvlFill;     (* 拍 N 进入：启动沿成立；本拍置进浆阀；拍 N+1 转出 *)
        END_IF

    eFgdLvlFill:                        (* 进浆建液位相 / Fill phase *)
        bCmdFeedValve := TRUE;
        bCmdPump      := FALSE;
        (* 本拍合法事件优先于超时迁移（同拍竞态口径） / Valid event before timeout migration *)
        IF bLvlFin AND (fLevelM >= fLvlFillDoneM) THEN
            bCmdFeedValve := FALSE;
            _ePhase := eFgdLvlHold;
        ELSIF tonLvlTo.Q THEN
            bCmdFeedValve := FALSE;
            _uFaultCode  := 16#0001_0301;
            _bFaultLatch := TRUE;
            bError       := TRUE;
            _ePhase      := eFgdLvlFault;
        END_IF

    eFgdLvlHold:                        (* 液位达标保持相：等待排浆许可 / Hold phase *)
        bCmdFeedValve := FALSE;
        bCmdPump      := FALSE;
        IF bDischEn AND bEnable AND (NOT _bFaultLatch) THEN
            _ePhase := eFgdLvlDrain;    (* 拍 N 进入：许可成立；本拍关阀；拍 N+1 转出 *)
        ELSIF tonHoldTo.Q THEN
            (* 拍 N 进入：许可在 tHoldTimeout 内未到达；本拍停泵关阀并锁码；
             * 拍 N+1 驻留故障相等待复位沿（R98 eWait 相第二出口） *)
            bCmdFeedValve := FALSE;
            bCmdPump      := FALSE;
            _uFaultCode   := 16#0001_04BF;
            _bFaultLatch  := TRUE;
            bError        := TRUE;
            _ePhase       := eFgdLvlFault;
        END_IF

    eFgdLvlDrain:                       (* 石膏排浆相 / Drain phase *)
        bCmdFeedValve := FALSE;
        bCmdPump      := TRUE;
        (* 本拍合法事件优先：液位到位且最短时间已满足 → 完成 / Valid event first *)
        IF bLvlFin AND (fLevelM <= fLvlLowM) AND tonDischMin.Q THEN
            bCmdPump   := FALSE;
            _bDoneI    := TRUE;
            nCycleCnt  := nCycleCnt + 1;
            _ePhase    := eFgdLvlIdle;
        ELSIF bDischEn = FALSE THEN
            (* 许可中途消失：降级回保持相等待，不算故障 / Permission dropped: back to hold *)
            bCmdPump := FALSE;
            _ePhase  := eFgdLvlHold;
        ELSIF tonPumpFb.Q THEN
            bCmdPump     := FALSE;
            _uFaultCode  := 16#0001_0302;
            _bFaultLatch := TRUE;
            bError       := TRUE;
            _ePhase      := eFgdLvlFault;
        END_IF

    eFgdLvlFault:                       (* 故障相：双出阀关，码锁存回放 / Fault phase *)
        bCmdFeedValve := FALSE;
        bCmdPump      := FALSE;
        uErrorId      := _uFaultCode;

    ELSE                                (* 非法状态兜底 / Illegal state fallback *)
        bCmdFeedValve := FALSE;
        bCmdPump      := FALSE;
        _uFaultCode   := 16#0001_0304;
        _bFaultLatch  := TRUE;
        bError        := TRUE;
        _ePhase       := eFgdLvlFault;
END_CASE

(* 段 7｜组态与非有限兜底（R19/R151）：组态非法或液位失真即进故障相，出口写安全值
 *      组态闸先判 → 首因唯一，组态错不被测量错码覆盖 *)
IF bEnable AND (NOT bCfgFin) AND (_ePhase <> eFgdLvlFault) THEN
    _uFaultCode   := 16#0001_04C0;
    _bFaultLatch  := TRUE;
    bError        := TRUE;
    bCmdFeedValve := FALSE;
    bCmdPump      := FALSE;
    _ePhase       := eFgdLvlFault;
END_IF
IF (NOT bLvlFin) AND (_ePhase <> eFgdLvlFault) AND bEnable THEN
    _uFaultCode  := 16#0001_0303;
    _bFaultLatch := TRUE;
    bError       := TRUE;
    bCmdFeedValve := FALSE;
    bCmdPump      := FALSE;
    _ePhase       := eFgdLvlFault;
END_IF

(* 段 8｜故障码出口：锁存回放，非故障相清零回放值 / Fault code replay exit *)
IF _ePhase <> eFgdLvlFault THEN
    uErrorId := _uFaultCode;
END_IF

(* 段 9｜相角出口映射（R191 名实同源：内部量 _ePhase → 出口 ePhase，全件单点裁决，
 *      每条路径均执行，故每个 VAR_OUTPUT 在全部返回路径上有赋值） / Phase exit mapping *)
ePhase := _ePhase;

END_FUNCTION_BLOCK
