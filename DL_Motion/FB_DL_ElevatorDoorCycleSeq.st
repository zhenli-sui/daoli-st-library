TYPE E_DL_R97_DoorCycleSt :
(
    eR97DcsIdle := 0,   // 空闲待命 / idle
    eR97DcsOpening := 10,   // 开门动作 / opening
    eR97DcsOpened := 20,   // 开门保持 / opened dwell
    eR97DcsClosing := 30,   // 关门动作 / closing
    eR97DcsDone := 40,   // 周期完成 / cycle complete
    eR97DcsFault := 90   // 故障锁存相 / fault latched
);
END_TYPE

FUNCTION_BLOCK FB_DL_ElevatorDoorCycleSeq
VAR_INPUT
    bEnable : BOOL := FALSE;   // 使能 [-] / enable
    bReset : BOOL := FALSE;   // 复位：清全部锁存量与定时器许可 [-] / reset
    bOpenCmd : BOOL := FALSE;   // 开门命令 [-] / open command
    bClosedSw : BOOL := FALSE;   // 关门到位开关 [-] / closed limit switch
    bOpenSw : BOOL := FALSE;   // 开门到位开关 [-] / open limit switch
    bObstruct : BOOL := FALSE;   // 遇阻信号 [-] / obstruction
    fTorqueNm : REAL := 0.0;   // 门机转矩反馈 [Nm] / door motor torque feedback [Nm]
    tDwell : TIME := T#3S;   // 开门保持时间 / dwell time
    tMove : TIME := T#10S;   // 单程动作监视超时 / per-move supervision timeout
END_VAR
VAR_OUTPUT
    xOpenOut : BOOL;   // 开门输出 / open output
    xCloseOut : BOOL;   // 关门输出 / close output
    fTorqueOut : REAL;   // 转矩出口 [Nm] / torque output [Nm]
    uCause : UINT;   // 成因码 / cause code
    xValid : BOOL;   // 输出有效性 / output validity
END_VAR
VAR CONSTANT
    cNone : UINT := 0;   // 无成因 / no cause
    cNonFin : UINT := 1;   // 非有限值 / non-finite value
    cDom : UINT := 2;   // 组态越域 / domain violation
    cTimeout : UINT := 3;   // 成因码：超时 / cause timeout
    cTorqueMax : REAL := 500.0;   // 转矩可表上限 [Nm] / torque representable ceiling [Nm]
    cTqFrac : REAL := 1.0;   // 转矩出口整定比例 / torque output scaling
END_VAR
VAR
    _eState : E_DL_R97_DoorCycleSt := eR97DcsIdle;   // 当前相 [-]/ current state
    _bFault : BOOL := FALSE;   // 故障锁存位 [-]/ fault latch
    _bOpenOut : BOOL := FALSE;   // 内部开门指令 [-]/ internal open command
    _bCloseOut : BOOL := FALSE;   // 内部关门指令 [-]/ internal close command
    _fTorqueOut : REAL := 0.0;   // 内部转矩出口 [Nm]/ internal torque output
    _nCycleCnt : INT := 0;   // 完成周期计数 [-]/ completed cycle counter
    _bArmTmr : BOOL := FALSE;   // 监视定时器许可位 [-]/ supervision timer arming bit
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
    tonDwell : TON;   // 延时定时器实例 / on-delay timer instance
    tonMoveOpen : TON;   // 开门相本相监视定时器（反转时因 IN 落假自零） ｜ open-phase per-phase supervision timer
    tonMoveClose : TON;   // 关门相本相监视定时器（反转时因 IN 落假自零） ｜ close-phase per-phase supervision timer
END_VAR

METHOD PUBLIC ResetDiag : BOOL
VAR_INPUT
    bForce : BOOL;                           // 强制清诊断标志 / force-clear diagnostic flag
END_VAR
    _nCycleCnt := 0;                         // 周期计数归零 / cycle counter zeroed
    _fTorqueOut := 0.0;                      // 转矩出口归安全侧 / torque output to safe side
    ResetDiag := bForce;                     // 返回是否已执行 / returns whether executed
END_METHOD

// ---------- 段1 出口安全预置「R21 / R22」 ----------
    xOpenOut := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    xCloseOut := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    fTorqueOut := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE
uCause := cNone;                             // 成因预置：无故障 / cause preset none

// ---------- 段2 定时器与沿检测无条件周期刷新「R7 / R18：IN 与许可做与运算」 ----------
// R527 修：动作监视按相拆两个 TON 实例，「本相已持续多久」才成立；关门→开门反转为同周期直切，
// 若共用一个实例则 IN 两拍恒 TRUE、ET 跨相累计，卡阻/超时判据被整体推迟（安全侧缺陷）。拆后对方相 IN=FALSE 自然清零。
tonDwell(IN := _bArmTmr AND bEnable AND (NOT _bFault) AND (_eState = eR97DcsOpened), PT := tDwell); // 保持定时器
tonMoveOpen(IN := _bArmTmr AND bEnable AND (NOT _bFault) AND (_eState = eR97DcsOpening), PT := tMove); // 开门相本相监视
tonMoveClose(IN := _bArmTmr AND bEnable AND (NOT _bFault) AND (_eState = eR97DcsClosing), PT := tMove); // 关门相本相监视

// ---------- 段3 入参并集非有限双判「R19」 ----------
xFinAll := (fTorqueNm = fTorqueNm) AND ((fTorqueNm - fTorqueNm) = 0.0);
IF NOT xFinAll THEN
    _bFault := TRUE;                         // 非有限即锁存 / latch on non-finite input
    _eState := eR97DcsFault;                     // 迁入故障相 / enter fault state
    uCause  := cNonFin;                      // 成因落码 / cause recorded
    xOpenOut := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    xCloseOut := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    fTorqueOut := 0.0;   // 故障侧实值出口 / fault-side real output
    xValid  := FALSE;                        // 有效性置 FALSE / validity FALSE
ELSE
    // ---------- 段3b 实值换算「M-5：置于复位判断之外，复位拍亦刷新，杜绝陈旧值配 xValid」 ----------
    _fTorqueOut := fTorqueNm * cTqFrac;          // 转矩按比例整定后出口 [Nm] / torque scaled for output
    // ---------- 段4 复位优先：锁存量、相计数与定时器许可一并清零「R20」 ----------
    IF bReset THEN
        _eState := eR97DcsIdle;   // 复位归安全侧 / reset to safe side
        _bFault := FALSE;   // 复位归安全侧 / reset to safe side
        _bOpenOut := FALSE;   // 复位归安全侧 / reset to safe side
        _bCloseOut := FALSE;   // 复位归安全侧 / reset to safe side
        _fTorqueOut := 0.0;   // 复位归安全侧 / reset to safe side
        _nCycleCnt := 0;   // 复位归安全侧 / reset to safe side
        _bArmTmr := FALSE;   // 复位归安全侧 / reset to safe side
    ELSE
        // ---------- 段5 状态机「R6：ENUM + CASE + ELSE 兜底」 ----------
CASE _eState OF
    eR97DcsIdle:
        _bArmTmr := FALSE;                       // 空闲不挂定时器 / timer disarmed
        _bOpenOut := FALSE;                      // 开门指令复位 / open cleared
        _bCloseOut := FALSE;                     // 关门指令复位 / close cleared
        IF bEnable AND bOpenCmd THEN
            _eState := eR97DcsOpening;           // 收到开门命令迁开门相 / open command accepted
        END_IF
    eR97DcsOpening:
        _bArmTmr := TRUE;                        // 武装动作监视 / arm supervision
        _bOpenOut := TRUE;                       // 输出开门指令 / open output
        _bCloseOut := FALSE;                     // 关闭关门指令 / close cleared
        IF bOpenSw THEN
            _eState := eR97DcsOpened;            // 开到位迁保持相 / open limit reaches dwell
        ELSIF tonMoveOpen.Q THEN
            _bFault := TRUE;                     // 开门超时锁存 / open timeout latched
            uCause  := cTimeout;                 // 成因落码：开门超时 / cause open timeout
            _eState := eR97DcsFault;             // 迁入故障相 / enter fault
        END_IF
    eR97DcsOpened:
        _bOpenOut := TRUE;                       // 保持开门 / hold open
        _bCloseOut := FALSE;                     // 不关门 / no close
        IF tonDwell.Q OR bObstruct THEN
            _eState := eR97DcsClosing;           // 保持到时或遇阻即关门 / dwell over or obstruct starts closing
        END_IF
    eR97DcsClosing:
        _bArmTmr := TRUE;                        // 武装动作监视 / arm supervision
        _bOpenOut := FALSE;                      // 撤开门 / open cleared
        _bCloseOut := TRUE;                      // 输出关门 / close output
        IF bClosedSw THEN
            _nCycleCnt := _nCycleCnt + 1;        // 完成周期计数加一 / cycle counted
            _eState := eR97DcsDone;              // 迁完成相 / enter done
        ELSIF bObstruct THEN
            _eState := eR97DcsOpening;           // 关门遇阻反弹开门 / obstruction reverses to opening
        ELSIF tonMoveClose.Q THEN
            _bFault := TRUE;                     // 关门超时锁存 / close timeout latched
            uCause  := cTimeout;                 // 成因落码：关门超时 / cause close timeout
            _eState := eR97DcsFault;             // 迁入故障相 / enter fault
        END_IF
    eR97DcsDone:
        _bArmTmr := FALSE;                       // 完成相停表 / timer stopped
        _bOpenOut := FALSE;                      // 输出全复位 / outputs cleared
        _bCloseOut := FALSE;                     // 输出全复位 / outputs cleared
        _eState := eR97DcsIdle;                  // 完成即回空闲，完成信息由周期计数承载 / back to idle
    eR97DcsFault:
        _bArmTmr := FALSE;                       // 故障相停表 / timer stopped
        _bOpenOut := FALSE;                      // 故障侧撤开门 / safe side open cleared
        _bCloseOut := FALSE;                     // 故障侧撤关门 / safe side close cleared
    ELSE
        _bFault := TRUE;                         // 非法相兜底 / illegal state fallback
        uCause  := cDom;                         // 成因落码：非法相／组态越域 / cause recorded
        _eState := eR97DcsFault;                 // 迁入故障相 / enter fault
END_CASE;
    END_IF
END_IF

// ---------- 段6 中间量与出口并集复检「R19 三集合」 ----------
xMidFin := (_fTorqueOut = _fTorqueOut) AND ((_fTorqueOut - _fTorqueOut) = 0.0);  // 有限性双判 / finite dual check
IF NOT xMidFin THEN
    _bFault := TRUE;                         // 中间量非有限亦锁存 / latch on non-finite intermediate
    _eState := eR97DcsFault;                     // 迁入故障相 / enter fault state
    uCause  := cNonFin;                      // 成因落码：非有限值 / cause non-finite value
ELSIF (_fTorqueOut > cTorqueMax) OR (_fTorqueOut < 0.0) THEN
    _bFault := TRUE;                         // 转矩越可表上限或为负即锁存（N-3 域与非有限分列）/ torque over ceiling or negative latched
    _eState := eR97DcsFault;                     // 迁入故障相 / enter fault state
    uCause  := cDom;                         // 成因落码：转矩域违规 / cause torque domain violation
END_IF

// ---------- 段7 出口唯一最终裁决「R22 / R23」 ----------
IF _bFault OR (NOT bEnable) THEN
    xOpenOut := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    xCloseOut := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    fTorqueOut := 0.0;   // 故障侧实值出口 / fault-side real output
    xValid := FALSE;                         // 故障或未使能：输出安全侧 / fault or disabled: safe side
ELSE
    xValid := TRUE;                          // 正常：出口取内部结果 / normal: map internal results
xOpenOut  := _bOpenOut;                     // 开门输出 / open output
xCloseOut := _bCloseOut;                     // 关门输出 / close output
fTorqueOut := _fTorqueOut;                   // 转矩输出 [Nm] / torque output
uCause    := cNone;                          // 无故障成因 / no fault cause
END_IF
END_FUNCTION_BLOCK
