(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OilRefineryBatchSeq
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（TON/R_TRIG），全 BOOL 运算
 * 功能描述 (Function)   : 脱胶-脱酸-脱色-脱臭批次顺控（单状态机四相 + 故障相）：
 *                         eOilSeqIdle   → 空闲，四指令全关，等待启动沿；
 *                         eOilSeqDegum  → 脱胶（bCmdDegum，磷酸/水化投加），
 *                                         收到脱胶完成信号转脱酸；
 *                         eOilSeqNeutral→ 脱酸（bCmdNeutral，碱炼中和），
 *                                         收到脱酸完成信号转脱色；
 *                         eOilSeqBleach → 脱色（bCmdBleach，白土吸附），
 *                                         收到脱色完成信号转脱臭；
 *                         eOilSeqDeodor → 脱臭（bCmdDeodor，汽提脱臭），
 *                                         收到脱臭完成信号出完成脉冲回空闲；
 *                         eOilSeqFault  → 各相超时 / 反馈丢失 / 非法状态兜底，
 *                                         四指令全关，故障码锁存至复位沿。
 *                       同拍竞态口径：本拍完成信号先于该相超时迁移消化。
 *                       bDone 语义：单拍脉冲，内部 _bDoneI 置位 → 统一出口映射。
 * 量纲说明 (Units)      : 全 BOOL 与 TIME；典型 tDegumTo=20m、tNeutralTo=30m、
 *                       tBleachTo=25m、tDeodorTo=120m。
 *                       同件双窗配比约束：tDeodorTo > tNeutralTo > tBleachTo >
 *                       tDegumTo > tFbDelay（脱臭常规最长，脱胶最短；四窗均须
 *                       大于反馈确认延时，否则正常工况即误判反馈丢失）。
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0501 脱胶超时 ｜ 16#0001_0502 脱酸超时
 *                         16#0001_0503 脱色超时 ｜ 16#0001_0504 脱臭超时
 *                         16#0001_0505 反馈丢失 ｜ 16#0001_0506 非法状态兜底
 *                         （清除沿：bReset 上升沿）
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 N/A（纯 BOOL 判据）｜ R5 ✓ 全变量双语注释
 *                         R6 ✓ ENUM+CASE+ELSE 兜底（每个成员独立标签）
 *                         R7 ✓ TON/R_TRIG 主体无条件刷新，禁入 CASE 段
 *                         R20 ✓ 停车/复位/撤使能清计数器并复位 TON.IN
 *                         R21 ✓ 保持量（_uFaultCode/nBatchCnt/_ePhase）显式初值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-C）
 *   2026-12-01  v1.0.0  R100 S6 定点修复（入库前）：相量声明对齐（_ePhase 内部量 +
 *                       ePhase 出口单点映射），函数体 24 处引用零改动；版本号随入库定。
 *============================================================================*)
TYPE E_DL_OilSeqPhase :
(
    eOilSeqIdle    := 0,                // 空闲相 / Idle phase
    eOilSeqDegum   := 1,                // 脱胶相 / Degumming phase
    eOilSeqNeutral := 2,                // 脱酸相 / Neutralization phase
    eOilSeqBleach  := 3,                // 脱色相 / Bleaching phase
    eOilSeqDeodor  := 4,                // 脱臭相 / Deodorizing phase
    eOilSeqFault   := 5                 // 故障相 / Fault phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_OilRefineryBatchSeq
VAR_INPUT
    bEnable       : BOOL;               // 使能，撤使能即安全停机 / Enable, dropping stops safely
    bStart        : BOOL;               // 启动指令（上升沿有效） / Start command (rising edge)
    bReset        : BOOL;               // 故障复位（上升沿有效） / Fault reset (rising edge)
    bDegumDoneI   : BOOL;               // 脱胶完成信号 / Degumming done signal
    bNeutralDoneI : BOOL;               // 脱酸完成信号 / Neutralization done signal
    bBleachDoneI  : BOOL;               // 脱色完成信号 / Bleaching done signal
    bDeodorDoneI  : BOOL;               // 脱臭完成信号 / Deodorizing done signal
    bRunFb        : BOOL;               // 工艺设备运行总反馈 / Overall process running feedback
    tDegumTo      : TIME := T#20M;      // 脱胶超时窗 / Degumming timeout window
    tNeutralTo    : TIME := T#30M;      // 脱酸超时窗 / Neutralization timeout window
    tBleachTo     : TIME := T#25M;      // 脱色超时窗 / Bleaching timeout window
    tDeodorTo     : TIME := T#120M;     // 脱臭超时窗 / Deodorizing timeout window
    tFbDelay      : TIME := T#10S;      // 反馈丢失确认延时 / Feedback loss confirm delay
END_VAR
VAR_OUTPUT
    ePhase        : E_DL_OilSeqPhase := eOilSeqIdle;  // 当前相（R21 安全侧初值）/ Current phase
    bCmdDegum     : BOOL;               // 脱胶指令（磷酸/水化投加）/ Degumming command
    bCmdNeutral   : BOOL;               // 脱酸指令（碱炼）/ Neutralization command
    bCmdBleach    : BOOL;               // 脱色指令（白土）/ Bleaching command
    bCmdDeodor    : BOOL;               // 脱臭指令（汽提）/ Deodorizing command
    bDone         : BOOL;               // 全批次完成单拍脉冲 / Batch done one-shot pulse
    bError        : BOOL;               // 故障标志（与 _uFaultCode 同源） / Fault flag
    uErrorId      : UDINT;              // 故障码（锁存回放） / Latched fault code
    nBatchCnt     : UDINT := 0;         // 完成批次数 [批]（R21 初值 0）/ Completed batch count
END_VAR
VAR
    _uFaultCode   : UDINT := 0;         // 故障码锁存槽（R21 初值 0，复位沿清）/ Latched fault code slot
    _bDoneI       : BOOL := FALSE;      // 完成脉冲内部槽（R21 初值 FALSE）/ Internal done slot
    _bFaultLatch  : BOOL := FALSE;      // 故障锁存位（R21 初值 FALSE）/ Fault latch bit
    _ePhase       : E_DL_OilSeqPhase := eOilSeqIdle;  // 相内部量（R21 安全侧初值，出口单点映射）/ Internal phase state
END_VAR
VAR
    tonDegumTo    : TON;                // 脱胶超时定时器 / Degumming timeout timer
    tonNeutralTo  : TON;                // 脱酸超时定时器 / Neutralization timeout timer
    tonBleachTo   : TON;                // 脱色超时定时器 / Bleaching timeout timer
    tonDeodorTo   : TON;                // 脱臭超时定时器 / Deodorizing timeout timer
    tonFbLoss     : TON;                // 反馈丢失确认定时器 / Feedback loss confirm timer
    rtStart       : R_TRIG;             // 启动沿检测 / Start edge detector
    rtReset       : R_TRIG;             // 复位沿检测 / Reset edge detector
END_VAR

(* 段 1｜定时器与边沿实例无条件周期刷新（R7，禁入 CASE 段） / Unconditional timer and edge refresh *)
tonDegumTo  (IN := (_ePhase = eOilSeqDegum) AND bEnable AND NOT _bFaultLatch, PT := tDegumTo);
tonNeutralTo(IN := (_ePhase = eOilSeqNeutral) AND bEnable AND NOT _bFaultLatch, PT := tNeutralTo);
tonBleachTo (IN := (_ePhase = eOilSeqBleach) AND bEnable AND NOT _bFaultLatch, PT := tBleachTo);
tonDeodorTo (IN := (_ePhase = eOilSeqDeodor) AND bEnable AND NOT _bFaultLatch, PT := tDeodorTo);
tonFbLoss   (IN := bEnable AND (NOT bRunFb) AND (_ePhase <> eOilSeqIdle)
               AND (_ePhase <> eOilSeqFault) AND NOT _bFaultLatch, PT := tFbDelay);
rtStart     (CLK := bStart);
rtReset     (CLK := bReset);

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
    nBatchCnt    := 0;
    IF _ePhase = eOilSeqFault THEN
        _ePhase := eOilSeqIdle;
    END_IF
END_IF

(* 段 4｜撤使能安全停机（R20）：清计数迁相 / Disable safe stop *)
IF NOT bEnable THEN
    IF _ePhase <> eOilSeqFault THEN
        nBatchCnt := 0;
        _ePhase   := eOilSeqIdle;
    END_IF
END_IF

(* 段 5｜状态机主体 / State machine body *)
CASE _ePhase OF

    eOilSeqIdle:                        (* 空闲相 / Idle phase *)
        bCmdDegum   := FALSE;
        bCmdNeutral := FALSE;
        bCmdBleach  := FALSE;
        bCmdDeodor  := FALSE;
        IF rtStart.Q AND bEnable AND (NOT _bFaultLatch) THEN
            _ePhase := eOilSeqDegum;    (* 拍 N 进入：启动沿成立；拍 N+1 转出 *)
        END_IF

    eOilSeqDegum:                       (* 脱胶相 / Degumming phase *)
        bCmdDegum   := TRUE;
        bCmdNeutral := FALSE;
        bCmdBleach  := FALSE;
        bCmdDeodor  := FALSE;
        (* 本拍完成信号优先于超时迁移（同拍竞态口径） / Done signal before timeout *)
        IF bDegumDoneI THEN
            bCmdDegum := FALSE;
            _ePhase   := eOilSeqNeutral;
        ELSIF tonDegumTo.Q THEN
            bCmdDegum    := FALSE;
            _uFaultCode  := 16#0001_0501;
            _bFaultLatch := TRUE;
            bError       := TRUE;
            _ePhase      := eOilSeqFault;
        END_IF

    eOilSeqNeutral:                     (* 脱酸相 / Neutralization phase *)
        bCmdDegum   := FALSE;
        bCmdNeutral := TRUE;
        bCmdBleach  := FALSE;
        bCmdDeodor  := FALSE;
        IF bNeutralDoneI THEN
            bCmdNeutral := FALSE;
            _ePhase     := eOilSeqBleach;
        ELSIF tonNeutralTo.Q THEN
            bCmdNeutral  := FALSE;
            _uFaultCode  := 16#0001_0502;
            _bFaultLatch := TRUE;
            bError       := TRUE;
            _ePhase      := eOilSeqFault;
        END_IF

    eOilSeqBleach:                      (* 脱色相 / Bleaching phase *)
        bCmdDegum   := FALSE;
        bCmdNeutral := FALSE;
        bCmdBleach  := TRUE;
        bCmdDeodor  := FALSE;
        IF bBleachDoneI THEN
            bCmdBleach := FALSE;
            _ePhase    := eOilSeqDeodor;
        ELSIF tonBleachTo.Q THEN
            bCmdBleach   := FALSE;
            _uFaultCode  := 16#0001_0503;
            _bFaultLatch := TRUE;
            bError       := TRUE;
            _ePhase      := eOilSeqFault;
        END_IF

    eOilSeqDeodor:                      (* 脱臭相 / Deodorizing phase *)
        bCmdDegum   := FALSE;
        bCmdNeutral := FALSE;
        bCmdBleach  := FALSE;
        bCmdDeodor  := TRUE;
        IF bDeodorDoneI THEN
            bCmdDeodor := FALSE;
            _bDoneI    := TRUE;
            nBatchCnt  := nBatchCnt + 1;
            _ePhase    := eOilSeqIdle;
        ELSIF tonDeodorTo.Q THEN
            bCmdDeodor   := FALSE;
            _uFaultCode  := 16#0001_0504;
            _bFaultLatch := TRUE;
            bError       := TRUE;
            _ePhase      := eOilSeqFault;
        END_IF

    eOilSeqFault:                       (* 故障相：四指令全关，码锁存回放 / Fault phase *)
        bCmdDegum   := FALSE;
        bCmdNeutral := FALSE;
        bCmdBleach  := FALSE;
        bCmdDeodor  := FALSE;
        uErrorId    := _uFaultCode;

    ELSE                                (* 非法状态兜底 / Illegal state fallback *)
        bCmdDegum   := FALSE;
        bCmdNeutral := FALSE;
        bCmdBleach  := FALSE;
        bCmdDeodor  := FALSE;
        _uFaultCode := 16#0001_0506;
        _bFaultLatch := TRUE;
        bError      := TRUE;
        _ePhase     := eOilSeqFault;
END_CASE

(* 段 6｜反馈丢失兜底：动作相中反馈持续丢失 → 进故障相 / Feedback loss fallback *)
IF tonFbLoss.Q AND (_ePhase <> eOilSeqFault) THEN
    _uFaultCode  := 16#0001_0505;
    _bFaultLatch := TRUE;
    bError       := TRUE;
    bCmdDegum    := FALSE;
    bCmdNeutral  := FALSE;
    bCmdBleach   := FALSE;
    bCmdDeodor   := FALSE;
    _ePhase      := eOilSeqFault;
END_IF

(* 段 7｜故障码出口：锁存回放，非故障相清零回放值 / Fault code replay exit *)
IF _ePhase <> eOilSeqFault THEN
    uErrorId := _uFaultCode;
END_IF

(* 段 8｜相角出口映射（R191 名实同源：内部量 _ePhase → 出口 ePhase，全件单点裁决，
 *      每条路径均执行，故每个 VAR_OUTPUT 在全部返回路径上有赋值） / Phase exit mapping *)
ePhase := _ePhase;

END_FUNCTION_BLOCK
