(*==============================================================================
 * 组件名称 (Component)  : FB_DL_CokeOvenPushSeq
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（TON/R_TRIG），全 BOOL 运算
 * 功能描述 (Function)   : 推焦-装煤-平煤顺序控制（单状态机四相 + 故障相）：
 *                         eCokeSeqIdle  → 空闲，三指令全关，等待启动沿 + 推焦许可；
 *                         eCokeSeqPush  → 推焦（bCmdPush），收到推焦到位信号转装煤；
 *                         eCokeSeqCoal  → 装煤（bCmdCoal），收到装煤完成信号转平煤；
 *                         eCokeSeqLevel → 平煤（bCmdLeveller），收到平煤完成信号
 *                                         出完成脉冲回空闲；
 *                         eCokeSeqFault → 各相超时 / 运行反馈丢失 / 非法状态兜底，
 *                                         三指令全关，故障码锁存至复位沿。
 *                       同拍竞态口径：本拍完成信号沿先于该相超时迁移消化。
 *                       bDone 语义：单拍脉冲，内部 _bDoneI 置位 → 统一出口映射。
 * 量纲说明 (Units)      : 全 BOOL 与 TIME；典型 tPushTo=3m、tCoalTo=8m、tLevTo=4m。
 *                       同件双窗配比约束：tCoalTo > tPushTo（装煤时长常规长于推焦，
 *                       若配置颠倒说明组态错位）；三超时窗均应大于 tFbDelay。
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0401 推焦超时 ｜ 16#0001_0402 装煤超时
 *                         16#0001_0403 平煤超时 ｜ 16#0001_0404 运行反馈丢失
 *                         16#0001_0405 非法状态兜底（清除沿：bReset 上升沿）
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 N/A（纯 BOOL 判据）｜ R5 ✓ 全变量双语注释
 *                         R6 ✓ ENUM+CASE+ELSE 兜底（每个成员独立标签）
 *                         R7 ✓ TON/R_TRIG 主体无条件刷新，禁入 CASE 段
 *                         R20 ✓ 停车/复位/撤使能清计数器并复位 TON.IN
 *                         R21 ✓ 保持量（_uFaultCode/nCycleCnt/_ePhase）显式初值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-B）
 *   2026-12-01  v1.0.0  R100 S6 定点修复（入库前）：相量声明对齐（_ePhase 内部量 +
 *                       ePhase 出口单点映射），函数体 21 处引用零改动；版本号随入库定。
 *============================================================================*)
TYPE E_DL_CokeSeqPhase :
(
    eCokeSeqIdle  := 0,                 // 空闲相 / Idle phase
    eCokeSeqPush  := 1,                 // 推焦相 / Pushing phase
    eCokeSeqCoal  := 2,                 // 装煤相 / Coal charging phase
    eCokeSeqLevel := 3,                 // 平煤相 / Levelling phase
    eCokeSeqFault := 4                  // 故障相 / Fault phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_CokeOvenPushSeq
VAR_INPUT
    bEnable      : BOOL;                // 使能，撤使能即安全停机 / Enable, dropping stops safely
    bStart       : BOOL;                // 启动指令（上升沿有效） / Start command (rising edge)
    bReset       : BOOL;                // 故障复位（上升沿有效） / Fault reset (rising edge)
    bPushPermit  : BOOL;                // 推焦许可联锁（炉门开启等） / Pushing permission interlock
    bPushDoneI   : BOOL;                // 推焦到位信号 / Pushing in-position signal
    bCoalDoneI   : BOOL;                // 装煤完成信号 / Coal charging done signal
    bLevDoneI    : BOOL;                // 平煤完成信号 / Levelling done signal
    bRunFb       : BOOL;                // 设备运行总反馈（任一相动作中应有）/ Overall running feedback
    tPushTo      : TIME := T#3M;        // 推焦超时窗 / Pushing timeout window
    tCoalTo      : TIME := T#8M;        // 装煤超时窗 / Coal charging timeout window
    tLevTo       : TIME := T#4M;        // 平煤超时窗 / Levelling timeout window
    tFbDelay     : TIME := T#10S;       // 运行反馈丢失确认延时 / Feedback loss confirm delay
END_VAR
VAR_OUTPUT
    ePhase       : E_DL_CokeSeqPhase := eCokeSeqIdle;  // 当前相（R21 安全侧初值）/ Current phase
    bCmdPush     : BOOL;                // 推焦指令 / Pushing command
    bCmdCoal     : BOOL;                // 装煤指令 / Coal charging command
    bCmdLeveller : BOOL;                // 平煤指令 / Leveller command
    bDone        : BOOL;                // 全流程完成单拍脉冲 / Full cycle done one-shot pulse
    bError       : BOOL;                // 故障标志（与 _uFaultCode 同源） / Fault flag
    uErrorId     : UDINT;               // 故障码（锁存回放） / Latched fault code
    nCycleCnt    : UDINT := 0;          // 完成循环计数 [次]（R21 初值 0）/ Completed cycle count
END_VAR
VAR
    _uFaultCode  : UDINT := 0;          // 故障码锁存槽（R21 初值 0，复位沿清）/ Latched fault code slot
    _bDoneI      : BOOL := FALSE;       // 完成脉冲内部槽（R21 初值 FALSE）/ Internal done slot
    _bFaultLatch : BOOL := FALSE;       // 故障锁存位（R21 初值 FALSE）/ Fault latch bit
    _ePhase      : E_DL_CokeSeqPhase := eCokeSeqIdle;  // 相内部量（R21 安全侧初值，出口单点映射）/ Internal phase state
END_VAR
VAR
    tonPushTo    : TON;                 // 推焦超时定时器 / Pushing timeout timer
    tonCoalTo    : TON;                 // 装煤超时定时器 / Coal charging timeout timer
    tonLevTo     : TON;                 // 平煤超时定时器 / Levelling timeout timer
    tonFbLoss    : TON;                 // 运行反馈丢失确认定时器 / Feedback loss confirm timer
    rtStart      : R_TRIG;              // 启动沿检测 / Start edge detector
    rtReset      : R_TRIG;              // 复位沿检测 / Reset edge detector
END_VAR

METHOD NegTestMethod : BOOL
VAR_INPUT
    xM : BOOL; // 测试入参 / test input
END_VAR
NegTestMethod := xM;

(* 段 1｜定时器与边沿实例无条件周期刷新（R7，禁入 CASE 段） / Unconditional timer and edge refresh *)
tonPushTo(IN := (_ePhase = eCokeSeqPush) AND bEnable AND NOT _bFaultLatch, PT := tPushTo);
tonCoalTo(IN := (_ePhase = eCokeSeqCoal) AND bEnable AND NOT _bFaultLatch, PT := tCoalTo);
tonLevTo (IN := (_ePhase = eCokeSeqLevel) AND bEnable AND NOT _bFaultLatch, PT := tLevTo);
tonFbLoss(IN := bEnable AND (NOT bRunFb) AND (_ePhase <> eCokeSeqIdle)
              AND (_ePhase <> eCokeSeqFault) AND NOT _bFaultLatch, PT := tFbDelay);
rtStart  (CLK := bStart);
rtReset  (CLK := bReset);

(* 段 2｜完成脉冲统一出口映射（两段式） / Done pulse exit mapping *)
bDone := _bDoneI;
IF _bDoneI THEN
    _bDoneI := FALSE;
END_IF

(* 段 3｜复位沿处理（R20 作用域：清故障锁存 + 迁相回空闲 + 清计数） *)
IF rtReset.Q THEN
    _uFaultCode  := 0;
    _bFaultLatch := FALSE;
    bError       := FALSE;
    nCycleCnt    := 0;
    IF _ePhase = eCokeSeqFault THEN
        _ePhase := eCokeSeqIdle;
    END_IF
END_IF

(* 段 4｜撤使能安全停机（R20）：清计数迁相 / Disable safe stop *)
IF NOT bEnable THEN
    IF _ePhase <> eCokeSeqFault THEN
        nCycleCnt := 0;
        _ePhase   := eCokeSeqIdle;
    END_IF
END_IF

(* 段 5｜状态机主体 / State machine body *)
CASE _ePhase OF

    eCokeSeqIdle:                       (* 空闲相 / Idle phase *)
        bCmdPush     := FALSE;
        bCmdCoal     := FALSE;
        bCmdLeveller := FALSE;
        IF rtStart.Q AND bEnable AND bPushPermit AND (NOT _bFaultLatch) THEN
            _ePhase := eCokeSeqPush;    (* 拍 N 进入：启动沿 + 许可成立；拍 N+1 转出 *)
        END_IF

    eCokeSeqPush:                       (* 推焦相 / Pushing phase *)
        bCmdPush     := TRUE;
        bCmdCoal     := FALSE;
        bCmdLeveller := FALSE;
        (* 本拍完成信号优先于超时迁移（同拍竞态口径） / Done signal before timeout *)
        IF bPushDoneI THEN
            bCmdPush := FALSE;
            _ePhase  := eCokeSeqCoal;
        ELSIF tonPushTo.Q THEN
            bCmdPush     := FALSE;
            _uFaultCode  := 16#0001_0401;
            _bFaultLatch := TRUE;
            bError       := TRUE;
            _ePhase      := eCokeSeqFault;
        END_IF

    eCokeSeqCoal:                       (* 装煤相 / Coal charging phase *)
        bCmdPush     := FALSE;
        bCmdCoal     := TRUE;
        bCmdLeveller := FALSE;
        IF bCoalDoneI THEN
            bCmdCoal := FALSE;
            _ePhase  := eCokeSeqLevel;
        ELSIF tonCoalTo.Q THEN
            bCmdCoal     := FALSE;
            _uFaultCode  := 16#0001_0402;
            _bFaultLatch := TRUE;
            bError       := TRUE;
            _ePhase      := eCokeSeqFault;
        END_IF

    eCokeSeqLevel:                      (* 平煤相 / Levelling phase *)
        bCmdPush     := FALSE;
        bCmdCoal     := FALSE;
        bCmdLeveller := TRUE;
        IF bLevDoneI THEN
            bCmdLeveller := FALSE;
            _bDoneI      := TRUE;
            nCycleCnt    := nCycleCnt + 1;
            _ePhase      := eCokeSeqIdle;
        ELSIF tonLevTo.Q THEN
            bCmdLeveller := FALSE;
            _uFaultCode  := 16#0001_0403;
            _bFaultLatch := TRUE;
            bError       := TRUE;
            _ePhase      := eCokeSeqFault;
        END_IF

    eCokeSeqFault:                      (* 故障相：三指令全关，码锁存回放 / Fault phase *)
        bCmdPush     := FALSE;
        bCmdCoal     := FALSE;
        bCmdLeveller := FALSE;
        uErrorId     := _uFaultCode;

    ELSE                                (* 非法状态兜底 / Illegal state fallback *)
        bCmdPush     := FALSE;
        bCmdCoal     := FALSE;
        bCmdLeveller := FALSE;
        _uFaultCode  := 16#0001_0405;
        _bFaultLatch := TRUE;
        bError       := TRUE;
        _ePhase      := eCokeSeqFault;
END_CASE

(* 段 6｜运行反馈丢失兜底：动作相中反馈持续丢失 → 进故障相 / Feedback loss fallback *)
IF tonFbLoss.Q AND (_ePhase <> eCokeSeqFault) THEN
    _uFaultCode  := 16#0001_0404;
    _bFaultLatch := TRUE;
    bError       := TRUE;
    bCmdPush     := FALSE;
    bCmdCoal     := FALSE;
    bCmdLeveller := FALSE;
    _ePhase      := eCokeSeqFault;
END_IF

(* 段 7｜故障码出口：锁存回放，非故障相清零回放值 / Fault code replay exit *)
IF _ePhase <> eCokeSeqFault THEN
    uErrorId := _uFaultCode;
END_IF

(* 段 8｜相角出口映射（R191 名实同源：内部量 _ePhase → 出口 ePhase，全件单点裁决，
 *      每条路径均执行，故每个 VAR_OUTPUT 在全部返回路径上有赋值） / Phase exit mapping *)
ePhase := _ePhase;

END_FUNCTION_BLOCK
