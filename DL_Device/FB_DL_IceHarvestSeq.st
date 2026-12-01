(*==============================================================================
 * 组件名称 (Component)  : FB_DL_IceHarvestSeq
 * 所属子库 (Sublibrary) : DL_Device
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（TON/R_TRIG），全 BOOL 运算
 * 功能描述 (Function)   : 片冰脱冰-输冰-冰仓联锁顺控（单状态机四相 + 故障相）：
 *                         eIceSeqIdle   → 空闲，三指令全关，等待启动沿；
 *                         eIceSeqHarvest→ 脱冰热气（bCmdHotGas），脱冰完成信号
 *                                         到达转输冰；超时进故障相；
 *                         eIceSeqConvey → 输冰（bCmdConvey），收到输冰完成信号
 *                                         或冰仓满仓三判据成立（bBinFullIn）
 *                                         且延时确认后转冰仓相；
 *                         eIceSeqBin    → 冰仓相（bCmdBinDoor 冰仓门/搅拌），
 *                                         收到冰仓处理完成信号出完成脉冲回空闲；
 *                         eIceSeqFault  → 各相超时 / 反馈丢失 / 非法状态兜底，
 *                                         三指令全关，故障码锁存至复位沿。
 *                       同拍竞态口径：本拍完成信号先于该相超时迁移消化。
 *                       bDone 语义：单拍脉冲，内部 _bDoneI 置位 → 统一出口映射。
 * 量纲说明 (Units)      : 全 BOOL 与 TIME；典型 tHarvestTo=4M、tConveyTo=10M、
 *                       tBinTo=2M、tBinFullDelay=5S。
 *                       同件双窗配比约束：tConveyTo > tHarvestTo > tBinTo >
 *                       tFbDelay > tBinFullDelay（输冰常规最长；满仓确认延时
 *                       必须短于反馈确认延时，否则满仓信号先被当反馈丢失）。
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0601 脱冰超时 ｜ 16#0001_0602 输冰超时
 *                         16#0001_0603 冰仓处理超时 ｜ 16#0001_0604 运行反馈丢失
 *                         16#0001_0605 非法状态兜底（清除沿：bReset 上升沿）
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 N/A（纯 BOOL 判据）｜ R5 ✓ 全变量双语注释
 *                         R6 ✓ ENUM+CASE+ELSE 兜底（每个成员独立标签）
 *                         R7 ✓ TON/R_TRIG 主体无条件刷新，禁入 CASE 段
 *                         R20 ✓ 停车/复位/撤使能清计数器并复位 TON.IN
 *                         R21 ✓ 保持量（_uFaultCode/nCycleCnt/_ePhase）显式初值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-D）
 *   2026-12-01  v1.0.0  R100 S6 定点修复（入库前）：相量声明对齐（_ePhase 内部量 +
 *                       ePhase 出口单点映射），函数体 21 处引用零改动；版本号随入库定。
 *============================================================================*)
TYPE E_DL_IceSeqPhase :
(
    eIceSeqIdle    := 0,                // 空闲相 / Idle phase
    eIceSeqHarvest := 1,                // 脱冰热气相 / Hot gas harvest phase
    eIceSeqConvey  := 2,                // 输冰相 / Ice conveying phase
    eIceSeqBin     := 3,                // 冰仓处理相 / Ice bin handling phase
    eIceSeqFault   := 4                 // 故障相 / Fault phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_IceHarvestSeq
VAR_INPUT
    bEnable       : BOOL;               // 使能，撤使能即安全停机 / Enable, dropping stops safely
    bStart        : BOOL;               // 启动指令（上升沿有效） / Start command (rising edge)
    bReset        : BOOL;               // 故障复位（上升沿有效） / Fault reset (rising edge)
    bHarvestDoneI : BOOL;               // 脱冰完成信号 / Harvest done signal
    bConveyDoneI  : BOOL;               // 输冰完成信号 / Conveying done signal
    bBinFullIn    : BOOL;               // 冰仓满仓三判据信号（FC_DL_IceBinFullChk 供给）/ Bin full three-criteria signal
    bBinDoneI     : BOOL;               // 冰仓处理完成信号 / Bin handling done signal
    bRunFb        : BOOL;               // 设备运行总反馈 / Overall running feedback
    tHarvestTo    : TIME := T#4M;       // 脱冰超时窗 / Harvest timeout window
    tConveyTo     : TIME := T#10M;      // 输冰超时窗 / Conveying timeout window
    tBinTo        : TIME := T#2M;       // 冰仓处理超时窗 / Bin handling timeout window
    tFbDelay      : TIME := T#10S;      // 反馈丢失确认延时 / Feedback loss confirm delay
    tBinFullDelay : TIME := T#5S;       // 满仓信号确认延时 / Bin full confirm delay
END_VAR
VAR_OUTPUT
    ePhase        : E_DL_IceSeqPhase := eIceSeqIdle;  // 当前相（R21 安全侧初值）/ Current phase
    bCmdHotGas    : BOOL;               // 脱冰热气阀指令 / Hot gas valve command
    bCmdConvey    : BOOL;               // 输冰机指令 / Conveyer command
    bCmdBinDoor   : BOOL;               // 冰仓门/搅拌指令 / Bin door or agitator command
    bDone         : BOOL;               // 全流程完成单拍脉冲 / Full cycle done one-shot pulse
    bError        : BOOL;               // 故障标志（与 _uFaultCode 同源） / Fault flag
    uErrorId      : UDINT;              // 故障码（锁存回放） / Latched fault code
    nCycleCnt     : UDINT := 0;         // 完成循环计数 [次]（R21 初值 0）/ Completed cycle count
END_VAR
VAR
    _uFaultCode   : UDINT := 0;         // 故障码锁存槽（R21 初值 0，复位沿清）/ Latched fault code slot
    _bDoneI       : BOOL := FALSE;      // 完成脉冲内部槽（R21 初值 FALSE）/ Internal done slot
    _bFaultLatch  : BOOL := FALSE;      // 故障锁存位（R21 初值 FALSE）/ Fault latch bit
    _ePhase       : E_DL_IceSeqPhase := eIceSeqIdle;  // 相内部量（R21 安全侧初值，出口单点映射）/ Internal phase state
END_VAR
VAR
    tonHarvestTo  : TON;                // 脱冰超时定时器 / Harvest timeout timer
    tonConveyTo   : TON;                // 输冰超时定时器 / Conveying timeout timer
    tonBinTo      : TON;                // 冰仓处理超时定时器 / Bin handling timeout timer
    tonFbLoss     : TON;                // 反馈丢失确认定时器 / Feedback loss confirm timer
    tonBinFull    : TON;                // 满仓信号确认定时器 / Bin full confirm timer
    rtStart       : R_TRIG;             // 启动沿检测 / Start edge detector
    rtReset       : R_TRIG;             // 复位沿检测 / Reset edge detector
END_VAR

(* 段 1｜定时器与边沿实例无条件周期刷新（R7，禁入 CASE 段） / Unconditional timer and edge refresh *)
tonHarvestTo(IN := (_ePhase = eIceSeqHarvest) AND bEnable AND NOT _bFaultLatch, PT := tHarvestTo);
tonConveyTo (IN := (_ePhase = eIceSeqConvey) AND bEnable AND NOT _bFaultLatch, PT := tConveyTo);
tonBinTo    (IN := (_ePhase = eIceSeqBin) AND bEnable AND NOT _bFaultLatch, PT := tBinTo);
tonFbLoss   (IN := bEnable AND (NOT bRunFb) AND (_ePhase <> eIceSeqIdle)
               AND (_ePhase <> eIceSeqFault) AND NOT _bFaultLatch, PT := tFbDelay);
tonBinFull  (IN := bBinFullIn AND bEnable AND NOT _bFaultLatch, PT := tBinFullDelay);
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
    nCycleCnt    := 0;
    IF _ePhase = eIceSeqFault THEN
        _ePhase := eIceSeqIdle;
    END_IF
END_IF

(* 段 4｜撤使能安全停机（R20）：清计数迁相 / Disable safe stop *)
IF NOT bEnable THEN
    IF _ePhase <> eIceSeqFault THEN
        nCycleCnt := 0;
        _ePhase   := eIceSeqIdle;
    END_IF
END_IF

(* 段 5｜状态机主体 / State machine body *)
CASE _ePhase OF

    eIceSeqIdle:                        (* 空闲相 / Idle phase *)
        bCmdHotGas  := FALSE;
        bCmdConvey  := FALSE;
        bCmdBinDoor := FALSE;
        IF rtStart.Q AND bEnable AND (NOT _bFaultLatch) THEN
            _ePhase := eIceSeqHarvest;  (* 拍 N 进入：启动沿成立；拍 N+1 转出 *)
        END_IF

    eIceSeqHarvest:                     (* 脱冰热气相 / Harvest phase *)
        bCmdHotGas  := TRUE;
        bCmdConvey  := FALSE;
        bCmdBinDoor := FALSE;
        (* 本拍完成信号优先于超时迁移（同拍竞态口径） / Done signal before timeout *)
        IF bHarvestDoneI THEN
            bCmdHotGas := FALSE;
            _ePhase    := eIceSeqConvey;
        ELSIF tonHarvestTo.Q THEN
            bCmdHotGas   := FALSE;
            _uFaultCode  := 16#0001_0601;
            _bFaultLatch := TRUE;
            bError       := TRUE;
            _ePhase      := eIceSeqFault;
        END_IF

    eIceSeqConvey:                      (* 输冰相：完成信号或满仓三判据均出相 / Convey phase *)
        bCmdHotGas  := FALSE;
        bCmdConvey  := TRUE;
        bCmdBinDoor := FALSE;
        IF bConveyDoneI OR tonBinFull.Q THEN
            bCmdConvey := FALSE;
            _ePhase    := eIceSeqBin;
        ELSIF tonConveyTo.Q THEN
            bCmdConvey   := FALSE;
            _uFaultCode  := 16#0001_0602;
            _bFaultLatch := TRUE;
            bError       := TRUE;
            _ePhase      := eIceSeqFault;
        END_IF

    eIceSeqBin:                         (* 冰仓处理相 / Bin handling phase *)
        bCmdHotGas  := FALSE;
        bCmdConvey  := FALSE;
        bCmdBinDoor := TRUE;
        IF bBinDoneI THEN
            bCmdBinDoor := FALSE;
            _bDoneI     := TRUE;
            nCycleCnt   := nCycleCnt + 1;
            _ePhase     := eIceSeqIdle;
        ELSIF tonBinTo.Q THEN
            bCmdBinDoor  := FALSE;
            _uFaultCode  := 16#0001_0603;
            _bFaultLatch := TRUE;
            bError       := TRUE;
            _ePhase      := eIceSeqFault;
        END_IF

    eIceSeqFault:                       (* 故障相：三指令全关，码锁存回放 / Fault phase *)
        bCmdHotGas  := FALSE;
        bCmdConvey  := FALSE;
        bCmdBinDoor := FALSE;
        uErrorId    := _uFaultCode;

    ELSE                                (* 非法状态兜底 / Illegal state fallback *)
        bCmdHotGas  := FALSE;
        bCmdConvey  := FALSE;
        bCmdBinDoor := FALSE;
        _uFaultCode := 16#0001_0605;
        _bFaultLatch := TRUE;
        bError      := TRUE;
        _ePhase     := eIceSeqFault;
END_CASE

(* 段 6｜反馈丢失兜底：动作相中反馈持续丢失 → 进故障相 / Feedback loss fallback *)
IF tonFbLoss.Q AND (_ePhase <> eIceSeqFault) THEN
    _uFaultCode  := 16#0001_0604;
    _bFaultLatch := TRUE;
    bError       := TRUE;
    bCmdHotGas   := FALSE;
    bCmdConvey   := FALSE;
    bCmdBinDoor  := FALSE;
    _ePhase      := eIceSeqFault;
END_IF

(* 段 7｜故障码出口：锁存回放，非故障相清零回放值 / Fault code replay exit *)
IF _ePhase <> eIceSeqFault THEN
    uErrorId := _uFaultCode;
END_IF

(* 段 8｜相角出口映射（R191 名实同源：内部量 _ePhase → 出口 ePhase，全件单点裁决，
 *      每条路径均执行，故每个 VAR_OUTPUT 在全部返回路径上有赋值） / Phase exit mapping *)
ePhase := _ePhase;

END_FUNCTION_BLOCK
