(* ============ DL_Motion / FB_DL_ComplianceInsertSeq ============
   功能：柔顺插入四相顺控 寻孔→接触→柔顺下压→就位卸载，相内超时/力超限退让
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：力 [N]，深度 [mm]，超时 [s]，力斜坡 [N/拍]
   出口语义：bDone 与 bFault 为锁存式，仅复位沿或撤使能清除；bRetreat 为电平量
   配比约束：tPhaseTimeout 必须大于 3 个任务周期，否则接触确认相必然超时
   遗留假设 R95：K_FORCE_STEP 为每拍力增量代理值 [N/拍]，覆盖 10 ms ± 2 ms
        任务周期；周期超出 8~12 ms 区间的斜坡偏差由上层力环积分项吸收
   红线：R14 零属性封装，出口全走 VAR_OUTPUT；R7 定时器与沿检测无条件刷新；R19 非有限双判 + 出口写
        安全值；R20 撤使能保持量清零；R22 出口闸置于最后，后段不覆盖使能门
   枚举归属 Ownership：E_DL_ComplInsertPhase 归属本文件，全库唯一
   ============================================================ *)
TYPE E_DL_ComplInsertPhase :
(
    eComplIdle    := 0,     // 空闲待启 / idle waiting for start
    eComplSeek    := 10,    // 寻孔相：空载逼近 / hole seeking without load
    eComplContact := 20,    // 接触确认相 / contact confirmation
    eComplPress   := 30,    // 柔顺下压相 / compliance press
    eComplSettle  := 40,    // 就位卸载相 / settle and unload
    eComplDone    := 50,    // 完成相：出口保持 / done, outputs held
    eComplFault   := 60     // 故障相：力指令归零 / fault, command zeroed
);
END_TYPE
FUNCTION_BLOCK FB_DL_ComplianceInsertSeq
VAR_INPUT
    bEnable       : BOOL;            // TRUE=允许插装运行 / enables the sequence
    bStart        : BOOL;            // 启动沿触发 / rising edge starts the cycle
    bReset        : BOOL;            // 复位沿清锁存 / rising edge clears latches
    fForceAct     : REAL := 0.0;     // 实测接触力 [N] / measured contact force
    fPosAct       : REAL := 0.0;     // 实测插入深度 [mm] / measured insert depth
    fContactThr   : REAL := 2.0;     // 接触判定阈值 [N] / contact threshold
    fForcePressLim : REAL := 20.0;   // 下压力上限 [N] / press force limit
    fDepthTarget  : REAL := 10.0;    // 目标插入深度 [mm] / target depth
    fDepthTol     : REAL := 0.1;     // 就位深度容差 [mm] / depth tolerance
    tPhaseTimeout : TIME := T#5S;    // 相驻留超时 [s] / phase dwell timeout
    nRetryMax     : INT := 3;        // 最大退让重试次数 [次] / maximum retries
END_VAR
VAR_OUTPUT
    bRunning : BOOL;                    // TRUE=四相之一在运行 / TRUE while running
    bDone    : BOOL;                    // TRUE=完成锁存 / latched completion flag
    bFault   : BOOL;                    // TRUE=故障锁存 / latched fault flag
    bRetreat : BOOL;                    // TRUE=退让指令有效 / retreat commanded
    fForceCmd : REAL;                   // 柔顺力指令 [N] / compliance force command
    ePhase   : E_DL_ComplInsertPhase;   // 当前相 / current phase
    nAttempt : INT;                     // 已用退让次数 [次] / retries used
    uCode    : UDINT;                   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR
    _ePhase     : E_DL_ComplInsertPhase := eComplIdle;    // 内部相 / internal phase
    _bFault     : BOOL := FALSE;          // 故障锁存 / fault latch
    _uCode      : UDINT := 16#0000_0000;  // 内部码字 / internal code word
    _bTimerEn   : BOOL := FALSE;          // 看门狗使能 / watchdog enable
    _bDoneLatch : BOOL := FALSE;          // 完成锁存 / done latch
    _fForceCmd  : REAL := 0.0;            // 内部力指令 [N] / internal force command
    _bRetreat   : BOOL := FALSE;          // 内部退让量 / internal retreat level
    _nAttempt   : INT := 0;               // 重试计数 [次] / retry count
    _nContact   : INT := 0;               // 接触稳定计数 [次] / stable contact count
END_VAR
VAR
    rtStart  : R_TRIG;    // 启动沿检测 / start edge detector
    rtReset  : R_TRIG;    // 复位沿检测 / reset edge detector
    tonPhase : TON;       // 相驻留看门狗 / phase dwell watchdog
END_VAR
VAR CONSTANT
    N_CONTACT_STABLE : INT := 3;      // 接触确认稳定拍数 [拍] / stable scans required
    K_FORCE_STEP     : REAL := 0.5;   // 每拍力增量 [N/拍] / force step per scan
END_VAR
(* 1 边沿与定时器无条件周期刷新 R7 *)
rtStart(CLK := bStart);          // 启动沿 / start edge
rtReset(CLK := bReset);          // 复位沿 / reset edge
_bTimerEn := (_ePhase = eComplSeek) OR (_ePhase = eComplContact)
             OR (_ePhase = eComplPress) OR (_ePhase = eComplSettle);   // 仅相驻留使能
tonPhase(IN := _bTimerEn AND NOT _bFault, PT := tPhaseTimeout);      // 相驻留看门狗
(* 2 复位沿作用域：清锁存、清保持量、迁空闲相 R50-2 *)
IF rtReset.Q THEN
    _bFault := FALSE;      // 清故障锁存 / clear fault latch
    _uCode := 16#0000_0000;    // 清码字 / clear code word
    _bDoneLatch := FALSE;  // 清完成锁存 / clear done latch
    _fForceCmd := 0.0;     // 力指令回安全零 / command to safe zero
    _bRetreat := FALSE;    // 撤销退让 / cancel retreat
    _nAttempt := 0;        // 重试计数清零 / clear retries
    _nContact := 0;        // 接触计数清零 / clear contact count
    _ePhase := eComplIdle; // 迁空闲相 / back to idle
END_IF
(* 3 非有限闸：判据取原始入参 R19/R24，全部 REAL 入参逐个双判 *)
IF (fForceAct <> fForceAct) OR ((fForceAct - fForceAct) <> 0.0)
   OR (fPosAct <> fPosAct) OR ((fPosAct - fPosAct) <> 0.0)
   OR (fContactThr <> fContactThr) OR ((fContactThr - fContactThr) <> 0.0)
   OR (fForcePressLim <> fForcePressLim) OR ((fForcePressLim - fForcePressLim) <> 0.0) THEN
    _uCode := 16#0004_1301;    // 非有限测量码 / non-finite measurement code
    _bFault := TRUE;           // 置故障锁存 / set fault latch
    _fForceCmd := 0.0;         // 保持量清零 R20 / clear held command
    _nContact := 0;            // 计数清零 / clear counter
END_IF
(* 4 组态域闸：深度与阈值必须为正，超时为正，重试非负 *)
IF (fDepthTarget <> fDepthTarget) OR ((fDepthTarget - fDepthTarget) <> 0.0)
   OR (fDepthTol <> fDepthTol) OR ((fDepthTol - fDepthTol) <> 0.0)
   OR (fDepthTarget <= 0.0) OR (fDepthTol < 0.0) OR (fContactThr <= 0.0)
   OR (fForcePressLim <= 0.0) OR (tPhaseTimeout <= T#0S) OR (nRetryMax < 0) THEN
    _uCode := 16#0004_1316;    // 组态域越界码 / configuration domain code
    _bFault := TRUE;           // 置故障锁存 / set fault latch
END_IF
(* 5 启动沿：仅空闲且无故障时迁入寻孔相 FB51-4 *)
IF rtStart.Q AND bEnable AND (NOT _bFault) AND (_ePhase = eComplIdle) THEN
    _ePhase := eComplSeek;    // 迁寻孔相 / enter seek phase
    _bDoneLatch := FALSE;     // 清新循环完成位 / clear done for new cycle
    _nAttempt := 0;           // 重试计数清零 / reset retries
    _fForceCmd := 0.0;        // 力指令从零起 / command from zero
END_IF
(* 6 四相顺控 R6：ENUM + CASE + ELSE 兜底；撤使能统一由段 7 处理 R22 *)
CASE _ePhase OF
eComplIdle:                   // 空闲相：不施力
    _fForceCmd := 0.0;        // 力指令零 / zero command
    _bRetreat := FALSE;       // 撤退让 / no retreat
eComplSeek:                   // 寻孔相：空载逼近，退出条件两条
    _fForceCmd := 0.0;        // 寻孔不施力 / no force while seeking
    _bRetreat := FALSE;       // 撤退让 / no retreat
    IF fForceAct >= fContactThr THEN
        _nContact := 0;               // 稳定计数清零 / clear stable count
        _ePhase := eComplContact;     // 迁接触确认相 / go to contact phase
    END_IF
eComplContact:                // 接触确认相：连续稳定计数
    _fForceCmd := 0.0;        // 确认期不施力 / no force while confirming
    IF fForceAct < fContactThr THEN
        _nContact := 0;           // 接触丢失清零 / clear on contact loss
        _ePhase := eComplSeek;    // 回寻孔相 / back to seek phase
    ELSE
        IF _nContact < N_CONTACT_STABLE THEN
            _nContact := _nContact + 1;     // 稳定拍计数 / count stable scans
        END_IF
        IF _nContact >= N_CONTACT_STABLE THEN
            _nContact := 0;                 // 计数归零 / reset counter
            _ePhase := eComplPress;         // 迁下压相 / go to press phase
        END_IF
    END_IF
eComplPress:                  // 柔顺下压相：力斜坡 + 深度判据
    IF fForceAct > fForcePressLim THEN
        _bRetreat := TRUE;        // 力超限退让 / retreat on over force
        _fForceCmd := 0.0;        // 力指令归零 / zero command
        IF _nAttempt < nRetryMax THEN
            _nAttempt := _nAttempt + 1;    // 用掉一次重试 / consume one retry
            _uCode := 16#0004_1302;        // 力超限退让信息码 / retreat info code
            _ePhase := eComplSeek;         // 回寻孔相重试 / retry from seek
        ELSE
            _uCode := 16#0004_1303;        // 退让次数耗尽故障码 / retries exhausted
            _bFault := TRUE;               // 置故障锁存 / set fault latch
        END_IF
    ELSIF ABS(fPosAct - fDepthTarget) <= fDepthTol THEN
        _ePhase := eComplSettle;           // 到达目标深度 / depth reached
    ELSIF _fForceCmd < fForcePressLim THEN
        _fForceCmd := _fForceCmd + K_FORCE_STEP;    // 力斜坡上行 / ramp force up
        IF _fForceCmd > fForcePressLim THEN
            _fForceCmd := fForcePressLim;           // 斜坡上端夹取 / clamp ramp top
        END_IF
    END_IF
eComplSettle:                 // 就位卸载相：力逐拍卸至零
    IF fForceAct > fForcePressLim THEN
        _uCode := 16#0004_1304;    // 卸载期超限故障码 / over limit on unload
        _bFault := TRUE;           // 置故障锁存 / set fault latch
    ELSIF _fForceCmd > K_FORCE_STEP THEN
        _fForceCmd := _fForceCmd - K_FORCE_STEP;    // 力斜坡下行 / ramp force down
    ELSE
        _fForceCmd := 0.0;         // 力指令到零 / command reaches zero
        _bDoneLatch := TRUE;       // 置完成锁存 / latch completion
        _ePhase := eComplDone;     // 迁完成相 / go to done phase
    END_IF
eComplDone:                   // 完成相：保持完成位
    _fForceCmd := 0.0;        // 力指令零 / zero command
    _bRetreat := FALSE;       // 撤退让 / no retreat
eComplFault:                  // 故障相：安全侧锁定
    _fForceCmd := 0.0;        // 力指令零 / zero command
    _bRetreat := TRUE;        // 退让保持 / hold retreat
    _nContact := 0;           // 计数清零 / clear counter
    _bDoneLatch := FALSE;     // 清完成位 / clear done latch
ELSE                          // 非法相值兜底 R6
    _uCode := 16#0004_13FF;   // 非法相码 / illegal phase code
    _bFault := TRUE;          // 置故障锁存 / set fault latch
    _ePhase := eComplFault;   // 迁故障相 / go to fault phase
    _fForceCmd := 0.0;        // 力指令归零 / zero command
END_CASE;
(* 7 撤使能闸：保持量全部回安全初值 R20/R22 *)
IF NOT bEnable THEN
    _fForceCmd := 0.0;        // 力指令清零 / clear command
    _bRetreat := FALSE;       // 撤退让 / cancel retreat
    _nContact := 0;           // 接触计数清零 / clear contact count
    _nAttempt := 0;           // 重试计数清零 / clear retry count
    _bDoneLatch := FALSE;     // 清完成锁存 / clear done latch
    tonPhase.IN := FALSE;     // 撤使能复位移相定时器输入，防残留计时被下轮继承 R20
    IF (_ePhase <> eComplIdle) AND (_ePhase <> eComplFault) THEN
        _ePhase := eComplIdle;    // 非故障态迁回空闲 / back to idle unless faulted
    END_IF
END_IF
(* 8 相驻留超时：逐相独立码位，归因唯一 R190；判据串 bEnable 防撤使能后虚假超时 *)
IF (tonPhase.Q) AND bEnable THEN
    CASE _ePhase OF
    eComplSeek:    _uCode := 16#0004_1311;    // 寻孔相超时 / seek timeout
    eComplContact: _uCode := 16#0004_1312;    // 接触相超时 / contact timeout
    eComplPress:   _uCode := 16#0004_1313;    // 下压相超时 / press timeout
    eComplSettle:  _uCode := 16#0004_1314;    // 卸载相超时 / settle timeout
    ELSE           _uCode := 16#0004_1315;    // 相外超时代码 / out-of-phase timeout
    END_CASE;
    _bFault := TRUE;          // 置故障锁存 / set fault latch
    _fForceCmd := 0.0;        // 超时力指令归零 / zero command on timeout
END_IF
(* 9 故障统一迁相闸：置于解除段之后 FB50-1④ *)
IF _bFault AND (_ePhase <> eComplFault) THEN
    _ePhase := eComplFault;   // 迁入故障相 / enter fault phase
    _fForceCmd := 0.0;        // 故障相力指令零 / zero command in fault
END_IF
(* 10 统一出口：单点裁定，后段不得覆盖使能门 R22 *)
bRunning := (_ePhase = eComplSeek) OR (_ePhase = eComplContact)
            OR (_ePhase = eComplPress) OR (_ePhase = eComplSettle);
bDone := _bDoneLatch;         // 完成位取自锁存 / done from latch
bFault := _bFault;            // 故障位取自锁存 / fault from latch
bRetreat := _bRetreat;        // 退让量取自电平 / retreat from level
ePhase := _ePhase;            // 相出口 / phase output
nAttempt := _nAttempt;        // 重试次数出口 / retry count output
uCode := _uCode;              // 码字出口 / code output
IF (_fForceCmd <> _fForceCmd) OR ((_fForceCmd - _fForceCmd) <> 0.0) THEN
    fForceCmd := 0.0;         // 非有限兜底写安全值 / non-finite fallback
    bFault := TRUE;           // 同拍置故障 / set fault this scan
    uCode := 16#0004_1321;    // 力指令非有限码 / non-finite command code
    ePhase := eComplFault;    // 迁故障相 / go to fault phase
ELSE
    fForceCmd := _fForceCmd;  // 有限值正常透传 / pass finite command
END_IF
END_FUNCTION_BLOCK
